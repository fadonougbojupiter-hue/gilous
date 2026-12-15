-- Anti-abus XP cote serveur : plafond journalier + rendement decroissant.
-- A appliquer par le proprietaire apres 20261215000000_tester_admin_stats.sql :
-- dashboard Supabase > SQL Editor, ou `supabase db push`. Aucune cle ici.
--
-- Regle (miroir Dart : ProgressionConfig.dailyXpCap / XpAntiAbuse) :
--   * plafond : 1500 XP credites par compte sur fenetre glissante de 24 h,
--     evenements is_test exclus du plafond et du comptage ;
--   * rendement decroissant selon le numero du match du jour (1-indexe) :
--     matchs 1-5 = 100 %, 6-10 = 60 %, 11-20 = 30 %, au-dela = 10 % ;
--   * le coefficient s'applique AVANT le plafond ; aucune penalite : le
--     match reste valide, seule la recompense XP est tronquee.
-- Les evenements inseres avant cette migration ont xp_credited = 0 : la
-- fenetre des premieres 24 h peut donc sous-compter l'historique passe.

create extension if not exists pgcrypto;

alter table public.progress_events
  add column if not exists xp_credited int not null default 0;

create index if not exists progress_events_account_created_idx
  on public.progress_events(account_id, created_at);

-- Rang calcule depuis les PR (seuils historiques dans cette migration ;
-- le bareme Option A remplace cette fonction dans la migration suivante).
create or replace function public.compute_rank(p_pr int)
returns text
language sql
immutable
as $$
  select case
    when p_pr >= 1500 then 'Légende'
    when p_pr >= 1000 then 'Diamant'
    when p_pr >= 600 then 'Platine'
    when p_pr >= 300 then 'Or'
    when p_pr >= 100 then 'Argent'
    else 'Bronze' end;
$$;

create or replace function public.rank_index(p_rank text)
returns int
language sql
immutable
as $$
  select case p_rank
    when 'Argent' then 2 when 'Or' then 3 when 'Platine' then 4
    when 'Diamant' then 5 when 'Légende' then 6 else 1 end;
$$;

-- Rendement XP selon le numero du match dans la journee (1-indexe).
create or replace function public.xp_yield_percent(p_match_number int)
returns int
language sql
immutable
as $$
  select case
    when p_match_number >= 21 then 10
    when p_match_number >= 11 then 30
    when p_match_number >= 6 then 60
    else 100 end;
$$;

-- ---------------------------------------------------------------------------
-- apply_match_event redefinie : identique a la version 20261215, plus
-- l'anti-abus XP ci-dessus. Idempotence sur id_client conservee.
-- ---------------------------------------------------------------------------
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
  v_matches_today int := 0;
  v_xp_today int := 0;
  v_yield int := 100;
  v_cap_reached boolean := false;
  v_credited int := 0;
begin
  if v_uid is null then
    raise exception 'authentification requise' using errcode = '42501';
  end if;

  v_id_client := (p_event ->> 'id_client')::uuid;
  v_is_test := coalesce((p_event ->> 'is_test')::boolean, false);

  if exists (select 1 from public.progress_events where id_client = v_id_client) then
    select to_jsonb(p) into v_out from public.profiles p where p.id = v_uid;
    return coalesce(v_out, '{}'::jsonb);
  end if;

  insert into public.profiles (id, pseudo, role)
  values (v_uid, left(coalesce(p_event ->> 'pseudo', 'Joueur'), 20), 'player')
  on conflict (id) do nothing;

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

  -- XP brute : miroir de XpFormula.calculateXpFromMatch.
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

  -- Anti-abus XP : rendement decroissant d'abord, plafond journalier ensuite.
  -- Les evenements is_test ne creditent rien et n'entrent ni dans le plafond
  -- ni dans le comptage des matchs du jour.
  if not v_is_test then
    select count(*), coalesce(sum(xp_credited), 0)
      into v_matches_today, v_xp_today
    from public.progress_events
    where account_id = v_uid
      and is_test = false
      and created_at >= now() - interval '24 hours';
    v_yield := public.xp_yield_percent(v_matches_today + 1);
    v_xp_gain := (v_xp_gain * v_yield) / 100;
    v_cap_reached := v_xp_today + v_xp_gain > 1500;
    v_xp_gain := least(v_xp_gain, greatest(1500 - v_xp_today, 0));
  end if;
  v_credited := case when v_is_test then 0 else v_xp_gain end;

  select * into v_prof from public.profiles where id = v_uid for update;
  v_new_xp := v_prof.xp + v_xp_gain;

  -- PR : miroir de RankManager.prFromVictory.
  if v_victory and v_bot_level between 1 and 5 then
    v_base := case v_bot_level
      when 1 then 3 when 2 then 5 when 3 then 8 when 4 then 12 else 18 end;
    v_rank_idx := case v_prof.rank
      when 'Argent' then 2 when 'Or' then 3 when 'Platine' then 4
      when 'Diamant' then 5 when 'Légende' then 6 else 1 end;
    if v_rank_idx > v_bot_level then
      v_pr_gain := v_base / 2;
    else
      v_pr_gain := v_base;
    end if;
  end if;
  v_new_pr := v_prof.pr + v_pr_gain;
  -- Rang recalcule depuis les PR, sans retrogradation par rapport au rang actuel.
  v_new_rank := case
    when public.rank_index(public.compute_rank(v_new_pr)) >= public.rank_index(v_prof.rank)
      then public.compute_rank(v_new_pr)
    else v_prof.rank end;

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

  insert into public.progress_events (id_client, account_id, payload_json, applied_at, is_test, xp_credited)
  values (v_id_client, v_uid, p_event, now(), v_is_test, v_credited);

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

  -- Retourne le profil + le detail anti-abus (ignore par les anciens clients).
  v_out := coalesce(v_out, '{}'::jsonb) || jsonb_build_object(
    'xp_credited', v_credited,
    'xp_yield_percent', v_yield,
    'daily_xp_cap', 1500,
    'daily_xp_today', v_xp_today + v_credited,
    'daily_cap_reached', v_cap_reached
  );

  return v_out;
end;
$$;

revoke all on function public.apply_match_event(jsonb) from public, anon;
grant execute on function public.apply_match_event(jsonb) to authenticated;
