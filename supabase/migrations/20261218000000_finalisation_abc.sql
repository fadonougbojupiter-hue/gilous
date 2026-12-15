-- Finalisation comptes A/B/C : reset des données de test ouvert à l'admin.
-- A appliquer par le propriétaire après 20261217000000_bareme_pr_rang_option_a.sql :
-- dashboard Supabase > SQL Editor, ou `supabase db push`. Aucune clé ici.
--
-- Pourquoi : la RLS de `tester_unlocks`/`tester_simulations` autorise déjà
-- les rôles `tester` ET `admin` (migration 20261215), et l'app affiche le
-- panneau Mode test aux deux rôles. Seul `reset_my_test_data` était limité
-- au rôle `tester` : un admin pouvait créer des données de test mais pas
-- les réinitialiser. Cette migration aligne la RPC sur la RLS.
-- Aucun changement aux formules XP/PR/rang (migrations 20261216/20261217).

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
  if v_role not in ('tester', 'admin') then
    raise exception 'réservé aux rôles tester/admin' using errcode = '42501';
  end if;

  delete from public.tester_unlocks where account_id = v_uid;
  delete from public.tester_simulations where account_id = v_uid;
  delete from public.progress_events where account_id = v_uid and is_test = true;

  return jsonb_build_object('reset', true, 'message', 'Données de test réinitialisées');
end;
$$;

revoke all on function public.reset_my_test_data() from public, anon;
grant execute on function public.reset_my_test_data() to authenticated;
