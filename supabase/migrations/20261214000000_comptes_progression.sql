-- Comptes joueurs + synchro progression (Supabase Free, 0 EUR)
-- A appliquer par le proprietaire : dashboard Supabase > SQL Editor,
-- ou `supabase db push` avec la CLI. Aucune cle service_role ici.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------- tables
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  pseudo text not null unique,
  avatar text,
  created_at timestamptz not null default now(),
  level int not null default 1,
  xp int not null default 0,
  pr int not null default 0,
  rank text not null default 'Bronze',
  matches int not null default 0,
  wins int not null default 0,
  losses int not null default 0,
  draws int not null default 0,
  current_win_streak int not null default 0,
  best_win_streak int not null default 0,
  best_score int not null default 0,
  best_word text not null default '',
  updated_at timestamptz not null default now()
);

create table if not exists public.progress_events (
  id_client uuid primary key,
  account_id uuid not null references auth.users(id) on delete cascade,
  payload_json jsonb not null,
  created_at timestamptz not null default now(),
  applied_at timestamptz
);
create index if not exists progress_events_account_idx
  on public.progress_events(account_id);

create table if not exists public.unlocks (
  account_id uuid not null references auth.users(id) on delete cascade,
  kind text not null,
  item_id text not null,
  unlocked_at timestamptz not null default now(),
  primary key (account_id, kind, item_id)
);

-- ------------------------------------------------------------------- RLS
alter table public.profiles enable row level security;
alter table public.progress_events enable row level security;
alter table public.unlocks enable row level security;

drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select to authenticated using (auth.uid() = id);
drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert to authenticated with check (auth.uid() = id);
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (auth.uid() = id) with check (auth.uid() = id);
drop policy if exists profiles_delete_own on public.profiles;
create policy profiles_delete_own on public.profiles
  for delete to authenticated using (auth.uid() = id);

-- Ecriture des evenements uniquement via apply_match_event (SECURITY DEFINER).
drop policy if exists progress_events_select_own on public.progress_events;
create policy progress_events_select_own on public.progress_events
  for select to authenticated using (auth.uid() = account_id);

drop policy if exists unlocks_select_own on public.unlocks;
create policy unlocks_select_own on public.unlocks
  for select to authenticated using (auth.uid() = account_id);
drop policy if exists unlocks_insert_own on public.unlocks;
create policy unlocks_insert_own on public.unlocks
  for insert to authenticated with check (auth.uid() = account_id);
drop policy if exists unlocks_update_own on public.unlocks;
create policy unlocks_update_own on public.unlocks
  for update to authenticated
  using (auth.uid() = account_id) with check (auth.uid() = account_id);
drop policy if exists unlocks_delete_own on public.unlocks;
create policy unlocks_delete_own on public.unlocks
  for delete to authenticated using (auth.uid() = account_id);

-- Aucun acces direct pour anon ; authenticated limite a ses lignes (RLS).
revoke all on public.profiles, public.progress_events, public.unlocks from anon;
revoke all on public.profiles, public.progress_events, public.unlocks from public;
grant select, insert, update, delete on public.profiles to authenticated;
grant select on public.progress_events to authenticated;
grant select, insert, update, delete on public.unlocks to authenticated;

-- ------------------------------------------- garde anti-triche sur profiles
-- Un client authentifie ne peut modifier que pseudo/avatar ; les stats ne
-- changent que via apply_match_event (SECURITY DEFINER, owner postgres).
create or replace function public.guard_profile_stats()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if current_user in ('authenticated', 'anon') then
    if new.xp is distinct from old.xp
       or new.level is distinct from old.level
       or new.pr is distinct from old.pr
       or new.rank is distinct from old.rank
       or new.matches is distinct from old.matches
       or new.wins is distinct from old.wins
       or new.losses is distinct from old.losses
       or new.draws is distinct from old.draws
       or new.best_score is distinct from old.best_score
       or new.best_word is distinct from old.best_word
       or new.current_win_streak is distinct from old.current_win_streak
       or new.best_win_streak is distinct from old.best_win_streak then
      raise exception 'stats modifiables uniquement via apply_match_event'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_guard_stats on public.profiles;
create trigger profiles_guard_stats
  before update on public.profiles
  for each row execute function public.guard_profile_stats();

-- ------------------------------------------------- profil a l'inscription
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, pseudo)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data ->> 'pseudo', 'Joueur'), 20)
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ------------------------------------------------------- apply_match_event
-- Recalcule XP/niveau/rang cote serveur a partir des FAITS de l'evenement
-- (jamais d'XP brute client), formules identiques a gilous_progress
-- (XpFormula / LevelManager / RankManager). Idempotent sur id_client.
create or replace function public.apply_match_event(p_event jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_id_client uuid;
  v_result text;
  v_score int;
  v_maxlen int;
  v_best_word text;
  v_bot_level int;
  v_against_human boolean;
  v_streak int;
  v_victory boolean;
  v_abandon boolean;
  v_xp_gain int := 20;
  v_pr_gain int := 0;
  v_base int;
  v_rank_idx int;
  v_prof public.profiles%rowtype;
  v_new_xp int;
  v_new_pr int;
  v_new_rank text;
  v_level int;
  v_xp_rest int;
  v_needed int;
  v_out jsonb;
begin
  if v_uid is null then
    raise exception 'authentification requise' using errcode = '42501';
  end if;

  v_id_client := (p_event ->> 'id_client')::uuid;

  -- Idempotence : un id_client deja applique n'est jamais credite deux fois.
  if exists (select 1 from public.progress_events where id_client = v_id_client) then
    select to_jsonb(p) into v_out from public.profiles p where p.id = v_uid;
    return coalesce(v_out, '{}'::jsonb);
  end if;

  insert into public.profiles (id, pseudo)
  values (v_uid, left(coalesce(p_event ->> 'pseudo', 'Joueur'), 20))
  on conflict (id) do nothing;

  -- Faits bornes (plafonds anti-abus simples).
  v_result := coalesce(p_event ->> 'result', 'draw');
  if v_result not in ('win', 'loss', 'draw', 'abandon') then
    v_result := 'draw';
  end if;
  v_score := least(greatest(coalesce((p_event ->> 'score')::int, 0), 0), 1000);
  v_maxlen := least(greatest(coalesce((p_event ->> 'max_word_length')::int, 0), 0), 9);
  v_best_word := left(coalesce(p_event ->> 'best_word', ''), 9);
  v_bot_level := least(greatest(coalesce((p_event ->> 'bot_level')::int, 0), 0), 5);
  v_against_human := coalesce((p_event ->> 'is_against_human')::boolean, false);
  v_streak := least(greatest(coalesce((p_event ->> 'win_streak')::int, 0), 0), 1000);
  v_victory := v_result = 'win';
  v_abandon := v_result = 'abandon';

  -- XP : miroir de XpFormula.calculateXpFromMatch.
  if v_victory then
    v_xp_gain := v_xp_gain + 30;
    if v_against_human then
      v_xp_gain := v_xp_gain + 40;
    elsif v_bot_level > 0 then
      v_xp_gain := v_xp_gain + 10 * v_bot_level;
    end if;
    if v_maxlen = 7 then
      v_xp_gain := v_xp_gain + 5;
    elsif v_maxlen = 8 then
      v_xp_gain := v_xp_gain + 10;
    elsif v_maxlen = 9 then
      v_xp_gain := v_xp_gain + 25;
    end if;
  end if;
  if v_streak >= 10 then
    v_xp_gain := v_xp_gain + 40;
  elsif v_streak >= 5 then
    v_xp_gain := v_xp_gain + 20;
  elsif v_streak >= 3 then
    v_xp_gain := v_xp_gain + 10;
  end if;
  if v_abandon then
    v_xp_gain := 0;
  end if;

  select * into v_prof from public.profiles where id = v_uid for update;
  v_new_xp := v_prof.xp + v_xp_gain;

  -- PR : miroir de RankManager.prFromVictory (base 3/5/8/12/18 selon le
  -- niveau de bot, divisee par 2 si le bot est sous l'indice du rang).
  if v_victory and v_bot_level between 1 and 5 then
    v_base := case v_bot_level
      when 1 then 3 when 2 then 5 when 3 then 8 when 4 then 12 else 18 end;
    v_rank_idx := case v_prof.rank
      when 'Argent' then 2 when 'Or' then 3 when 'Platine' then 4
      when 'Diamant' then 5 when 'Légende' then 6 else 1 end;
    if v_bot_level < v_rank_idx then
      v_pr_gain := v_base / 2;
    else
      v_pr_gain := v_base;
    end if;
  end if;
  v_new_pr := v_prof.pr + v_pr_gain;
  v_new_rank := case
    when v_new_pr >= 1500 then 'Légende'
    when v_new_pr >= 1000 then 'Diamant'
    when v_new_pr >= 600 then 'Platine'
    when v_new_pr >= 300 then 'Or'
    when v_new_pr >= 100 then 'Argent'
    else 'Bronze' end;

  -- Niveau : miroir de LevelManager.calculateLevelFromXp.
  v_level := v_prof.level;
  v_xp_rest := v_new_xp;
  loop
    v_needed := 100 + 25 * (v_level - 1);
    if v_xp_rest >= v_needed then
      v_xp_rest := v_xp_rest - v_needed;
      v_level := v_level + 1;
      if v_level >= 50 then exit; end if;
    else
      exit;
    end if;
  end loop;

  insert into public.progress_events (id_client, account_id, payload_json, applied_at)
  values (v_id_client, v_uid, p_event, now());

  update public.profiles set
    xp = v_new_xp,
    level = v_level,
    pr = v_new_pr,
    rank = v_new_rank,
    matches = matches + 1,
    wins = wins + (case when v_victory then 1 else 0 end),
    losses = losses + (case when v_result = 'loss' then 1 else 0 end),
    draws = draws + (case when v_result = 'draw' then 1 else 0 end),
    best_score = greatest(best_score, v_score),
    best_word = case
      when char_length(v_best_word) > char_length(best_word) then v_best_word
      else best_word end,
    current_win_streak = case when v_victory then v_streak else 0 end,
    best_win_streak = greatest(best_win_streak, v_streak),
    updated_at = now()
  where id = v_uid
  returning to_jsonb(public.profiles) into v_out;

  return v_out;
end;
$$;

revoke all on function public.apply_match_event(jsonb) from public, anon;
grant execute on function public.apply_match_event(jsonb) to authenticated;

-- --------------------------------------------------------- delete_my_account
create or replace function public.delete_my_account()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'authentification requise' using errcode = '42501';
  end if;
  delete from public.progress_events where account_id = v_uid;
  delete from public.unlocks where account_id = v_uid;
  delete from public.profiles where id = v_uid;
  delete from auth.users where id = v_uid;
  return jsonb_build_object('deleted', true);
end;
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
