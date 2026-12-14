# Supabase — comptes joueurs + synchro progression (Free, 0 €)

## Application des migrations (propriétaire)
1. Dashboard Supabase du projet → SQL Editor → coller `migrations/20261214000000_comptes_progression.sql` → Run.
   (Alternative : Supabase CLI `supabase db push`.)
2. Authentication → Providers → Email : activé. Pour un développement fluide, désactiver « Confirm email » (sinon l'inscription exige la confirmation du mail avant la première session).
3. Aucun SMTP gratuit configuré : la récupération de mot de passe par e-mail est indisponible dans l'app (message explicite), ne pas activer de flux non sécurisé.

## Clés
- Côté client (app/Web) : uniquement la clé publique (`sb_publishable_...`) via `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
- La clé `service_role`/`secret` ne doit jamais être dans l'app, le Web ou le dépôt.

## Limites Free
- Mise en pause après 7 jours d'inactivité : réveiller le projet depuis le dashboard.
- RLS active partout : chaque utilisateur ne lit/écrit que ses lignes ; `anon` n'a aucun accès direct en écriture ; les stats ne changent que via le RPC `apply_match_event` (SECURITY DEFINER, idempotent sur `id_client`).
