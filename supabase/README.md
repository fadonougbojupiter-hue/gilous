# Supabase — comptes joueurs + synchro progression (Free, 0 €)

## Application des migrations (propriétaire)
1. Dashboard Supabase du projet → SQL Editor → coller `migrations/20261214000000_comptes_progression.sql` → Run.
   (Alternative : Supabase CLI `supabase db push`.)
2. Dashboard Supabase du projet → SQL Editor → coller `migrations/20261215000000_tester_admin_stats.sql` → Run.
   (Alternative : Supabase CLI `supabase db push`.)
3. Authentication → Providers → Email : activé. Pour un développement fluide, désactiver « Confirm email » (sinon l'inscription exige la confirmation du mail avant la première session).
4. Configurer SMTP gratuit (voir section SMTP ci-dessous). Sans configuration, la récupération de mot de passe par e-mail est indisponible dans l'app (message explicite).

## Clés
- Côté client (app/Web) : uniquement la clé publique (`sb_publishable_...`) via `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
- La clé `service_role`/`secret` ne doit jamais être dans l'app, le Web ou le dépôt.

## Rôles (profiles.role)
Les rôles `player`, `tester`, `admin` sont stockés dans la colonne `profiles.role`.
- Le rôle est attribué **uniquement côté serveur** (dashboard Supabase ou RPC admin).
- Requêtes SQL manuelles (voir ci-dessous).
- Un joueur normal ne peut jamais modifier son rôle via le client (trigger `profiles_guard_role`).

### Attribution manuelle des rôles (SQL)
```sql
-- Attribuer le rôle tester à un compte UUID
update public.profiles set role = 'tester' where id = '<UUID>';

-- Attribuer le rôle admin à un compte UUID
update public.profiles set role = 'admin' where id = '<UUID>';
```

### Vérification que le rôle ne peut pas être modifié par le client
Le trigger `profiles_guard_role` lève une erreur si une tentative de modification est détectée.

## SMTP gratuit
- **Brevo Free** (recommandé) : dans Supabase → Authentication → SMTP Settings, activer SMTP personnalisé, configurer avec expéditeur vérifié (ex. `no-reply@votresite.com`). Brevo Free n'exige pas de carte bancaire pour le plan gratuit.
- Si Brevo n'est pas disponible : utiliser le mailer intégré Supabase (limitations documentées ci-dessous).
- Après configuration, la récupération de mot de passe par e-mail fonctionne via `supabase.auth.resetPasswordForEmail()`.

## Limites Free
- Mise en pause après 7 jours d'inactivité : réveiller le projet depuis le dashboard.
- RLS active partout : chaque utilisateur ne lit/écrit que ses lignes ; `anon` n'a aucun accès direct en écriture ; les stats ne changent que via le RPC `apply_match_event` (SECURITY DEFINER, idempotent sur `id_client`).
- Aucune donnée personnelle (e-mails, pseudos) dans les agrégats admin.
