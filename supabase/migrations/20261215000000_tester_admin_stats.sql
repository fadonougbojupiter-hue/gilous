-- Testeur, Admin Stats, Mot de passe oublié — Supabase Free (0 €)
-- A appliquer par le propriétaire : dashboard Supabase > SQL Editor, ou `supabase db push`.
-- Aucune clé service_role dans ce fichier.

create extension if not exists pgcrypto;

-- ====================================================================
-- 1. PROFILES : rôle + last_active_at
-- ====================================================================
alter table public.profiles
  add column if not exists role text not null default 'player'
    check (role in ('player','tester','admin')),
  add column if not exists last_active_at timestamptz;

-- Interdire au client de modifier `role` (seul le serveur/SQL peut le faire).
-- Le trigger existant `profiles_guard_stats` protège déjà les stats.
-- On ajoute une garde spécifique pour `role`.
create or replace function public.guard_profile_role()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- auth.uid() (JWT) et non current_user : dans une fonction SECURITY
  -- DEFINER, current_user vaut le proprietaire (postgres), jamais le client.
  -- auth.uid() est non-null pour un appel client authentifie, null en
  -- SQL Editor / service_role (attribution serveur du role).
  if auth.uid() is not null then
    if new.role is distinct from old.role then
      raise exception 'role modifiable uniquement côté serveur (admin)'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_guard_role on public.profiles;
create trigger profiles_guard_role
  before update on public.profiles
  for each row execute function public.guard_profile_role();

-- Meme garde a l'insertion : via l'API, un client ne peut creer sa ligne
-- profiles qu'avec role = 'player' (handle_new_user / apply_match_event
-- passent aussi par 'player' ; l'attribution tester/admin reste serveur).
create or replace function public.guard_profile_role_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null and new.role is distinct from 'player' then
    raise exception 'role modifiable uniquement côté serveur (admin)'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_guard_role_insert on public.profiles;
create trigger profiles_guard_role_insert
  before insert on public.profiles
  for each row execute function public.guard_profile_role_insert();

-- ====================================================================
-- 2. PROGRESS_EVENTS : is_test
-- ====================================================================
alter table public.progress_events
  add column if not exists is_test boolean not null default false;

create index if not exists progress_events_is_test_idx
  on public.progress_events(is_test);

-- ====================================================================
-- 3. INSTALLATIONS (tracking appareils)
-- ====================================================================
create table if not exists public.installations (
  install_id uuid primary key default gen_random_uuid(),
  platform text not null check (platform in ('android','web','ios','macos','windows','unknown')),
  app_version text,
  first_seen timestamptz not null default now(),
  last_seen timestamptz not null default now()
);

alter table public.installations enable row level security;

-- Personne ne lit/écrit directement installations (sauf RPC admin/testeur).
revoke all on public.installations from anon, authenticated, public;

-- ====================================================================
-- 4. TESTER_UNLOCKS (déblocages virtuels testeur, isolés des unlocks réels)
-- ====================================================================
create table if not exists public.tester_unlocks (
  account_id uuid not null references auth.users(id) on delete cascade,
  kind text not null,
  item_id text not null,
  unlocked_at timestamptz not null default now(),
  primary key (account_id, kind, item_id)
);

alter table public.tester_unlocks enable row level security;

-- Seul le testeur lui-même gère ses unlocks de test (via RPC).
drop policy if exists tester_unlocks_own on public.tester_unlocks;
create policy tester_unlocks_own on public.tester_unlocks
  for all to authenticated
  using (
    auth.uid() = account_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('tester', 'admin')
    )
  )
  with check (
    auth.uid() = account_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('tester', 'admin')
    )
  );

revoke all on public.tester_unlocks from anon, public;
grant select, insert, update, delete on public.tester_unlocks to authenticated;

-- ====================================================================
-- 5. TESTER_SIMULATIONS (matchs simulés pour le panneau Mode test)
-- ====================================================================
create table if not exists public.tester_simulations (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references auth.users(id) on delete cascade,
  payload_json jsonb not null,
  created_at timestamptz not null default now()
);

alter table public.tester_simulations enable row level security;

drop policy if exists tester_simulations_own on public.tester_simulations;
create policy tester_simulations_own on public.tester_simulations
  for all to authenticated
  using (
    auth.uid() = account_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('tester', 'admin')
    )
  )
  with check (
    auth.uid() = account_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('tester', 'admin')
    )
  );

revoke all on public.tester_simulations from anon, public;
grant select, insert on public.tester_simulations to authenticated;

-- ====================================================================
-- 6. RPC : register_installation (upsert, security definer)
-- ====================================================================
create or replace function public.register_installation(
  p_install_id uuid,
  p_platform text,
  p_app_version text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_install_id is null then
    raise exception 'install_id requis' using errcode = '22023';
  end if;
  if p_platform is null or p_platform not in ('android','web','ios','macos','windows','unknown') then
    p_platform := 'unknown';
  end if;
  insert into public.installations (install_id, platform, app_version, first_seen, last_seen)
  values (p_install_id, p_platform, p_app_version, now(), now())
  on conflict (install_id) do update set
    platform = excluded.platform,
    app_version = excluded.app_version,
    last_seen = now();
end;
$$;

revoke all on function public.register_installation(uuid,text,text) from public;
grant execute on function public.register_installation(uuid,text,text) to anon, authenticated;

-- ====================================================================
-- 7. RPC : update_last_active (security definer)
-- ====================================================================
create or replace function public.update_last_active()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.profiles
  set last_active_at = now()
  where id = auth.uid();
end;
$$;

revoke all on function public.update_last_active() from public, anon;
grant execute on function public.update_last_active() to authenticated;

-- ====================================================================
-- 8. RPC : reset_my_test_data (testeur seulement)
-- ====================================================================
create or replace function public.reset_my_test_data()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role text;
begin
  if v_uid is null then
    raise exception 'authentification requise' using errcode = '42501';
  end if;

  select role into v_role from public.profiles where id = v_uid;
  if v_role <> 'tester' then
    raise exception 'réservé au rôle tester' using errcode = '42501';
  end if;

  delete from public.tester_unlocks where account_id = v_uid;
  delete from public.tester_simulations where account_id = v_uid;
  delete from public.progress_events where account_id = v_uid and is_test = true;

  return jsonb_build_object('reset', true, 'message', 'Données de test réinitialisées');
end;
$$;

revoke all on function public.reset_my_test_data() from public, anon;
grant execute on function public.reset_my_test_data() to authenticated;

-- ====================================================================
-- 9. RPC : admin_dashboard_stats (admin seulement, agrégats sécurisés)
-- ====================================================================
create or replace function public.admin_dashboard_stats(p_period text default '30d')
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role text;
  v_since timestamptz;
  v_out jsonb;
begin
  if v_uid is null then
    raise exception 'authentification requise' using errcode = '42501';
  end if;

  select role into v_role from public.profiles where id = v_uid;
  if v_role <> 'admin' then
    raise exception 'réservé au rôle admin' using errcode = '42501';
  end if;

  -- Période
  v_since := case p_period
    when '1d'  then now() - interval '1 day'
    when '7d'  then now() - interval '7 days'
    when '30d' then now() - interval '30 days'
    when '90d' then now() - interval '90 days'
    else now() - interval '30 days'
  end;

  -- Comptes
  with accounts as (
    select
      count(*) as total,
      count(*) filter (where created_at >= v_since) as new_period,
      count(*) filter (where created_at >= now() - interval '1 day') as new_today,
      count(*) filter (where created_at >= now() - interval '7 days') as new_7d,
      count(*) filter (where created_at >= now() - interval '30 days') as new_30d
    from public.profiles
  ),
  -- Activité (dernière activité connue via last_active_at)
  activity as (
    select
      count(*) filter (where last_active_at >= now() - interval '1 day') as active_today,
      count(*) filter (where last_active_at >= now() - interval '7 days') as active_7d,
      count(*) filter (where last_active_at >= now() - interval '30 days') as active_30d,
      max(last_active_at) as last_known_activity
    from public.profiles
    where last_active_at is not null
  ),
  -- Installations
  installs as (
    select
      count(*) as total,
      count(*) filter (where first_seen >= now() - interval '1 day') as new_today,
      count(*) filter (where first_seen >= now() - interval '7 days') as new_7d,
      count(*) filter (where first_seen >= now() - interval '30 days') as new_30d,
      count(*) filter (where platform = 'android') as android,
      count(*) filter (where platform = 'web') as web,
      count(*) filter (where platform = 'ios') as ios,
      count(*) filter (where platform = 'macos') as macos,
      count(*) filter (where platform = 'windows') as windows
    from public.installations
  ),
  -- Parties (depuis progress_events, excluant is_test)
  matches as (
    select
      count(*) as total,
      count(*) filter (where created_at >= now() - interval '1 day') as today,
      count(*) filter (where created_at >= now() - interval '7 days') as week,
      count(*) filter (where created_at >= now() - interval '30 days') as month,
      count(*) filter (where (payload_json ->> 'mode') = 'local') as mode_local,
      count(*) filter (where (payload_json ->> 'mode') in ('online', 'internet')) as mode_online,
      count(*) filter (where (payload_json ->> 'mode') = 'wifi') as mode_wifi,
      count(*) filter (where (payload_json ->> 'mode') in ('bluetooth', 'ble')) as mode_bluetooth,
      count(*) filter (where (payload_json ->> 'mode') = 'bot') as mode_bot
    from public.progress_events
    where is_test = false
  )
  select jsonb_build_object(
    'period', p_period,
    'accounts', jsonb_build_object(
      'total', a.total,
      'new_today', a.new_today,
      'new_7d', a.new_7d,
      'new_30d', a.new_30d,
      'new_period', a.new_period
    ),
    'activity', jsonb_build_object(
      'active_today', act.active_today,
      'active_7d', act.active_7d,
      'active_30d', act.active_30d,
      'last_known_activity', act.last_known_activity
    ),
    'installations', jsonb_build_object(
      'total', i.total,
      'new_today', i.new_today,
      'new_7d', i.new_7d,
      'new_30d', i.new_30d,
      'by_platform', jsonb_build_object(
        'android', i.android,
        'web', i.web,
        'ios', i.ios,
        'macos', i.macos,
        'windows', i.windows
      )
    ),
    'matches', jsonb_build_object(
      'total', m.total,
      'today', m.today,
      'week', m.week,
      'month', m.month,
      'by_mode', jsonb_build_object(
        'local', m.mode_local,
        'online', m.mode_online,
        'wifi', m.mode_wifi,
        'bluetooth', m.mode_bluetooth,
        'bot', m.mode_bot
      )
    )
  ) into v_out
  from accounts a, activity act, installs i, matches m;

  return v_out;
end;
$$;

revoke all on function public.admin_dashboard_stats(text) from public, anon;
grant execute on function public.admin_dashboard_stats(text) to authenticated;

-- ====================================================================
-- 10. TRIGGER : mise à jour last_active_at à la connexion (via RPC client)
--     Le client appellera update_last_active() au démarrage/activité.
-- ====================================================================

-- ====================================================================
-- 11. MISE À JOUR handle_new_user pour initialiser role = 'player'
-- ====================================================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, pseudo, role)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data ->> 'pseudo', 'Joueur'), 20),
    'player'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

-- ====================================================================
-- 12. MISE À JOUR apply_match_event pour supporter is_test
-- ====================================================================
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
  v_is_test boolean;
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
  v_is_test := coalesce((p_event ->> 'is_test')::boolean, false);

  -- Idempotence : un id_client déjà appliqué n'est jamais crédité deux fois.
  if exists (select 1 from public.progress_events where id_client = v_id_client) then
    select to_jsonb(p) into v_out from public.profiles p where p.id = v_uid;
    return coalesce(v_out, '{}'::jsonb);
  end if;

  insert into public.profiles (id, pseudo, role)
  values (v_uid, left(coalesce(p_event ->> 'pseudo', 'Joueur'), 20), 'player')
  on conflict (id) do nothing;

  -- Faits bornés (plafonds anti-abus simples).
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

  -- PR : miroir de RankManager.prFromVictory.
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

  insert into public.progress_events (id_client, account_id, payload_json, applied_at, is_test)
  values (v_id_client, v_uid, p_event, now(), v_is_test);

  -- Si is_test = true, on ne met PAS à jour le profil réel (stats, XP, etc.)
  -- On enregistre seulement l'événement pour l'historique de test.
  if not v_is_test then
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
  else
    select to_jsonb(p) into v_out from public.profiles p where p.id = v_uid;
  end if;

  return v_out;
end;
$$;

revoke all on function public.apply_match_event(jsonb) from public, anon;
grant execute on function public.apply_match_event(jsonb) to authenticated;