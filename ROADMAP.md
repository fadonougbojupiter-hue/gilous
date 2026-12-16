# ROADMAP — A À Z GILOUS

Source de vérité : [CAHIER_DES_CHARGES.md](file:///c:/gilous/CAHIER_DES_CHARGES.md) (règlement section 2 figé).

## État courant
- **Lot actif** : Lot E1 — Corrections critiques v2.0 (Phases 9 à 12)
- **Phase en cours** : Phase 10 — Nom « A à Z Gilous » (5 plateformes) et APK universel
- **Dernière phase terminée** : Phase 13 (Nouveau Départage v2.0 complet, livré le 12/12/2026 — voir bloc Phase 13 ci-dessous ; Phase 16 identité sonore déjà livrée le 11/12/2026)
- **Nouvelle fonctionnalité implémentée** : « 5 meilleurs mots de fin de manche » (Section 3.2, 4, 5, 9, 12, A10)
  - `gilous_dict` : `FrenchDictionary.findBestWords()` avec tri points décroissants puis alphabétique (A10), formes accentuées conservées.
  - `gilous_engine` : appel automatique en `_finalizeRound`, résultat inclus dans `RoundState.bestWords` et protocole JSON.
  - `gilous_app` : affichage dans `_RoundSummaryView` avec points, surbrillance si mot du joueur dans la liste.
  - Tests unitaires (`gilous_dict`), d'intégration (`gilous_engine`), widget (`gilous_app`) tous verts.
- **Environnement vérifié (`flutter doctor -v`, 09/12/2026)** :
  - Flutter 3.50.1 / Dart 3.14.0 (OK)
  - Web / Chrome / Edge : disponibles (OK — Phase 3 validée manuellement dans Chrome)
  - Android toolchain : Android SDK 36.0.0 détecté (`C:\Users\Masters\AppData\Local\Android\sdk`, installé par le propriétaire via Android Studio) mais composant `cmdline-tools` manquant et statut de licences inconnu selon le doctor ; dossier `cmdline-tools` absent du SDK (vérifié). **Build APK debug réussi le 09/12/2026** (`app-debug.apk`, 176,6 Mo) : Gradle a installé automatiquement NDK 28.2.13676358, CMake 3.22.1 et les plateformes Android 34/35/36 ; avertissement KGP non bloquant sur `ble_peripheral` et `nsd_android`.
  - Windows desktop : Visual Studio (C++) manquant — **laissé tomber pour l'instant sur décision du propriétaire (09/12/2026)**, aucun téléchargement.
  - iOS / macOS : impossible sur machine Windows (nécessite macOS / CI)

## Règles officielles v1.0 validées (ex-Annexe A1 à A11, validées le 09/12/2026)
Toutes ces valeurs sont isolées dans `packages/gilous_engine/lib/src/rules_config.dart` (et `BotController` pour A11) et confirmées par le propriétaire comme règles officielles de la version 1.0 :
- **A1** : Mot de 9 lettres = 18 points (double), 1 pt/lettre sinon, aucun autre bonus.
- **A2** : Lettre d'une mauvaise catégorie refusée, -3 points, le choisisseur rechoisit dans le temps restant ; les 26 lettres restent cliquables.
- **A3** : Délai de 20 s dépassé = lettre tirée au hasard dans la catégorie annoncée, sans pénalité.
- **A4** : Nombre de manches proposé : 1, 3, 5 ou 7 ; vainqueur au total de points cumulé.
- **A5** : Départage uniquement en cas d'égalité de score total en fin de match.
- **A6** : Départage sans gagnant après 30 s : nouveau mot (30 s) jusqu'à 3 mots, puis mort subite (plus long mot valide en 60 s), sinon match nul.
- **A7** : Un seul mot par manche, soumission unique et définitive, validité révélée en fin de manche (fin quand les deux ont validé ou à 3:00).
- **A8** : Accents acceptés (comparaison normalisée sans accent), tirets/apostrophes exclus, mots d'une lettre acceptés si présents au dictionnaire.
- **A9** : Déconnexion > 60 s = manche perdue ; match perdu après 2 manches manquées.
- **A10** : 5 meilleurs mots de fin de manche triés par points décroissants puis ordre alphabétique (formes accentuées conservées).
- **A11** : Mode contre le bot à 5 niveaux (longueurs visées, fenêtres de temps, erreurs de catégorie 15%/8%/3%/0%/0%, départage 25%→100%).

---

## Feuille de route par lots et phases

### Lot A — Fondations, moteur et dictionnaire (Phases 0, 1, 2)
- [x] **Phase 0 : Prototypes de risque & matrice de compatibilité**
  - Monorepo créé (`packages/` + `apps/gilous_app`) et protocole JSON partagé (`ProtocolMessage`, `RoomCodeGenerator`).
  - Prototype serveur HTTP + WebSocket local (`LocalWifiHost` + `WsGameTransport`) validé par test d'intégration boucle locale.
  - Prototype fragmentation/réassemblage BLE GATT (`BleChunker`/`BleReassembler`) validé pour MTU 23.
  - Dépendances vérifiées sur pub.dev : `nsd` (5.0.1 : iOS/macOS/Android/Windows), `flutter_blue_plus` (2.3.16 : iOS/Web/Linux/macOS/Android/Windows), `ble_peripheral` (2.4.0 : iOS/macOS/Android/Windows).
  - Matrice section 8 confirmée : tests BLE réels, mDNS LAN réel et builds iOS/macOS/Android/Windows marqués « à vérifier par le propriétaire » faute de matériel/SDK sur ce poste.
  - Tag Git : `phase-0`.
- [x] **Phase 1 : `gilous_engine`, `rules_config.dart` et tests unitaires**
  - `RulesConfig` complet (valeurs provisoires Annexe A centralisées).
  - Modèles et moteur complet (`GameEngine`, `WordNormalizer`, tirage au sort, alternance annonceur/choisisseur, multiensemble 9 lettres, score +18 pts pour 9 lettres, pénalité -3 pts, délais 20s/3min/60s, départage 3 mots + mort subite, sauvegarde/restauration par instantané JSON).
  - **Nouveau** : `RoundState.bestWords` (liste des 5 meilleurs mots), `_finalizeRound` appelle `dictionary.findBestWords()` en fin de manche.
  - 10/10 tests verts, incluant simulation aléatoire de 2 000 parties sans état incohérent.
  - Tag Git : `phase-1`.
- [x] **Phase 2 : `gilous_dict` et script de génération**
  - Script reproductible `tools/build_dict/build_dict.py` (source Wiktionnaire français `wiktextract` / `kaikki.org`, licence CC BY-SA, `inclusions.txt`, `exclusions.txt`).
  - Dictionnaire produit : 153 527 mots normalisés (1 à 9 lettres), `347.7 Ko` gzippé (< 3 Mo), chargement < 2 s et validation < 50 ms.
  - **Liste de contrôle dictionnaire (tâche b)** : sondage complet par catégorie puis 48 exclusions dans `exclusions.txt` (8 prénoms présents via entrées minuscules : Jacques, Alain, Isabelle, François, Catherine, Robert, Richard, Sylvie ; 40 anglicismes : computer, hello, water, house, email, meeting, phone, internet, software, hardware, challenge, leader, manager, marketing, business, kid, girl, boy, idea, man, hand, love, life, country, people, system, slow, hard, yes, back, body, party, book, job, coach, stress, stop, test, parking, weekend), régénération hors ligne depuis la source locale déjà présente (aucun téléchargement). Homographes français conservés et documentés dans `exclusions.txt` (pierre, olivier, louis, pascal, jean, marie, thé, part, place, point, question, minute, parent, face, art, change, moment, air, force, table, issue, user, car, service, office, lot, case). 6 tests de contrôle ajoutés dans `gilous_dict_test.dart` (pluriels, conjugaisons, accents avec/sans accent, prénoms refusés, anglais refusés, homographes conservés) : suite dictionnaire 25/25 verte.
  - Départage produit : 2 000 mots courants (6 à 9 lettres, `7.0 Ko` gzippé) sans ambiguïté d'anagramme.
  - **Nouveau** : formes accentuées conservées pour affichage (`fr_display_words.txt.gz`), fonction `findBestWords()` pour les 5 meilleurs mots de fin de manche.
  - 10/10 tests verts dans `gilous_dict` (dont 6 nouveaux pour `findBestWords`).
  - Tag Git : `phase-2`.

### Lot B — Jeu jouable localement et en ligne (Phases 3, 4)
- [x] **Phase 3 : Interface Flutter, mode « 2 joueurs sur un appareil »**
  - `gilous_app` avec Riverpod, identité visuelle indigo/crème/citron/rouge, polices `Poppins` et `Nunito` embarquées hors ligne, mise en page responsive.
  - Écrans reliés à `GameEngine` et `FrenchDictionary` : Accueil, Profil (pseudo + 12 avatars locaux), Configuration (1/3/5/7 manches), Tirage au sort, Constitution (9 cases, Consonne/Voyelle, clavier A–Z, pénalité -3 pts), Passation d'appareil (masquage mot adverse), Recherche (9 tuiles tactiles, chrono 3:00), Départage, Résultats (sans revanche), Historique de session, Paramètres (sons, vibrations, thème, licences Wiktionnaire CC BY-SA).
  - **Nouveau** : écran de résultat de manche (`_RoundSummaryView`) affiche les 5 meilleurs mots possibles avec points et forme accentuée, mot du joueur repéré dans la liste.
  - Test widget bout en bout vert (`widget_test.dart`) + validation manuelle dans Chrome OK.
  - Tag Git : `phase-3`.
- [x] **Phase 4 : Mode Internet (`gilous_net` + `gilous_server` + client)**
  - Serveur Dart (`shelf` + `shelf_web_socket`) implémenté dans `packages/gilous_server` (`GilousServer`, `MatchRoom`, code salle 6 chars sans `O/0/I/1`, expiration 10 min, limitation tentatives, revalidation dictionnaire serveur, reconnexion 60 s). Tests d'intégration serveur (`gilous_server_test.dart`, 5/5) verts, dont coupure de 30 s pendant la recherche (horloge contrôlable injectée, sous la grâce A9 de 60 s) puis reconnexion avec instantané complet vérifié (9 lettres, phase de recherche, mot adverse masqué, scores, meilleurs mots en résumé de manche).
  - Client `OnlineMatchController` + `OnlineGameScreen` + intégration `SetupMatchScreen` validés (`online_flow_test.dart` vert).
  - Non-régression complète du Lot B verte (22/22 tests).
  - Tag Git : `phase-4`.

### Lot C — Modes hors Internet (Phases 5, 6)
- [x] **Phase 5 : Mode Wi-Fi local**
  - Hôte HTTP + WebSocket local (`GilousServer(..., enableWebGuest: true)`), servant aussi un client web autonome sur HTTP `/` (contournement mixed-content HTTPS/WS section 8.B).
  - Pont natif `wifi_local_service_io.dart` (découverte & annonce mDNS `_gilous._tcp` via `nsd`, IPv4 LAN) et stub Web `wifi_local_service_stub.dart` (blocage hôte sur navigateur avec message explicite).
  - QR code (`qr_flutter`), scanner QR (`mobile_scanner` + collage manuel), permissions iOS (`NSLocalNetworkUsageDescription`, `NSBonjourServices`), Android (`INTERNET`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`, `CAMERA`) et macOS (`network.server`/`network.client`).
  - Tests `gilous_server` (3/3), `gilous_app` (4/4) et `flutter build web` verts. Tests mDNS LAN réels sur 2 appareils physiques consignés à vérifier par le propriétaire.
  - Tag Git : `phase-5`.
- [x] **Phase 6 : Mode Bluetooth LE**
  - `BleGattTransport` + `BleLocalArbitrator` (UUID GATT personnalisé, fragmentation/réassemblage MTU 23, matrice de compatibilité section 8 `BleCompatibility`).
  - Ponts `ble_service_io.dart` (`flutter_blue_plus` + `ble_peripheral`) et `ble_service_web.dart` (invité Chrome/Edge uniquement, hôte bloqué, fallback clair vers Wi-Fi local / Internet sur combinaisons non supportées).
  - Permissions Android (`BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_ADVERTISE`, `ACCESS_FINE_LOCATION`), iOS/macOS (`NSBluetoothAlwaysUsageDescription`, `NSBluetoothPeripheralUsageDescription`, `device.bluetooth`).
  - Tests verts : `gilous_net` (6/6), `gilous_server` (4/4), `gilous_app` (6/6 dont `ble_flow_test.dart` avec faux service BLE, délai max 20 s).
  - **Non vérifié** : vrai Bluetooth LE entre deux appareils physiques (nécessite 2 téléphones/appareils réels). Note licence : `flutter_blue_plus` 2.x utilisé en `License.nonprofit` (prévoir licence commerciale ou paquet BSD avant publication payante).
  - Tag Git : `phase-6`.

### Lot D — Finitions et livraison 1.0 (Phases 7, 8)
- [x] **Phase 7 : Sons, animations, historique, sauvegarde, export JSON**
  - Script reproductible `tools/build_sounds/gen_sounds.py` générant 4 sons courts PCM WAV (`tile.wav`, `valid.wav`, `penalty.wav`, `victory.wav`) joués via `SoundService` (`audioplayers`).
  - `LocalStorageService` (`shared_preferences`) persistant profil, paramètres, historique et sauvegarde automatique de la partie locale à chaque changement de phase (`btn_resume_match` à l'accueil).
  - Export/Import JSON de l'historique dans `HistoryScreen` (`exportHistoryJson` / `parseHistoryJson`, déduplication par `matchId`).
  - Tests `persistence_test.dart` (2/2) et suite `gilous_app` (8/8) verts.
  - Tag Git : `phase-7`.
- [x] **Phase 8 : Tests multiplateformes, correctifs, exécutables, documentation**
  - `integration_test`, vérifications de performance, builds disponibles (Web, + instructions/CI pour Android/Windows/iOS/macOS), `README.md`.
  - Tag Git : `phase-8`.
  - **README final (tâche d)** : compteurs du dictionnaire mis à jour (153 527 mots), meilleurs mots A10 documentés, test de coupure de 30 s cité, section dictionnaire (liste de contrôle, 48 exclusions, régénération hors ligne ou téléchargement de la source), avertissement explicite sur le bot WIP hors périmètre avec son échec de test connu, arbitrage A1-A10 (A11 en attente séparée).
  - **Livré après le tag phase-8** (commits `54237e6` / `39a2056` / `46ed238`) — fonctionnalité « 5 meilleurs mots de fin de manche » (sections 3.2, 4, 5, 9, 12, A10) :
    - `FrenchDictionary.findBestWords()` (accents conservés, tri A10, 9 lettres = 18 pts).
    - Appel par l'arbitre en fin de manche ; `RoundState.bestWords` + sérialisation JSON.
    - Affichage écran résultat (`game_flow_screen.dart`) + repérage du mot du joueur dans la liste.
    - Tests section 12 : 5 cas dans `gilous_dict_test.dart` + widget test app. Tous verts.
  - **Déplacement libre des lettres (Section 3.2, 5, 12 — livré le 09/12/2026)** : glisser-déposer souris & tactile dans `TactileWordSearchView` (`match_views.dart` — réordonner la rangée, glisser à la position voulue dans le mot, réordonner le mot, remettre dans la rangée, appui simple conservé, tuile unique sans perte ni duplication) ; couvert par `apps/gilous_app/test/tile_drag_drop_test.dart`.
  - **Mode contre le bot (Section 8 bis, A11 — terminé et validé le 09/12/2026)** : 5 niveaux de difficulté via `BotController` (`bot_controller.dart`) + `FrenchDictionary.pickBotWord()`, garde anti-anticipation sur tirage/passation dans `app_state.dart`, et parcours complet bout en bout activé sans `skip` (`bot_flow_test.dart` + 13 tests `bot_controller_test.dart` + 9 tests `gilous_dict_test.dart`).

  - **Optimisation APK & Build AAB Release Android (10/12/2026)** :
    - R8 activé (`isMinifyEnabled = true`, `isShrinkResources = true`, `proguard-rules.pro`) et découpage `--split-per-abi` dans `apps/gilous_app/android/app/build.gradle.kts` : taille réduite de `176,6 Mo` (debug) à **`25,6 Mo`** (`app-arm64-v8a-release.apk`), **`21,8 Mo`** (`app-armeabi-v7a-release.apk`) et **`27,8 Mo`** (`app-x86_64-release.apk`).
    - Configuration de signature via `key.properties` + keystore de test local `upload-keystore.jks` (tous deux exclus par `.gitignore`, avec repli `debug` sur CI).
    - `app-release.aab` (`64,6 Mo`, soit ~61,6 MiB) généré par Gradle (`bundleRelease`), symboles natifs allégés (`libflutter.so` : 169,8 Mo -> 11,3 Mo) et signature vérifiée via `jarsigner -verify`. Note : la CLI `flutter build appbundle --release` sort en code 1 sur ce poste uniquement lors de son contrôle final faute de `cmdline-tools` installé.
  - **Règles du jeu & Aide à la connexion (Mission 5, livré le 10/12/2026)** :
    - Nouvel écran défilant `RulesScreen` (`rules_screen.dart`) accessible depuis l'accueil (`btn_rules`), détaillant les règles officielles (constitution 9 lettres, 20 s / 3 min, scores +18 / pénalité -3, 5 meilleurs mots, départage et déconnexion).
    - Encarts d'aide + modale `(?)` sur `SetupMatchScreen` (Créer & Rejoindre) expliquant la connexion **Wi-Fi local** (même réseau, QR code, autorisation réseau local iOS, limite navigateur hôte) et **Bluetooth LE** (détection, liste des hôtes, compatibilité Chrome/Edge invité vs Safari/iOS Web).
    - Couvert par `apps/gilous_app/test/rules_and_help_test.dart` (2 nouveaux tests) + stabilisation départage de `bot_flow_test.dart`.
    - APK release `--split-per-abi` regénérés avec ces écrans : **`app-arm64-v8a-release.apk`** (`25,6 Mo`), **`app-armeabi-v7a-release.apk`** (`21,8 Mo`), **`app-x86_64-release.apk`** (`27,8 Mo`).
  - **Identité sonore Phase 16 (livré le 11/12/2026, reprise Cline→Kilo)** :
    - Script reproductible `tools/build_audio/gen_audio.py` : 11 sons courts WAV (22050 Hz) + 2 musiques 180 s (6000 Hz, principale/départage) dans `apps/gilous_app/assets/audio/`, **4,6 Mio au total (< 5 Mo vérifié)** ; les 13 fichiers sont présents dans l'APK (`assets/flutter_assets/assets/audio/...`).
    - `SoundService` terminé : SFX via `GilousSound` (volume séparé), `playMusic`/`stopMusic` en boucle avec garde même-piste (volume seul si piste inchangée) ; sélection par `musicTrackForSnapshot` (recherche→`main`, départage→`tiebreak`, sinon arrêt) appliquée par `ref.listen` dans `GameFlowScreen` (local/bot) et `OnlineGameScreen` (Internet/Wi-Fi/BLE), arrêt à la sortie d'écran.
    - Réglages : `AppSettings.musicEnabled/soundVolume/musicVolume` (défauts vrai/1.0/0.8) persistés par `LocalStorageService` (migration douce des anciens réglages), interrupteur Musique + curseurs de volume dans `Paramètres` ; moteur `gilous_engine` inchangé.
    - Tests : `persistence_test.dart` étendu (aller-retour musique/volumes + sélection de piste) et parcours `widget_test.dart` verts ; analyse sans erreur sur les fichiers modifiés.
    - **APK final** : `flutter build apk --release` réussi → **`apps/gilous_app/build/app/outputs/flutter-apk/app-release.apk` (74,4 Mo, universel)** — préférer un `--split-per-abi` (~25,6 Mo arm64) pour la diffusion.
  - **Build Windows natif (11/12/2026, bloqué — action utilisateur requise)** : `flutter build windows --release` échoue après la génération du SDK (`windows-x64-release` OK en 56,6 s) au message « Building with plugins requires symlink support » : le **mode développeur Windows** n'est pas activé et l'écriture registre HKLM est refusée sans droits admin. À faire par le propriétaire : Paramètres → Confidentialité et sécurité → Pour les développeurs → Mode développeur ON, puis relancer `flutter build windows --release` dans `apps/gilous_app` (exe attendu dans `build\windows\x64\runner\Release\`). Visual Studio 2022 C++ est bien installé de son côté ; aucun fichier source n'est en cause.
  - **Phase 13 : Nouveau Départage v2.0 (livré le 12/12/2026)** :
    - Règles §2/§2 bis/A13 : épreuves de 3 minutes enchaînées sur nouveaux tirages de 9 lettres (pondérés fréquence FR, 3-5 voyelles, garde-fou ≥5 mots valides ≥3 lettres via `FrenchDictionary.countFormableWords`), premier mot valide gagne, aucun nul ; tentatives illimitées cadencées 1/s/joueur avec verdict immédiat sans pénalité ; historique conservé dans `TiebreakState.trials` (`TiebreakTrial`/`TiebreakAttempt`), tentatives adverses masquées pendant l'épreuve en cours ; interruptions (`TiebreakOutcome`) : deux absents >60 s ou 3 épreuves sans aucune tentative → match interrompu sans gagnant ; abandon explicite via `GameEngine.forfeitMatch`.
    - Protocole (§220) : messages `tiebreak_start`/`tiebreak_attempt`/`tiebreak_result` émis par `MatchRoom` et `BleLocalArbitrator` (nouvelle épreuve, verdict au seul soumetteur, résultat aux deux joueurs) ; abandon réseau via event `abandon`.
    - UI : vue partagée `TiebreakTrialView` (« Épreuve n° N », chrono, fondu animé entre épreuves, historique des tentatives du joueur courant, bouton Abandonner confirmé) utilisée en local/bot (`_LocalTiebreakView`, sélecteur de joueur humain) et en ligne ; bot adapté §8 bis (probabilité 35→95 % + instant dans l'intervalle du niveau, par épreuve) ; écran Règles mis à jour.
    - Nettoyage v1 : champs A6 supprimés (`tiebreakDuration`, `maxTiebreakScrambledWords`, `suddenDeathDuration`, `tiebreakWordMinLength/MaxLength`, `suddenDeathVowelCount`), `TiebreakStage` et getters de compat supprimés (migration douce des anciens snapshots JSON conservée), `pickTiebreakWord` retiré du moteur, des serveurs et de l'app ; `rulesVersion` → `v2.0-provisional`.
    - Tests : engine 16/16 (8 départage v2 + simulation 2000 parties sans nul), dict 27/27, server 6/6 (dont bout-en-bout `tiebreak_*`), app ciblée verte (bot 13, widget/persistence/online/ble/wifi) ; correctif au passage : `OnlineGameScreen.dispose` ne lit plus `ref` (StateError au démontage).

### Lot E1 — Corrections critiques v2.0 (Phases 9 à 12)
- [x] **Phase 9 : Audit du code existant (v1.4 -> v2.0, 11/12/2026)**
  - **Tests de référence exécutés avant modification** : **73 passés, 0 skip, 0 échec** (`gilous_net` 6, `gilous_engine` 10, `gilous_dict` 25, `gilous_server` 5, `gilous_app` 27).
  - **Phases 0–8 (existantes)** : faites et fonctionnelles (`shared_preferences`, dictionnaire gzippé embarqué 153 527 mots, WebSocket, Wi-Fi local, BLE, Bot, Règles, Glisser-déposer).
  - **Phase 10 (C3/C4 à faire)** : noms plateformes encore en `gilous_app` / `Gilous App` (`AndroidManifest.xml`, `ios/Runner/Info.plist`, `macos/Runner`, `windows/runner`, `web/index.html`, `web/manifest.json`) et libellés `A À Z GILOUS` dans l'UI ; pas d'APK universel récent ni de `ANDROID_COMPATIBILITY.md`.
  - **Phase 11 (C1 à corriger)** : `GilousServer` écoute déjà sur `InternetAddress.anyIPv4`, mais `_pickLanIpv4()` ne filtre ni interfaces VPN/virtuelles/Docker/mobile ni adresses non privées et retombe sur `'127.0.0.1'` ; `WifiHostInfo.qrPayload` génère `gilous://wifi?...` au lieu d'une URL web `http://<IPv4>:<port>/join?c=<CODE>` ; absence de champs manuels IP + Port avec validation anti-`localhost` côté invité.
  - **Phase 12 (C2 à optimiser)** : `FrenchDictionary.pickBotWord()` parcourt tous les 153 527 mots à chaque manche (sans index par signature de lettres) ; `BotController` attend artificiellement `40–165 s` en recherche (`_searchWindows`) et `1–6 s` en constitution (au lieu de validation immédiate silencieuse + `400–1 200 ms` sur les lettres).
  - **Lots suivants E2/V1/C/F (Phases 14–22, à faire ultérieurement)** : dictionnaire tous mots valides + définitions, `gilous_progress` / Arena / thèmes / SQLite drift / GitHub Pages `--no-web-resources-cdn` (départage v2 livré en Phase 13, audio 180 s livré en Phase 16).
  - **Hors ligne (C5)** : audit positif au lancement (aucune requête réseau au démarrage ni en modes hors ligne).
- [ ] **Phase 10 : Nom « A à Z Gilous » et APK universel**
- [ ] **Phase 11 : Wi-Fi local, sélection IPv4, QR code et saisie manuelle**
- [ ] **Phase 12 : Bot rapide (index par signature, < 300 ms, sans attente artificielle)**

---

## Tests en échec / Blocages
- **Aucun test en échec ni skip (11/12/2026)** : suite de référence 100% verte avant Lot E1 — **73 tests passés** (engine 10, dict 25, net 6, server 5, app 27), 0 skip, 0 échec.
- **Test de performance sensible à la charge** : `responsive_and_perf_test.dart` (chargement du dictionnaire < 2 s) peut varier sous forte charge parallèle ; passe dans la suite complète actuelle.
- **Blocages environnement** :
  - Android : APK release par ABI (`25,6 Mo` arm64 / `21,8 Mo` armv7) et AAB release (`64,6 Mo`, signé par keystore de test local) générés et vérifiés par `jarsigner`. Seul le contrôle post-build de `flutter build appbundle` échoue faute de `cmdline-tools` (test sur téléphone réel restant à faire par le propriétaire).
  - Windows desktop : Visual Studio (C++) manquant — **abandonné pour l'instant sur décision du propriétaire (09/12/2026)**. Compilation EXE Windows non tentée sur ce poste.
  - iOS / macOS : impossible sur machine Windows (nécessite macOS / CI).
  - Bluetooth LE réel entre deux appareils physiques : **non vérifié** (impossible sans 2 appareils physiques).
  - Licence `flutter_blue_plus` 2.x : configurée en `License.nonprofit` (sans dépense) ; avant publication commerciale, acquérir la licence commerciale ou remplacer par un paquet BSD/MIT.

## Actions pour le propriétaire
1. **Tester l'APK sur téléphone Android réel** : installer `apps/gilous_app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (ou `armeabi-v7a` sur ancien mobile 32 bits) via USB (`adb install ...`) ou copie directe.
2. **Tester les modes radio/LAN sur 2 appareils physiques** : valider une partie complète en **Bluetooth LE** (Android/iOS) et la découverte **mDNS / invité web Wi-Fi local** entre 2 appareils réels.
3. **Préparer la publication Android (Play Store)** :
   - Remplacer le keystore de test local dans `apps/gilous_app/android/key.properties` par votre keystore de production (et conserver la clé hors Git).
   - Optionnel : installer « Android SDK Command-line Tools » via Android Studio et accepter les licences (`flutter doctor --android-licenses`) pour lever le dernier avertissement de `flutter build appbundle` et obtenir un `flutter doctor` 100% vert.
4. **Compiler pour iOS / macOS (et Windows)** : exécuter les builds iOS (`.ipa` signé) et macOS sur un Mac avec Xcode ou via `.github/workflows/ci.yml` ; Windows `.exe` reste en suspens tant que Visual Studio (C++) n'est pas installé.
5. **Publication commerciale & serveur** : remplacer ou licencier `flutter_blue_plus` (`License.nonprofit` actuellement) avant diffusion payante, et déployer `gilous_server` derrière TLS (`wss://`).



**Chantier 2 (13/12/2026)** : valeurs provisoires de l'Annexe A appliquees - delai de choix 15 s, penalite mauvaise categorie -1 pt, penalite timeout -1 pt, departage en 3 epreuves (epreuve 3 : 30 s). Regles toujours en `v2.0-provisional` dans `RulesConfig.provisional()`.


## Builds finaux (2026-12-13)

- APK release, Windows release et Web release generes et testes localement.
- Reste : persistance Drift complete sur Web (WasmDatabase) si la version Web doit conserver la progression entre sessions.

## Dictionnaire FR + Mode Dev (2026-12-13)
- Definitions FR corrigees (source frwiktionary), formes completes, 0 definition triviale.
- Bouton Tout debloquer (Mode Dev) dans Collection pour tester les themes.
- Build APK differe sur instruction utilisateur (autres modifications a venir).

## Corrections Wi-Fi / SQLite / drag-drop / Bluetooth (2026-12-13)
- SQLite : sqlite3_flutter_libs dans le pubspec app (crash Arena corrige).
- Wi-Fi : annonce de categorie visible par l'invite ; transition 5 s des
  9 lettres en ligne (moteur + app + page web) ; departage fonctionnel
  pour l'invite web (branche tiebreak ajoutee a la page servie par l'hote).
- Drag and drop fluide en ligne : cles stables + cache widget 1 s.
- Bluetooth hote : initialize() avant isSupported() (cause racine du faux
  "non supporte" sur Redmi 14C) ; permissions legacy ajoutees.
- Tests : app +32, engine +18, server +6, analyze 0 erreur.
- Build APK differe sur instruction utilisateur (feu vert a venir).


## Refonte UI page d'accueil premium (2026-12-14)
- Fait : refonte visuelle complète de `home_screen.dart` (bleu nuit cosmique, or, violet) sans toucher à la logique métier ; header profil/XP, logo central avec lettres flottantes, 3 `PremiumButton`, grille 2x2, bouton Règles, fond étoilé. Tests app +32 verts, analyze 0 erreur. Commit `feat: refonte UI page d'accueil premium`. Build APK en attente du feu vert utilisateur.


## Builds finaux avec refonte accueil (2026-12-14)
- Fait : APK Android, Windows et Web régénérés en release avec la refonte premium de l'accueil. Artefacts dans `apps/gilous_app/build/` (APK `app-release.apk`, Windows `x64/runner/Release/`, Web `web/`). Commit `build: versions finales avec refonte accueil` poussé sur `origin/master`.

## Finition graphique Fantasy Royal — terminée
- [x] Système de design centralisé, accueil raffiné (logo, lettres flottantes, profil), tous les écrans harmonisés, responsive vérifié (360x640, 390x844, 412x915, tablette/desktop).
- [x] `flutter analyze` sans erreur, `flutter test` vert (33 tests).

## Comptes joueurs + synchro Supabase Free (2026-12-14)
- Migrations SQL versionnées dans `supabase/migrations/` (tables `profiles`, `progress_events`, `unlocks`, RLS, RPC `apply_match_event`/`delete_my_account`) : à appliquer par le propriétaire dans le dashboard Supabase (SQL Editor) ou via Supabase CLI — aucun accès SQL distant depuis ce poste, tests d'intégration réels (RLS croisée, anon refusé, inscription app/Web) en attente de cette application.
- Projet Supabase Free : pause après 7 jours d'inactivité (réveil manuel), pas de SMTP gratuit → récupération de mot de passe par e-mail indisponible pour l'instant.
- Secrets GitHub Pages à créer par le propriétaire : `SUPABASE_URL` et `SUPABASE_ANON_KEY` (clé publique uniquement) pour injecter les `--dart-define` dans le build Web.

## Ajouts comptes A à Z : testeur, admin, mot de passe oublié (2026-12-15)
- [x] Volet A — Rôle testeur : accès virtuel (`tester_unlocks`), panneau Mode test (simulations `is_test = true`), reset 2 étapes, garde `role` effective (`auth.uid()`, insertion + update). Commit `6a24ee4`.
- [x] Volet B — Dashboard admin : écran Fantasy Royal (cartes, filtres 1j/7j/30j/90j, barres simples sans dépendance), RPC agrégats `admin_dashboard_stats`, `register_installation` (invités inclus), `update_last_active()` au démarrage. Commit `fa82137`.
- [x] Volet C — Mot de passe oublié : lien sur l'écran Compte, envoi générique, écran nouveau mot de passe avec confirmation, lien expiré géré, repli Web documenté (pas de deep-link APK). Commit `2b99234`.
- Tests : `flutter test` 75 verts (dont `account_roles_test`, `admin_dashboard_test`, `password_reset_test`), `dart test` packages verts, `flutter analyze` 0 erreur (infos `deprecated_member_use` préexistantes uniquement).
- Reste au propriétaire : appliquer `supabase/migrations/20261215000000_tester_admin_stats.sql` (SQL Editor ou `supabase db push`), allowlister la redirection GitHub Pages dans Supabase, configurer SMTP Brevo Free, attribuer les rôles `tester`/`admin` en SQL, valider le flux e-mail réel. Deep-link APK natif différé (plugin type `app_links` à ajouter ultérieurement si souhaité).

## Etape 2 : bot_level, anti-abus XP, bareme PR/rang Option A (2026-12-15)
- [x] Etape 1 : comptes joueurs + synchro Supabase (migrations 20261214/20261215, roles tester/admin, mot de passe oublie).
- [x] Etape 2 : correction bot_level reel dans la synchro (commit `228e29b`).
- [x] Etape 3 : anti-abus XP serveur (plafond 1500 XP/24 h + rendement decroissant, commit `23b7efe`) et bareme PR/rang Option A 0/500/2000/6000/15000/35000 (commit `10d1b9d`).
- [ ] Etape 4 : mot du jour.
- [ ] Etape 5 : hebergement serveur.
- Migrations `20261216000000_xp_anti_abus.sql` et `20261217000000_bareme_pr_rang_option_a.sql` appliquées et vérifiées par le propriétaire le 15/12/2026 (barème Option A confirmé).

## Finalisation comptes A à Z — volets A, B, C (2026-12-15)
- [x] Volet A corrigé (commit `873abac`) : simulations de test via `apply_match_event` (`is_test = true`, aucun XP crédité), catalogue virtuel complet (thèmes/avatars/cadres/titres/effets), auto-chargement des déblocages virtuels, panneau accessible aux rôles `tester` et `admin`, migration `20261218000000_finalisation_abc.sql` (reset tester+admin) créée.
- [x] Volet B corrigé (commit `651db7a`) : limites de lecture affichées au dashboard admin (hors ligne non compté avant première connexion ; installations ≠ comptes ≠ joueurs actifs), `last_active_at` mis à jour après inscription/connexion.
- [x] Volet C corrigé (commit `216af99`) : `redirectTo` racine GitHub Pages (le sous-chemin `/auth/callback` répond 404, vérifié le 15/12/2026) ; flux déjà conforme par ailleurs, aucun envoi d'e-mail réel testé.
- Tests : `flutter test` 82/82, `dart test` (`gilous_progress`) 30/30, `flutter analyze` sans nouvelle erreur (infos préexistantes uniquement). Aucun build APK/Windows lancé.
- Reste au propriétaire : appliquer `20261218000000_finalisation_abc.sql` après 20261217, allowlister la Redirect URL racine `https://fadonougbojupiter-hue.github.io/gilous/` dans Supabase, attribuer les rôles `tester`/`admin` en SQL, configurer SMTP Brevo Free (ou accepter le mailer intégré limité) et tester le flux e-mail réel, redéployer le Web.
