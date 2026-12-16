# Supabase — comptes joueurs + synchro progression (Free, 0 €)

## Application des migrations (propriétaire)
1. Dashboard Supabase du projet → SQL Editor → coller `migrations/20261214000000_comptes_progression.sql` → Run.
   (Alternative : Supabase CLI `supabase db push`.)
2. Dashboard Supabase du projet → SQL Editor → coller `migrations/20261215000000_tester_admin_stats.sql` → Run.
   (Alternative : Supabase CLI `supabase db push`.)
3. Dashboard Supabase > SQL Editor > coller `migrations/20261216000000_xp_anti_abus.sql` > Run (anti-abus XP : plafond 1500 XP/24 h + rendement decroissant dans `apply_match_event`).
   (Alternative : Supabase CLI `supabase db push`.)
4. Dashboard Supabase > SQL Editor > coller `migrations/20261217000000_bareme_pr_rang_option_a.sql` > Run (bareme PR/rang Option A 0/500/2000/6000/15000/35000 + recalcul de `profiles.rank`, sans perte de PR).
   (Alternative : Supabase CLI `supabase db push`.)
5. Dashboard Supabase > SQL Editor > coller `migrations/20261218000000_finalisation_abc.sql` > Run (finalisation A/B/C : `reset_my_test_data` aligné sur la RLS, rôles tester et admin).
   (Alternative : Supabase CLI `supabase db push`.)
6. Authentication → Providers → Email : activé. Pour un développement fluide, désactiver « Confirm email » (sinon l'inscription exige la confirmation du mail avant la première session).
7. Configurer SMTP gratuit (voir section SMTP ci-dessous). Le flux « Mot de passe oublié » est en place dans l'app ; sans SMTP personnalisé, c'est le mailer intégré Supabase qui envoie les liens (limité, parfois lent ou bloqué selon les quotas Free).

## Clés
- Côté client (app/Web) : uniquement la clé publique (`sb_publishable_...`) via `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
- La clé `service_role`/`secret` ne doit jamais être dans l'app, le Web ou le dépôt.

## Rôles (profiles.role)
Les rôles `player`, `tester`, `admin` sont stockés dans la colonne `profiles.role`.
- Le rôle est attribué **uniquement côté serveur** (dashboard Supabase ou RPC admin).
- Requêtes SQL manuelles (voir ci-dessous).
- Un joueur normal ne peut jamais modifier son rôle via le client (triggers `profiles_guard_role` et `profiles_guard_role_insert`, basés sur `auth.uid()`). Les tables `tester_unlocks` et `tester_simulations` sont en outre restreintes aux rôles `tester`/`admin` par RLS. Après application de la migration 20261218, `reset_my_test_data` suit la même règle (rôles `tester` et `admin`) ; avant cette migration, seul le rôle `tester` pouvait l'appeler.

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
- État au 15/12/2026 : aucun SMTP personnalisé n'a été configuré ni vérifié depuis ce poste, et aucun e-mail réel n'a été envoyé ou testé. Ne pas considérer le flux « Mot de passe oublié » comme validé de bout en bout tant que le test réel ci-dessous n'a pas été fait.
- Option recommandée — Brevo Free : créer un compte Brevo (plan gratuit, sans carte bancaire annoncée), vérifier un expéditeur ou un domaine, puis dans Supabase → Authentication → SMTP Settings, activer SMTP personnalisé et saisir les paramètres Brevo (hôte, port, identifiant, clé SMTP) avec l'expéditeur vérifié. La disponibilité exacte du plan gratuit Brevo doit être confirmée sur le site de Brevo au moment de la configuration.
- Repli sans SMTP personnalisé : c'est le mailer intégré Supabase qui envoie les liens de réinitialisation. Il est limité (quotas Free, délais possibles, risque de blocage/spam) et peut ne pas convenir en production ; le flux reste fonctionnel pour de faibles volumes si l'envoi aboutit.
- Après configuration : tester réellement le flux complet (demande depuis l'écran Compte, réception du mail, ouverture du lien, définition du nouveau mot de passe, connexion avec le nouveau mot de passe) avant de le déclarer validé.

## Limites Free
- Mise en pause après 7 jours d'inactivité : réveiller le projet depuis le dashboard.
- RLS active partout : chaque utilisateur ne lit/écrit que ses lignes ; `anon` n'a aucun accès direct en écriture ; les stats ne changent que via le RPC `apply_match_event` (SECURITY DEFINER, idempotent sur `id_client`).
- Aucune donnée personnelle (e-mails, pseudos) dans les agrégats admin.

## Dashboard admin (agrégats)
- RPC `admin_dashboard_stats(p_period)` : réservée au rôle `admin` (vérifié côté serveur), périodes `1d`/`7d`/`30d`/`90d`, agrégats uniquement (comptes, activité via `last_active_at`, installations par plateforme, parties par mode réel de l'app : `local`, `bot`, `wifi`, `ble`, `internet`). Les parties de test (`is_test = true`) sont exclues. Aucune donnée personnelle (e-mail, pseudo) n'est exposée.
- RPC `register_installation(p_install_id, p_platform, p_app_version)` : ouverte à `anon` et `authenticated` pour compter aussi les installations sans compte ; plateforme validée côté serveur (`unknown` si invalide).
- RPC `update_last_active()` : appelée par l'app au démarrage et après chaque inscription/connexion réussie si une session est active.

## Mot de passe oublié (repli Web)
- L'app appelle `resetPasswordForEmail` avec `redirectTo` absolu vers la racine GitHub Pages : `https://fadonougbojupiter-hue.github.io/gilous/`. Le sous-chemin `/auth/callback` répond 404 sur GitHub Pages (vérifié le 15/12/2026) : ne pas l'utiliser.
- À faire par le propriétaire : Authentication → URL Configuration → Redirect URLs : ajouter exactement l'URL racine ci-dessus (sinon Supabase refuse la redirection).
- Repli Web documenté : l'app n'embarque aucun plugin deep-link ; le lien reçu par e-mail s'ouvre dans le navigateur sur la version Web (GitHub Pages), où l'écran « Nouveau mot de passe » s'affiche automatiquement. Sur APK, définir le mot de passe sur le Web puis se connecter dans l'app avec le nouveau mot de passe.
- Messages génériques côté app : la réponse ne révèle jamais si l'e-mail existe. La définition du nouveau mot de passe ne supprime ni ne modifie le compte, l'XP, le niveau, les thèmes, les trophées ou les statistiques.
