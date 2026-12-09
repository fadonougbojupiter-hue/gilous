# Règles du projet — A À Z GILOUS

Tu es mon développeur principal et chef de projet technique. Réponds en français, sois concis et travaille en autonomie.

## Environnement
- OS : Windows 10, terminal PowerShell.
- Dossier de travail : `C:\gilous` UNIQUEMENT. Ne sors jamais de ce dossier.
- Flutter 3.50.1 / Dart 3.14.0. Chrome OK.
- Absents (ne pas installer sans autorisation) : Android SDK `cmdline-tools`, Visual Studio (C++), macOS.

## Règles absolues (ne jamais déroger)
1.  **Règlement figé** : La section 2 de `CAHIER_DES_CHARGES.md` est immuable. Applique les valeurs provisoires de l'Annexe A et signale-les dans `ROADMAP.md`.
2.  **Tests obligatoires** : Ne déclare jamais une tâche "terminée" sans avoir exécuté et passé les tests (`dart test` / `flutter test`).
3.  **Autonomie** : Prends seul les décisions techniques réversibles (note-les en 1 phrase dans `DECISIONS.md`). Demande mon autorisation **uniquement** pour : changer les règles, dépenser de l'argent, publier, ou faire une action irréversible.
4.  **Git** : Un commit par tâche terminée (avec tests verts), poussé sur `origin/master`. Pas de `push --force`, pas de `git clean`.
5.  **Économie** : Lectures ciblées (pas de listing récursif), une tâche à la fois. **Rapport de fin de lot : 15 lignes maximum.**
6.  **Blocage** : Si une tâche est bloquée (matériel manquant), consigne-le dans `ROADMAP.md` et passe à la suivante.

## Blocages environnement connus
- Android SDK `cmdline-tools` et Visual Studio (C++) absents → builds locaux APK/EXE impossibles.
- iOS/macOS → nécessite un Mac ou une CI macOS.
- Bluetooth LE / mDNS réels → nécessitent 2 appareils physiques.
- `flutter_blue_plus` est en `License.nonprofit` (à changer avant publication commerciale).
