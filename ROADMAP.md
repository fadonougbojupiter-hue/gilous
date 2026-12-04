# ROADMAP — A À Z GILOUS

Source de vérité : [CAHIER_DES_CHARGES.md](file:///c:/gilous/CAHIER_DES_CHARGES.md) (règlement section 2 figé).

## État courant
- **Lot actif** : Lot B (Phase 4 en cours — bloquée par absence du SDK Dart/Flutter exécutable sur le poste)
- **Phase en cours** : Phase 4 — Mode Internet : serveur, salles, reconnexion (`online_flow_test.dart` et non-régression à revalider après restauration de Flutter/Dart)
- **Dernière phase terminée** : Phase 3 (tag `phase-3`) — Lot A (`phase-0`, `phase-1`, `phase-2`) et Phase 3 verts et tagués
- **Environnement vérifié** :
  - ⚠️ **Blocage SDK détecté le 2026-12-04** : `flutter` et `dart` absents du `PATH` ; `C:\src\flutter\bin\flutter.bat`, `dart.bat` et `C:\src\flutter\bin\cache\dart-sdk\bin\dart.exe` manquants (`C:\flutter` inaccessible). Aucun autre dossier que `C:\gilous` n'a été touché conformément à la consigne.
  - Web (Chrome, Edge) : disponible
  - Android toolchain : absent (Android SDK non installé)
  - Windows desktop : absent (Visual Studio C++ non installé)
  - iOS / macOS : impossible sur machine Windows (nécessite macOS / CI)

## Valeurs provisoires appliquées (Annexe A, en attente d'arbitrage)
Toutes ces valeurs sont isolées dans `packages/gilous_engine/lib/src/rules_config.dart` :
- **A1** : Mot de 9 lettres = 18 points (double), 1 pt/lettre sinon, aucun autre bonus.
- **A2** : Lettre d'une mauvaise catégorie refusée, -3 points, le choisisseur rechoisit dans le temps restant ; les 26 lettres restent cliquables.
- **A3** : Délai de 20 s dépassé = lettre tirée au hasard dans la catégorie annoncée, sans pénalité.
- **A4** : Nombre de manches proposé : 1, 3, 5 ou 7 ; vainqueur au total de points cumulé.
- **A5** : Départage uniquement en cas d'égalité de score total en fin de match.
- **A6** : Départage sans gagnant après 30 s : nouveau mot (30 s) jusqu'à 3 mots, puis mort subite (plus long mot valide en 60 s), sinon match nul.
- **A7** : Un seul mot par manche, soumission unique et définitive, validité révélée en fin de manche (fin quand les deux ont validé ou à 3:00).
- **A8** : Accents acceptés (comparaison normalisée sans accent), tirets/apostrophes exclus, mots d'une lettre acceptés si présents au dictionnaire.
- **A9** : Déconnexion > 60 s = manche perdue ; match perdu après 2 manches manquées.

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
  - 10/10 tests verts, incluant simulation aléatoire de 2 000 parties sans état incohérent.
  - Tag Git : `phase-1`.
- [x] **Phase 2 : `gilous_dict` et script de génération**
  - Script reproductible `tools/build_dict/build_dict.py` (source Wiktionnaire français `wiktextract` / `kaikki.org`, licence CC BY-SA, `inclusions.txt`, `exclusions.txt`).
  - Dictionnaire produit : 153 575 mots normalisés (1 à 9 lettres), `347.8 Ko` gzippé (< 3 Mo), chargement < 2 s et validation < 50 ms.
  - Départage produit : 2 000 mots courants (6 à 9 lettres, `7.0 Ko` gzippé) sans ambiguïté d'anagramme.
  - 4/4 tests verts dans `gilous_dict`.
  - Tag Git : `phase-2`.

### Lot B — Jeu jouable localement et en ligne (Phases 3, 4)
- [x] **Phase 3 : Interface Flutter, mode « 2 joueurs sur un appareil »**
  - `gilous_app` avec Riverpod, identité visuelle indigo/crème/citron/rouge, polices `Poppins` et `Nunito` embarquées hors ligne, mise en page responsive.
  - Écrans reliés à `GameEngine` et `FrenchDictionary` : Accueil, Profil (pseudo + 12 avatars locaux), Configuration (1/3/5/7 manches), Tirage au sort, Constitution (9 cases, Consonne/Voyelle, clavier A–Z, pénalité -3 pts), Passation d'appareil (masquage mot adverse), Recherche (9 tuiles tactiles, chrono 3:00), Départage, Résultats (sans revanche), Historique de session, Paramètres (sons, vibrations, thème, licences Wiktionnaire CC BY-SA).
  - Test widget bout en bout vert (`widget_test.dart`).
  - Tag Git : `phase-3`.
- [ ] **Phase 4 : Mode Internet (`gilous_net` + `gilous_server` + client)**
  - Serveur Dart (`shelf` + `shelf_web_socket`) implémenté dans `packages/gilous_server` (`GilousServer`, `MatchRoom`, code salle 6 chars sans `O/0/I/1`, expiration 10 min, limitation tentatives, revalidation dictionnaire serveur, reconnexion 60 s). Tests d'intégration serveur (`gilous_server_test.dart`, 2/2) passés avant redémarrage.
  - Client `OnlineMatchController` + `OnlineGameScreen` + intégration `SetupMatchScreen` écrits dans `apps/gilous_app`.
  - À terminer dès restauration de Flutter/Dart : valider `online_flow_test.dart` (blocage précédent sur `leave()` corrigé, non retesté faute d'exécutable `flutter`), exécuter la non-régression complète du Lot B, commiter et tagger `phase-4`.

### Lot C — Modes hors Internet (Phases 5, 6)
- [ ] **Phase 5 : Mode Wi-Fi local**
  - Hôte WebSocket `dart:io`, QR code (adresse + port + code), découverte mDNS (`nsd`), serveur HTTP invité Web.
  - Tag Git : `phase-5`.
- [ ] **Phase 6 : Mode Bluetooth LE**
  - Implémentation `GameTransport` BLE (fragmentation/réassemblage GATT, gestion permissions Android/iOS, fallback clair vers Wi-Fi/Internet sur combinaisons non supportées).
  - Tag Git : `phase-6`.

### Lot D — Finitions et livraison 1.0 (Phases 7, 8)
- [ ] **Phase 7 : Sons, animations, historique, sauvegarde, export JSON**
  - Stockage local `drift`, sauvegarde partie à chaque changement de phase, historique + export/import JSON, animations & sons courts.
  - Tag Git : `phase-7`.
- [ ] **Phase 8 : Tests multiplateformes, correctifs, exécutables, documentation**
  - `integration_test`, vérifications de performance, builds disponibles (Web, + instructions/CI pour Android/Windows/iOS/macOS), `README.md`.
  - Tag Git : `phase-8`.

---

## Tests en échec / Blocages
- **Blocage critique (2026-12-04)** : les exécutables `flutter.bat` et `dart.exe` ont disparu de `C:\src\flutter\bin` et `C:\src\flutter\bin\cache\dart-sdk\bin`, et `flutter` n'est plus dans le `PATH`. Les tests/builds Dart et Flutter (`online_flow_test.dart`, non-régression Phase 4, Phases 5 à 8) sont donc bloqués tant que Flutter/Dart n'est pas restauré sur le poste (interdiction de modifier des dossiers hors `C:\gilous`).
- **Blocages environnement initiaux** :
  - Compilation Android APK/AAB impossible sur cette machine sans Android SDK (`flutter doctor`).
  - Compilation Windows desktop native impossible sans Visual Studio C++.
  - Compilation iOS/macOS impossible sous Windows.
  - Tests Bluetooth LE réels impossibles sans 2 appareils physiques.

## Actions à faire par le propriétaire
1. **Urgent** : restaurer ou réinstaller Flutter SDK (avec `dart.exe` et `flutter.bat`) et l'ajouter au `PATH` (vérifier avec `flutter doctor`), puis relancer la session pour terminer la validation de la Phase 4 et enchaîner sur les Lots C et D.
2. Arbitrer les points provisoires A1 à A9 de l'Annexe A quand vous le souhaitez (sans urgence, le développement continue avec les valeurs provisoires).
3. Pour compiler Android / Windows localement : installer Android SDK (via Android Studio) et/ou Visual Studio (« Développement Desktop en C++ »).
4. Pour tester Bluetooth LE réel et iOS/macOS : prévoir 2 téléphones physiques et un Mac (ou CI macOS pour IPA) lors des lots C/D.
