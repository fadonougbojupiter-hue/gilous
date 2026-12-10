# A À Z GILOUS

Jeu de lettres compétitif français à 2 joueurs en manches, développé en Dart et Flutter selon [CAHIER_DES_CHARGES.md](CAHIER_DES_CHARGES.md).

## Architecture (monorepo)

| Paquet | Rôle |
|---|---|
| `packages/gilous_engine` | Moteur pur Dart indépendant de l'interface et du réseau (`RulesConfig`, `GameEngine`, `WordNormalizer`, départage, simulation). |
| `packages/gilous_dict` | Dictionnaire français hors ligne (`153 527` mots de 1 à 9 lettres, `347,7 Ko` gzippé) et `2 000` mots de départage sans ambiguïté d'anagramme. Pluriels, conjugaisons et accents acceptés ; prénoms et anglicismes exclus via `tools/build_dict/exclusions.txt` (voir section Dictionnaire ci-dessous). |
| `packages/gilous_net` | Protocole JSON partagé, interface `GameTransport`, transport WebSocket (`WsGameTransport`), fragmentation & transport BLE GATT (`BleChunker`, `BleGattTransport`). |
| `packages/gilous_server` | Serveur WebSocket arbitre (`GilousServer` via `shelf`), client web invité HTTP local, arbitre BLE (`BleLocalArbitrator`). |
| `apps/gilous_app` | Application Flutter (Riverpod) pour Android, iOS, Windows, macOS et Web : modes 2 joueurs sur 1 appareil, contre le bot (5 niveaux A11), Internet, Wi-Fi local, Bluetooth LE, glisser-déposer libre des tuiles, 5 meilleurs mots de fin de manche, sons, persistance & export/import JSON. |
| `tools/build_dict` | Pipeline reproductible d'extraction Wiktionnaire français (`build_dict.py`, `inclusions.txt`, `exclusions.txt`). |
| `tools/build_sounds` | Générateur reproductible des 4 effets sonores WAV (`gen_sounds.py`). |

## Prérequis

- **Flutter** (canal stable, testé avec 3.50.1 / Dart 3.14.0).
- Pour compiler **Android** : Android SDK avec `cmdline-tools`.
- Pour compiler **Windows desktop** : Visual Studio (« Développement Desktop en C++ »).
- Pour compiler **iOS / macOS** : machine macOS avec Xcode ou le workflow CI `.github/workflows/ci.yml`.

## Exécution rapide

### 1. Lancer tous les tests automatiques
```powershell
foreach ($p in @('packages\gilous_engine','packages\gilous_dict','packages\gilous_net','packages\gilous_server')) {
  Push-Location $p; dart pub get; dart analyze; dart test; Pop-Location
}
Push-Location apps\gilous_app; flutter pub get; flutter analyze; flutter test; Pop-Location
```

### 2. Lancer le serveur Internet (`gilous_server`)
```bash
cd packages/gilous_server
dart pub get
PORT=8080 dart run bin/server.dart
```
Ou compiler un exécutable serveur autonome :
```bash
dart compile exe packages/gilous_server/bin/server.dart -o build/gilous_server.exe
```

### 3. Lancer, compiler et installer l'application (`gilous_app`)
```bash
cd apps/gilous_app
flutter pub get
flutter run -d chrome                            # Web (dev)
flutter build web                                # Version déployable Web -> apps/gilous_app/build/web
flutter build apk --release --split-per-abi      # APK allégés par ABI (~25,6 Mo arm64, ~21,8 Mo armv7)
flutter build appbundle --release                # Bundle Play Store (.aab -> build/app/outputs/bundle/release/)
flutter build windows                            # Windows (nécessite Visual Studio C++)
```

#### Installation de l'APK sur téléphone Android
Les APK optimisés (`isMinifyEnabled` + `isShrinkResources` + découpage ABI) se trouvent dans `apps/gilous_app/build/app/outputs/flutter-apk/` :
- **`app-arm64-v8a-release.apk`** (~25,6 Mo) : pour la grande majorité des téléphones Android récents (64 bits).
- **`app-armeabi-v7a-release.apk`** (~21,8 Mo) : pour les appareils Android plus anciens (32 bits).
- Installation via USB (`adb`) : `adb install apps/gilous_app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`, ou en copiant le fichier `.apk` sur le téléphone puis en ouvrant le fichier (autoriser l'installation depuis cette source).

#### Signature Android Release / Play Store (AAB)
Le fichier `apps/gilous_app/android/app/build.gradle.kts` charge automatiquement `apps/gilous_app/android/key.properties` s'il est présent (et se replie sur la signature `debug` en CI). Ne jamais committer `key.properties` ni `*.jks` / `*.keystore` (protégés par `.gitignore`). Un keystore de test local peut être utilisé en développement ; pour le Play Store, générez un keystore de production (`keytool -genkey ...`) et renseignez `key.properties`.

## Modes de jeu et règles v1.0

Les règles officielles v1.0 incluent la section 2 du cahier des charges ainsi que les points **A1 à A11** validés dans `packages/gilous_engine/lib/src/rules_config.dart` et `BotController` :

1. **2 joueurs sur un appareil** : écran de passation automatique avant et après chaque saisie pour masquer le mot à l'adversaire.
2. **Contre le bot (5 niveaux, A11)** : adversaire géré localement hors ligne (niveaux 1 à 5, de débutant à expert), sans lecture du mot du joueur.
3. **Internet** : serveur WebSocket (`wss://` en production, `ws://` en local), codes de salle à 6 caractères sans `O/0/I/1`, battement de cœur 5 s, reconnexion 60 s (coupure de 30 s testée bout en bout avec 2 clients simulés et instantané complet à la reconnexion, dans `packages/gilous_server/test/gilous_server_test.dart`).
4. **Wi-Fi local (sans Internet)** : l'hôte natif lance un serveur WebSocket + HTTP local, annonce `_gilous._tcp` via mDNS (`nsd`) et affiche un QR code ainsi qu'un lien HTTP permettant à un invité navigateur de jouer sans contenu mixte HTTPS/WS.
5. **Bluetooth LE (sans Internet)** : service GATT personnalisé avec fragmentation par MTU. Un navigateur ne peut pas être hôte ; en invité Web, seuls Chrome et Edge sont compatibles (Safari/iOS Web redirigés vers Wi-Fi local ou Internet).

Pendant la phase de recherche, le **déplacement libre des lettres** (glisser-déposer souris et écran tactile) permet de réorganiser la rangée, placer une tuile à l'endroit voulu, réordonner le mot ou remettre une tuile dans la rangée tout en conservant le simple appui. À la fin de chaque manche, les **5 meilleurs mots** formables avec les 9 lettres sont affichés avec leurs points (A10).

## Dictionnaire : liste de contrôle et régénération

- Pluriels (y compris irréguliers), conjugaisons courantes et accents (avec ou sans accent) sont acceptés. Les prénoms et anglicismes présents dans la source sont refusés via les 48 exclusions de `tools/build_dict/exclusions.txt` ; les homographes français à part entière (pierre, olivier, thé, place, point, user…) sont conservés et documentés dans ce fichier. Couverture complète par les tests de `packages/gilous_dict/test/gilous_dict_test.dart` (groupe « liste de controle dictionnaire »).
- Régénération hors ligne si la source est déjà présente localement : `python tools/build_dict/build_dict.py` (lit `tmp/kaikki-french.jsonl.gz` par défaut). Sinon, télécharger d'abord la source depuis kaikki.org (environ 59 Mo) selon `tools/build_dict/README.md`, puis relancer le script. Vérifier ensuite avec `dart test` dans `packages/gilous_dict`.

## Licences et attributions

- **Dictionnaire français** : dérivé du **Wiktionnaire français** via `wiktextract` (`kaikki.org`), sous licence **Creative Commons Attribution – Partage dans les Mêmes Conditions (CC BY-SA)**. Avant publication publique, publier le fichier dérivé sous la même licence.
- **Polices embarquées** : Poppins et Nunito (SIL Open Font License).
- **Bluetooth (`flutter_blue_plus` 2.x)** : configuré avec `License.nonprofit` pour le développement/tests sans frais. Avant toute publication commerciale, acquérir une licence commerciale `flutter_blue_plus` ou basculer vers un paquet BSD/MIT.

## Vérifications restant à la charge du propriétaire

1. **Test APK sur téléphone réel** : installer et tester `app-arm64-v8a-release.apk` sur un appareil Android physique.
2. **Tests matériels sur 2 appareils réels** :
   - Partie complète en **Bluetooth LE** entre deux téléphones physiques (Android/iOS).
   - Découverte **mDNS** et connexion invité navigateur sur réseau **Wi-Fi local** réel.
3. **Signature Play Store & cibles hors Windows** :
   - Remplacer le keystore de test local dans `apps/gilous_app/android/key.properties` par un keystore de production avant mise en ligne Play Store ; installer `cmdline-tools` via Android Studio pour supprimer l'avertissement final de `flutter build appbundle`.
   - Compiler et signer **iOS (IPA)** et **macOS** sur Mac ou via `.github/workflows/ci.yml` (et Windows `.exe` seulement si Visual Studio C++ est installé).
4. **Déploiement serveur & licences** : héberger `gilous_server` derrière un proxy TLS (`wss://`) et basculer `flutter_blue_plus` hors `License.nonprofit` avant publication commerciale payante.
