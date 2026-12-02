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
