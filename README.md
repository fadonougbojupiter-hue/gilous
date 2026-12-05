# A À Z GILOUS

Jeu de lettres compétitif français à 2 joueurs en manches, développé en Dart et Flutter selon [CAHIER_DES_CHARGES.md](CAHIER_DES_CHARGES.md).

## Architecture (monorepo)

| Paquet | Rôle |
|---|---|
| `packages/gilous_engine` | Moteur pur Dart indépendant de l'interface et du réseau (`RulesConfig`, `GameEngine`, `WordNormalizer`, départage, simulation). |
| `packages/gilous_dict` | Dictionnaire français hors ligne (`153 575` mots de 1 à 9 lettres, `347,8 Ko` gzippé) et `2 000` mots de départage sans ambiguïté d'anagramme. |
| `packages/gilous_net` | Protocole JSON partagé, interface `GameTransport`, transport WebSocket (`WsGameTransport`), fragmentation & transport BLE GATT (`BleChunker`, `BleGattTransport`). |
| `packages/gilous_server` | Serveur WebSocket arbitre (`GilousServer` via `shelf`), client web invité HTTP local, arbitre BLE (`BleLocalArbitrator`). |
| `apps/gilous_app` | Application Flutter (Riverpod) pour Android, iOS, Windows, macOS et Web : mode 2 joueurs sur 1 appareil, Internet, Wi-Fi local, Bluetooth LE, sons, persistance & export/import JSON. |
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

### 3. Lancer ou compiler l'application (`gilous_app`)
```bash
cd apps/gilous_app
flutter pub get
flutter run -d chrome          # Web
flutter build web              # Version déployable Web -> apps/gilous_app/build/web
flutter build apk --release    # Android (nécessite Android SDK)
flutter build windows          # Windows (nécessite Visual Studio C++)
```

## Modes multijoueurs

1. **2 joueurs sur un appareil** : écran de passation automatique avant et après chaque saisie pour masquer le mot à l'adversaire.
2. **Internet** : serveur WebSocket (`wss://` en production, `ws://` en local), codes de salle à 6 caractères sans `O/0/I/1`, battement de cœur 5 s, reconnexion 60 s.
3. **Wi-Fi local (sans Internet)** : l'hôte natif lance un serveur WebSocket + HTTP local, annonce `_gilous._tcp` via mDNS (`nsd`) et affiche un QR code ainsi qu'un lien HTTP permettant à un invité navigateur de jouer sans contenu mixte HTTPS/WS.
4. **Bluetooth LE (sans Internet)** : service GATT personnalisé avec fragmentation par MTU. Un navigateur ne peut pas être hôte ; en invité Web, seuls Chrome et Edge sont compatibles (Safari/iOS Web redirigés vers Wi-Fi local ou Internet).

## Licences et attributions

- **Dictionnaire français** : dérivé du **Wiktionnaire français** via `wiktextract` (`kaikki.org`), sous licence **Creative Commons Attribution – Partage dans les Mêmes Conditions (CC BY-SA)**. Avant publication publique, publier le fichier dérivé sous la même licence.
- **Polices embarquées** : Poppins et Nunito (SIL Open Font License).
- **Bluetooth (`flutter_blue_plus` 2.x)** : configuré avec `License.nonprofit` pour le développement/tests sans frais. Avant toute publication commerciale, acquérir une licence commerciale `flutter_blue_plus` ou basculer vers un paquet BSD/MIT.

## Vérifications restant à la charge du propriétaire

1. **Arbitrage des points provisoires Annexe A (`A1` à `A9`)** dans `packages/gilous_engine/lib/src/rules_config.dart`.
2. **Tests matériels sur 2 appareils réels** :
   - Partie complète en **Bluetooth LE** entre deux téléphones physiques (Android/iOS).
   - Découverte **mDNS** et connexion invité navigateur sur réseau **Wi-Fi local** réel.
3. **Builds cibles absentes sur ce poste Windows** :
   - Installer Android `cmdline-tools` / Visual Studio C++ si compilation locale souhaitée, ou utiliser `.github/workflows/ci.yml`.
   - Compiler et signer **iOS (IPA)** et **macOS** sur Mac ou via CI macOS.
4. **Déploiement serveur** : héberger `gilous_server` derrière un proxy TLS (`wss://`) avant diffusion publique.
