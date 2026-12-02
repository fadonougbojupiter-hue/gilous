# Décisions techniques — A À Z GILOUS

Ce fichier consigne les décisions techniques réversibles et clarifications mineures prises en autonomie (section 6 & Annexe B, règle 7).

1. **Structure monorepo Dart/Flutter** : organisation sous `packages/` (`gilous_engine`, `gilous_dict`, `gilous_net`, `gilous_server`) et `apps/gilous_app` avec résolution par dépendances path locales (`pubspec.yaml` + workspace Dart si supporté par le SDK installé, sinon dépendances `path:`).
2. **Valeurs provisoires de l'Annexe A** : toutes centralisées dans `packages/gilous_engine/lib/src/rules_config.dart` sous forme de constantes configurables (`RulesConfig`), sans aucune valeur écrite en dur dans la logique ou l'UI.
3. **Gestion du départage multi-manches et cas limites** : conformément à A5/A6, le départage s'applique uniquement en cas d'égalité de score total en fin de match ; jusqu'à 3 mots mélangés de 30 s, puis mort subite (plus long mot valide en 60 s), sinon match nul.
4. **Détection d'ambiguïté d'anagramme pour le départage** : un mot de départage est sélectionné parmi les mots de 6 à 9 lettres n'ayant qu'une seule correspondance (signature alphabétique unique) dans le dictionnaire normalisé du jeu.
