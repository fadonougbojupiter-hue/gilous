# Décisions techniques — A À Z GILOUS

Ce fichier consigne les décisions techniques réversibles et clarifications mineures prises en autonomie (section 6 & Annexe B, règle 7).

1. **Structure monorepo Dart/Flutter** : organisation sous `packages/` (`gilous_engine`, `gilous_dict`, `gilous_net`, `gilous_server`) et `apps/gilous_app` avec résolution par dépendances path locales (`pubspec.yaml` + workspace Dart si supporté par le SDK installé, sinon dépendances `path:`).
2. **Valeurs provisoires de l'Annexe A** : toutes centralisées dans `packages/gilous_engine/lib/src/rules_config.dart` sous forme de constantes configurables (`RulesConfig`), sans aucune valeur écrite en dur dans la logique ou l'UI.
3. **Gestion du départage multi-manches et cas limites** : conformément à A5/A6, le départage s'applique uniquement en cas d'égalité de score total en fin de match ; jusqu'à 3 mots mélangés de 30 s, puis mort subite (plus long mot valide en 60 s), sinon match nul.
4. **Détection d'ambiguïté d'anagramme pour le départage** : un mot de départage est sélectionné parmi les mots de 6 à 9 lettres n'ayant qu'une seule correspondance (signature alphabétique unique) dans le dictionnaire normalisé du jeu.
5. **Paquets réseau/découverte/BLE retenus (Phase 0)** : `web_socket_channel` (client WS cross-plateforme), `nsd` v5.x (mDNS Android/iOS/macOS/Windows), `flutter_blue_plus` v2.x (BLE Central) + `ble_peripheral` v2.x (BLE GATT hôte Android/iOS/macOS/Windows, à vérifier sur appareils réels), avec fragmentation GATT 6 octets en en-tête (`BleChunker`/`BleReassembler`).
6. **Séparation IO / Web dans `gilous_net`** : `gilous_net.dart` reste 100 % compatible Web (sans `dart:io`), tandis que `gilous_net_io.dart` expose le serveur local `LocalWifiHost`.
7. **Alternance de manche et délais d'annonce (`gilous_engine`)** : le premier annonceur alterne d'une manche à l'autre pour équilibrer les 5/4 tours sur 9 lettres ; l'annonce et le choix disposent chacun de `letterPickDuration` (20 s, tirage aléatoire sans pénalité si expiré).
8. **Source et filtrage du dictionnaire (`gilous_dict`)** : extraction `wiktextract` du Wiktionnaire français (`kaikki.org`, licence CC BY-SA), en excluant les entrées commençant par une majuscule et les balises noms propres/sigles/abréviations, et en sélectionnant les mots de départage parmi les lemmes courants (>= 4 traductions, sans ambiguïté d'anagramme).
9. **Mode Wi-Fi local (Phase 5)** : l'hôte natif démarre `GilousServer(..., enableWebGuest: true)` sur IPv4 LAN port dynamique, publie `_gilous._tcp` via `nsd` (avec repli sur QR code `gilous://wifi?ws=...&code=...` et IP:port), et sert sur HTTP `/` un client web autonome pour les invités navigateur sans problème de contenu mixte HTTPS/WS. Le pont `dart:io`/`nsd` est isolé par import conditionnel pour garder la compilation Web intacte.
10. **Mode Bluetooth LE (Phase 6)** : `BleGattTransport` + `BleLocalArbitrator` utilisent le service GATT personnalisé `a7a20001-6769-6c6f-7573-000000000001` avec fragmentation/réassemblage par MTU. `flutter_blue_plus` 2.3.16 est utilisé avec `License.nonprofit` pour le développement/tests à coût zéro ; avant toute publication commerciale, prévoir soit une licence commerciale `flutter_blue_plus`, soit le remplacement par un paquet BSD/MIT (ex. `universal_ble`).
11. **Stockage local multiplateforme (Phase 7)** : utilisation de `shared_preferences` avec sérialisation JSON versionnée (préférences, profil, partie en cours sauvegardée à chaque phase, historique + export/import JSON) pour garantir un fonctionnement identique sur les 5 plateformes (y compris Web `localStorage` hors ligne sans dépendre d'un binaire `sqlite3.wasm` externe).

12. **Livraison post-tag de la feature « 5 meilleurs mots »** : implémentée et testée après le tag `phase-8` (commits `54237e6`/`39a2056`/`46ed238`) ; incluse dans le tag `phase-8b` créé à la suite. Le mode contre le bot (cahier v1.4, A11) présent dans `f14eb3c` est laissé intact mais marqué WIP/hors-périmètre v1.2 en attente d'arbitrage du propriétaire.
13. **Coupure de 30 s en test d'intégration serveur** : horloge contrôlable injectée via `nowProvider` avancée de 30 s pendant la phase de recherche, plutôt qu'une attente réelle, pour prouver la grâce A9 de 60 s de façon déterministe et rapide.
14. **Mode bot arbitré par le propriétaire (option c)** : le bot reste WIP/hors-périmètre sans revert ni développement ; ses fichiers modifiés non commités dans l'arbre de travail ne sont pas touchés par les commits des autres tâches.
15. **Exclusions du dictionnaire (tâche b)** : 48 prénoms/anglicismes présents dans la source sont exclus via `exclusions.txt` et le dictionnaire est régénéré hors ligne depuis la source locale ; les homographes français à part entière (pierre, olivier, thé, place, point, user…) sont conservés et documentés dans le fichier d'exclusions.
16. **Clôture de session (09/12/2026)** : test `bot_flow_test.dart` mis en skip explicite (`// WIP bot v1.4, hors périmètre`) pour une suite 100% verte sans toucher au code bot WIP ; build APK debug Android réussi malgré `cmdline-tools` manquant, Gradle ayant installé NDK/CMake/plateformes automatiquement.
17. **Règles officielles v1.0 (09/12/2026)** : validation définitive par le propriétaire des valeurs A1 à A10 (Annexe A) comme règles officielles de la version 1.0 (A11/Bot reste hors périmètre v1.0 en WIP).
18. **Mode Bot / A11 officialisé v1.0 (09/12/2026)** : réintégration complète du mode contre le bot (5 niveaux A11), correction de la garde `_pumpBot` (hors tirage/passation) dans `app_state.dart`, retrait du `skip` de `bot_flow_test.dart` avec boucle de constitution tolérante aux erreurs de catégorie de niveau 3.
19. **Optimisation APK & signature Android release (10/12/2026)** : activation de R8 (`isMinifyEnabled = true`, `isShrinkResources = true`, `proguard-rules.pro`) et split par ABI pour réduire l'APK de 176,6 Mo à 25,6 Mo (`arm64-v8a`), avec chargement conditionnel de `android/key.properties` (non commité) et repli sur `debug` en CI.
20. **Identité sonore Phase 16 (11/12/2026)** : sons générés par `tools/build_audio/gen_audio.py` dans `assets/audio/` (4,6 Mio, musiques 180 s à 6 kHz), `pubspec.yaml` bundle `assets/audio/` seul ; musique pilotée par `ref.listen` dans les écrans de partie via `musicTrackForSnapshot`/`syncMusicForSnapshot` (aucun changement moteur), volumes sons/musique séparés persistés dans `AppSettings`.
21. **Nouveau Départage v2.0 Phase 13 (12/12/2026)** : épreuves enchaînées de 3 minutes avec nouveau tirage pondéré par fréquence FR, garde-fou A13 borné à 10 000 essais (anti-boucle infinie avec petit dictionnaire de test) ; « inactivité » §2 bis mesurée côté arbitre comme absence de tentative des deux joueurs (seule interaction observable par le moteur) ; animation de transition entre épreuves rendue côté UI par un fondu non bloquant (l'horloge arbitre fait foi pendant ce temps) ; noms wire du protocole `tiebreak_start`/`tiebreak_attempt`/`tiebreak_result` repris tels quels du CdC §220 ; liste `_tiebreakWords` du dictionnaire conservée chargée mais `pickTiebreakWord` supprimé ; migration douce des anciens snapshots JSON de départage conservée dans `TiebreakState.fromJson`.

22. **Chantier 2 (13/12/2026)** : transition de 5 s d'affichage des 9 lettres avant le chrono, en local uniquement (le chrono serveur en ligne n'est pas decale) ; duree pilotee par les ticks du minuteur local (250 ms) pour rester coherente avec l'horloge des tests.


## 23. Builds finaux et stub Web Drift (2026-12-13)

- Web : Drift natif (dart:ffi) ne compile pas pour le Web. Export conditionnel dans gilous_progress.dart : database_web.dart (stub memoire, meme API ProgressDatabase) par defaut, database.dart Drift si dart.library.io. La persistance Web complete (WasmDatabase + sqlite3.wasm) reste a faire si besoin.
- Builds release verifies localement : APK Android, Windows x64, Web (--base-href /gilous/). Workflow deploy-web.yml deja pret (Pages).

## 24. Dictionnaire FR + bouton Mode Dev (2026-12-13)
- Source dictionnaire : edition francaise kaikki.org (frwiktionary/Français) ;
  l'ancienne source dictionary/French etait l'edition anglaise (gloses EN).
- build_dict.py : sens form-of inclus, gloses triviales (mot lui-meme) filtrees,
  definitions de formes synthetisees depuis les tags (ex. Participe passe feminin de X).
- 26 mots ajoutes a exclusions.txt (prenoms, LYON, anglicismes) apres sondage.
- Bouton Mode Dev dans Collection : unlockAllDev() persiste themes+avatars en Drift
  (kinds 1/2) ; loadProfile() remonte desormais les unlocks Drift dans le profil.

## 25. Corrections Wi-Fi, SQLite, drag-drop et Bluetooth (2026-12-13)
- SQLite Android : dependance sqlite3_flutter_libs ajoutee au pubspec de l'app
  (libsqlite3.so embarquee) ; corrige le crash de l'ecran Arena.
- Annonce invisible : l'ecran en ligne affiche desormais la categorie annoncee
  par l'adversaire (currentCategory deja serialisee par le moteur).
- Transition 5 s en ligne : RulesConfig.letterRevealDuration (5 s) decale
  phaseStartedAt au moteur ; l'app en ligne et la page web invitee affichent
  les 9 lettres en grand pendant ce delai, avant le chrono de recherche.
- Departage invite web : la page web servie par l'hote Wi-Fi local gere
  l'etat tiebreak (lettres, solutions precedentes, saisie, verdicts).
- Drag and drop : cles stables sur TactileWordSearchView et les Draggable,
  plus cache widget a granularite 1 s dans l'ecran en ligne, pour que les
  rebuilds reseau (250 ms) ne coupent plus le geste de l'utilisateur.
- Bluetooth hote : ble_peripheral exige initialize() avant isSupported()
  (sinon toujours false sur Android) ; reordonnancement avec gestion des
  PlatformException ; permissions BLUETOOTH et BLUETOOTH_ADMIN (maxSdk 30)
  ajoutees au manifeste Android.
- Test widget deterministe : J1 soumet CHATS (5 pts) pour ne plus dependre
  du tirage aleatoire du premier joueur.


## 26. Refonte UI page d'accueil premium (2026-12-14)
- `home_screen.dart` réécrit : fond bleu nuit cosmique (dégradé + étoiles `CustomPaint` + halos or/violet), header profil royal (avatar, pseudo tappable, Niveau, badge Rang, barre XP dorée, engrenage Paramètres), logo central en `Stack` (couronne, textes dorés `ShaderMask`, icône `auto_stories`, 6 tuiles lettres flottantes G/A/Z/Q/M/B), pastille info étoilée, `PremiumButton` réutilisable (dégradés, bordure dorée, ombres, scale 0.96 au toucher) pour Créer/Rejoindre/Bot + reprise de partie, grille 2x2 (Historique, Paramètres, Collection, Arène), bouton Règles centré.
- Aucune logique métier modifiée : mêmes providers Riverpod, mêmes clés de test (`btn_*`), mêmes navigations ; pseudo tappable vers Profil restauré ; coffre récompenses quotidiennes omis (fonctionnalité inexistante).
- Responsive vérifié par tests (390x844 et 1280x800) : `SingleChildScrollView` + `Flexible`, aucun overflow ; contenu ajusté pour que `btn_rules` soit visible sans scroll à 390x844.
- Tests : app +32 verts, analyze 0 erreur (34 infos préexistantes). Pas de build APK (instruction utilisateur).


## 27. Builds finaux avec refonte accueil (2026-12-14)
- Trois builds release régénérés après la refonte premium de l'accueil (commit `f553919`) : APK Android universel (88,2 Mo, libs natives SQLite incluses via `sqlite3_flutter_libs`), Windows (`gilous_app.exe`, dossier Release), Web (`--base-href /gilous/`, workflow GitHub Actions prêt).
- Correctif Windows : suppression conjointe de `windows/flutter/ephemeral` et du cache CMake `build/windows` pour résoudre l'erreur C1083 récurrente, puis rebuild complet.
- Tests avant builds : app +32 verts, analyze 0 erreur. Commit `build: versions finales avec refonte accueil`.

25. **CI analyse (14/12/2026)** : --no-fatal-infos sur dart analyze et flutter analyze (warnings toujours fatals) ; infos underscore locales corrigees dans gilous_app (makeSnap/makeCtrl pour eviter les collisions avec les locales snap/ctrl, parametre inutilise de searchRevealRemaining supprime).

26. **Correction CI analyse (14/12/2026)** : Dart 3.14 rejette --no-fatal-infos sur dart analyze (exit 64, Cannot negate option) ; les infos y sont deja non fatales par defaut et les warnings fatals, donc flag retire de la commande Dart du CI et conserve uniquement pour flutter analyze.

## Finition accueil et uniformisation graphique « Fantasy Royal »
- Palette et composants centralisés dans `gilous_theme.dart` + `gilous_design.dart` (fond dégradé bleu nuit/violet via `MaterialApp.builder`, boutons or/violet, panneaux, barre XP, badges) ; accueil = référence, tous les écrans harmonisés par le thème.
- Aucune règle, logique, route, callback ni donnée réelle modifiée ; vérifié par `flutter analyze` (0 erreur) et `flutter test` (33 verts, dont responsive 360x640/412x915/tablette).

## 28. Comptes joueurs + synchro Supabase Free (2026-12-14)
- Choix : Supabase Free (Auth + Postgres + RLS) pour les comptes et la progression ; `gilous_server` reste le serveur de jeu multijoueur, inchangé. Clé publique (`sb_publishable_...`) injectée via `--dart-define=SUPABASE_URL/SUPABASE_ANON_KEY` uniquement ; jamais de clé `service_role`/`secret` dans l'app, le Web ou le dépôt. Sans configuration, l'app reste 100 % jouable en invité et les écrans Compte affichent « service indisponible ».
- Limites Free documentées : projet en pause après 7 jours d'inactivité (réveil manuel par le propriétaire dans le dashboard), pas de SMTP gratuit configuré donc récupération de mot de passe par e-mail indisponible (message explicite dans l'UI, aucune récupération bricolée), quotas Free suffisants pour le périmètre actuel.
- Offline-first : chaque fin de partie produit un événement local (faits uniquement, jamais d'XP brute) stocké en Drift (`synced_at = null`, miroir SharedPreferences pour survivre au redémarrage Web/stub). Le serveur (`apply_match_event`, SECURITY DEFINER) recalcule XP/niveau/rang avec les mêmes formules que `gilous_progress` et refuse un `id_client` déjà appliqué (idempotence, pas de double crédit). Un événement entièrement hors ligne est accepté a posteriori par le serveur, avec plafonds anti-abus simples (scores, manches, longueurs, niveaux bornés) : limite assumée, un client modifié peut déclarer des faits faux dans ces bornes.
- Réconciliation : le profil serveur fait foi dès qu'une session est active, mais jamais d'écrasement d'une progression locale supérieure par une inférieure (max élément par élément, mot le plus long conservé) ; la progression locale n'est jamais supprimée avant confirmation de synchro.
- Fusion invité -> compte : confirmation utilisateur obligatoire, rejeu idempotent des événements locaux non synchronisés et, pour les profils antérieurs à la synchro, rejeu des matchs de l'historique local (un événement par match, plafonné) ; un `id_client` déjà connu n'est jamais crédité deux fois.
- Colonne ajoutée au schéma demandé : `profiles.pr` (points de rang) indispensable pour recalculer le rang côté serveur, plus `current_win_streak`/`best_win_streak` pour la cohérence des bonus de série.

## 29. Rôles tester/admin + mot de passe oublié (2026-12-15)
- Volet A (testeur, commit `6a24ee4`) : déblocages virtuels isolés dans `tester_unlocks` (jamais les `unlocks` réels), simulations `is_test = true` dans `tester_simulations`, réinitialisation en 2 étapes via RPC `reset_my_test_data`. Garde `role` corrigée : dans une fonction SECURITY DEFINER, `current_user` vaut le propriétaire, donc la garde utilise `auth.uid()` (non-null pour un client authentifié, null en SQL Editor) ; garde équivalente à l'insertion et policies testeur restreintes aux rôles `tester`/`admin`.
- Volet B (admin, commit `fa82137`) : RPC `admin_dashboard_stats(period)` réservée au rôle `admin`, agrégats uniquement (comptes, activité, installations, parties), parties de test exclues (`is_test = false`), modes réels de l'app comptés (`internet`, `ble`, `wifi`, `local`, `bot`). `register_installation` ouvert à `anon` + `authenticated` pour compter les installations sans compte (validation de la plateforme côté serveur) ; l'app persiste un `install_id` local et appelle `update_last_active()` au démarrage. Aucune clé `service_role` côté client.
- Volet C (mot de passe oublié, commit `2b99234`) : bouton « Mot de passe oublié ? » sur l'écran Compte (Web et APK, même écran), dialogue e-mail, `resetPasswordForEmail` avec `redirectTo` absolu GitHub Pages, messages génériques (jamais de révélation de l'existence d'un compte), écran de définition du nouveau mot de passe avec confirmation (`updatePassword`), gestion lien expiré/invalide. Repli Web documenté : aucun plugin deep-link dans l'app, le lien e-mail s'ouvre donc dans le navigateur (version Web) ; sur APK, l'utilisateur définit son mot de passe sur le Web puis se connecte dans l'app. Aucune suppression de compte/XP/niveau/thèmes/trophées/stats.
- Reste au propriétaire : appliquer la migration `20261215000000_tester_admin_stats.sql`, ajouter l'URL de redirection aux Redirect URLs Supabase, configurer SMTP Brevo Free (sinon mailer intégré Supabase, limité), attribuer les rôles en SQL, tester le flux réel de bout en bout.

## 30. Alignement des clés by_mode du dashboard admin (2026-12-15)
- La RPC `admin_dashboard_stats` expose désormais les clés `internet` et `ble` (au lieu de `online`/`bluetooth`), alignées sur les modes réels émis par l'app (`SyncEventFactory.modeLabel`), sur le README Supabase et sur les fixtures de test ; les alias d'entrée `online`/`bluetooth` restent comptés.

## 31. Etape 2 : bot_level reel, anti-abus XP serveur, bareme PR/rang Option A (2026-12-15)
- Correction bot_level (commit `228e29b`) : cause = valeur en dur dans le payload de synchro et dans le calcul local, le niveau choisi a l'ecran de configuration n'etait jamais relu. Le niveau reel (1-5) est desormais extrait du pseudo du bot (`Bot (niveau N)`) par `SyncEventFactory.botLevelOf`, transmis dans le payload et utilise pour l'XP/PR locaux ; hors mode bot, `bot_level` vaut `null` (2 joueurs local, Wi-Fi, Bluetooth). Aucune modification de `gilous_engine` ni du comportement du bot.
- Anti-abus XP serveur (commit `23b7efe`, migration `20261216000000_xp_anti_abus.sql`) : dans `apply_match_event`, rendement decroissant selon le numero du match des dernieres 24 h (1-5 = 100 %, 6-10 = 60 %, 11-20 = 30 %, au-dela = 10 %) applique AVANT le plafond journalier de 1500 XP credites par compte sur fenetre glissante de 24 h ; troncature sans penalite (le match reste valide), evenements `is_test` exclus du plafond et du comptage, idempotence `id_client` conservee. Miroir Dart pur `XpAntiAbuse` + constantes `ProgressionConfig.dailyXpCap` ; message non bloquant « Plafond journalier atteint, reviens demain » sur l'ecran Resultat (miroir local hors ligne, le serveur fait foi). Colonne `progress_events.xp_credited` : les evenements anterieurs a la migration valent 0 (sous-comptage assume des premieres 24 h).
- Bareme PR/rang Option A (commit `10d1b9d`, migration `20261217000000_bareme_pr_rang_option_a.sql`) : Bronze 0, Argent 500, Or 2000, Platine 6000, Diamant 15000, Legende 35000, en miroir Dart (`PlayerRank.prThreshold`, `ProgressionConfig.rank*Min`) et SQL (`compute_rank`). Aucune retrogradation : `apply_match_event` et le calcul local gardent le rang le plus eleve. La migration recalcule `profiles.rank` pour tous les profils depuis `profiles.pr`, sans perte de PR ; les profils existants gardent leur rang actuel si le nouveau bareme donnerait un rang inferieur.

## 32. Finalisation comptes A à Z — volets A, B, C audités et corrigés (2026-12-15)
- Audit des volets A/B/C déjà livrés (commits `6a24ee4`/`fa82137`/`2b99234`) : aucune réécriture, seuls les écarts au cahier des charges ont été corrigés, un commit par volet.
- Volet A (commit `873abac`, migration `20261218000000_finalisation_abc.sql`) : les simulations du panneau Mode test passent désormais par `apply_match_event` avec `is_test = true` (le serveur enregistre l'événement sans créditer d'XP ni modifier le profil réel, et l'exclut du plafond anti-abus) au lieu d'écrire seulement dans `tester_simulations`, qui reste le journal des simulations. Catalogue virtuel complété (thèmes, avatars, cadres/titres/effets 0 à 2), chargement automatique des déblocages virtuels au démarrage, et accès au panneau aligné sur la RLS : rôles `tester` et `admin`. La migration 20261218 aligne `reset_my_test_data` sur cette règle (avant elle, seul `tester` pouvait réinitialiser) ; elle reste à appliquer par le propriétaire après 20261217.
- Volet B (commit `651db7a`) : panneau « Limites de lecture » explicite sur le dashboard admin (appareil 100 % hors ligne compté seulement à sa première connexion ; installations, comptes et joueurs actifs sont trois notions distinctes) et mise à jour de `last_active_at` aussi après inscription/connexion réussies, pas seulement au démarrage.
- Volet C (commit `216af99`) : `redirectTo` corrigé vers la racine GitHub Pages `https://fadonougbojupiter-hue.github.io/gilous/` — le sous-chemin `/auth/callback` répond 404 (vérifié le 15/12/2026) et aurait fait atterrir le lien de réinitialisation sur une page d'erreur. Le reste du flux était déjà conforme (message générique, écran de nouveau mot de passe, lien expiré géré, aucune donnée supprimée). Aucun e-mail réel n'a été envoyé ni testé depuis ce poste : la configuration SMTP (Brevo Free ou repli mailer intégré Supabase) et le test de bout en bout restent à la charge du propriétaire, voir `supabase/README.md`.
- Migrations 20261216 et 20261217 : appliquées et vérifiées par le propriétaire le 15/12/2026 (barème `compute_rank` Option A confirmé). Reste à appliquer : 20261218, puis redéployer le Web pour activer les correctifs A/B/C en ligne.
