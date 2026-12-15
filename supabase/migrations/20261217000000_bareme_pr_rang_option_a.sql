-- Bareme PR/rang Option A : Bronze 0, Argent 500, Or 2000, Platine 6000,
-- Diamant 15000, Legende 35000.
-- A appliquer par le proprietaire apres 20261216000000_xp_anti_abus.sql :
-- dashboard Supabase > SQL Editor, ou `supabase db push`. Aucune cle ici.
--
-- Miroir Dart : PlayerRank.prThreshold (progression_models.dart) et
-- ProgressionConfig.rank*Min (progression_config.dart).
-- apply_match_event (migration 20261216) appelle deja compute_rank() et
-- garde le rang le plus eleve : redefinir compute_rank suffit, aucune
-- retrogradation possible. Le recalcul ci-dessous ne touche pas aux PR.

create or replace function public.compute_rank(p_pr int)
returns text
language sql
immutable
as $$
  select case
    when p_pr >= 35000 then 'Légende'
    when p_pr >= 15000 then 'Diamant'
    when p_pr >= 6000 then 'Platine'
    when p_pr >= 2000 then 'Or'
    when p_pr >= 500 then 'Argent'
    else 'Bronze' end;
$$;

-- Recalcul de profiles.rank pour tous les profils depuis profiles.pr,
-- sans perte de PR et sans retrogradation (on garde le rang le plus eleve
-- entre l'ancien rang stocke et le rang recalcule).
update public.profiles
set rank = case
  when public.rank_index(public.compute_rank(pr)) >= public.rank_index(rank)
    then public.compute_rank(pr)
  else rank end;
