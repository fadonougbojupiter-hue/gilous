# ROADMAP — A À Z GILOUS

Source de vérité : [CAHIER_DES_CHARGES.md](file:///c:/gilous/CAHIER_DES_CHARGES.md) (règlement section 2 figé).

## État courant
- **Lot actif** : Lot B (Phases 3, 4)
- **Phase en cours** : Phase 4 — Mode Internet : serveur, salles, reconnexion
- **Dernière phase terminée** : Phase 3 (tag `phase-3`, parcours complet 2 joueurs sur un appareil testé dans `gilous_app`)
- **Environnement vérifié (`flutter doctor`)** :
  - Flutter 3.50.1 / Dart 3.14.0 (OK)
  - Web (Chrome, Edge) : disponible (OK)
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
  - Protocole JSON (join, ready, announce, pick, submit, snapshot, event, ping, error) numéroté + reconnexion 60 s.
  - Serveur WebSocket (`shelf`), salles privées code 6 chars (sans O/0/I/1), battement 5 s, expiration 10 min, revalidation dictionnaire côté serveur.
  - Tests d'intégration : 2 clients simulés, partie complète, coupure 30 s + reconnexion, latence élevée.
  - Tag Git : `phase-4`.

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
- Aucun test en échec à ce stade.
- **Blocages environnement** :
  - Compilation Android APK/AAB impossible sur cette machine sans Android SDK (`flutter doctor`).
  - Compilation Windows desktop native impossible sans Visual Studio C++.
  - Compilation iOS/macOS impossible sous Windows.
  - Tests Bluetooth LE réels impossibles sans 2 appareils physiques.

## Actions à faire par le propriétaire
1. Arbitrer les points provisoires A1 à A9 de l'Annexe A quand vous le souhaitez (sans urgence, le développement continue avec les valeurs provisoires).
2. Pour compiler Android / Windows localement : installer Android SDK (via Android Studio) et/ou Visual Studio (« Développement Desktop en C++ »).
3. Pour tester Bluetooth LE réel et iOS/macOS : prévoir 2 téléphones physiques et un Mac (ou CI macOS pour IPA) lors des lots C/D.
