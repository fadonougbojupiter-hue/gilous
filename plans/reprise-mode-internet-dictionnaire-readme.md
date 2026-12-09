# Plan de reprise — A À Z GILOUS

## Décision actée

- Mode bot : option (c). Le code bot reste en l'état, WIP et hors périmètre, sans revert ni développement.
- Fichiers bot à ne pas modifier : [`bot_controller.dart`](apps/gilous_app/lib/src/state/bot_controller.dart:12), ses tests, et les branches bot dans l'état applicatif et les écrans.
- Vigilance : le fichier [`CAHIER_DES_CHARGES.md`](CAHIER_DES_CHARGES.md:1) présent sur disque est déjà en version 1.4 et contient la section bot, alors que [`ROADMAP.md`](ROADMAP.md:102) parle encore d'un cahier 1.2 fourni. Sous l'option (c), cette section bot est ignorée. Le règlement de la section 2 reste figé et inchangé.

## Vérifications préalables en mode Code

1. État Git : journal récent, branche, fichiers modifiés. Confirmer le HEAD attendu et ne pas écraser de travail bot non commité.
2. Référence tests : lancer les tests des quatre paquets Dart et les tests Flutter de l'application. Noter le nombre de tests verts avant modification.
3. Vérifier l'environnement Flutter sans rien installer.

## Tâche a — Mode Internet bout en bout

### Constat

- Un test existant couvre déjà une coupure immédiate avec reconnexion pendant la constitution des lettres dans [`gilous_server_test.dart`](packages/gilous_server/test/gilous_server_test.dart:107).
- Manque le scénario demandé : coupure de 30 secondes, reconnexion, instantané complet.
- Le serveur accepte une horloge injectable dans [`gilous_server_app.dart`](packages/gilous_server/lib/src/gilous_server_app.dart:24) et la salle transmet cette horloge au moteur dans [`match_room.dart`](packages/gilous_server/lib/src/match_room.dart:28).
- La grâce de reconnexion vaut 60 secondes dans [`rules_config.dart`](packages/gilous_engine/lib/src/rules_config.dart:38). Le moteur sanctionne seulement au-delà dans [`game_engine.dart`](packages/gilous_engine/lib/src/game_engine.dart:642).
- La reconnexion par jeton renvoie un instantané dans [`match_room.dart`](packages/gilous_server/lib/src/match_room.dart:90) et dans [`gilous_server_app.dart`](packages/gilous_server/lib/src/gilous_server_app.dart:243).

### Choix recommandé pour les 30 secondes

- Utiliser une horloge contrôlable dédiée à ce test, avancée de 30 secondes pendant la coupure, plutôt qu'une attente réelle de 30 secondes.
- Avantages : test rapide, déterministe, aucune attente réelle, preuve directe que 30 secondes restent sous la grâce de 60 secondes.
- La coupure doit se faire pendant la phase de recherche, dont la durée est de 3 minutes, pour éviter qu'un saut de 30 secondes ne déclenche les délais de 20 secondes de la constitution.
- Alternative littérale possible : attente réelle de 30 secondes avec délai maximal de test relevé. Plus lente et plus fragile. À ne retenir que si le propriétaire exige le temps réel.

### Scénario à implémenter

1. Démarrer un serveur dédié au test avec horloge contrôlable et intervalle de tick court, sur le modèle du serveur local déjà créé dans [`gilous_server_test.dart`](packages/gilous_server/test/gilous_server_test.dart:296).
2. Connecter deux clients simulés. Le premier crée une salle en 1 manche. Le second rejoint. Vérifier le passage en partie en cours.
3. Constituer les 9 lettres avec les rôles annonceur et choisisseur lus dans l'instantané, comme dans le test existant.
4. Pendant la recherche, le premier client soumet un mot valide formable avec les lettres choisies.
5. Déconnecter le second client. Vérifier que le premier reçoit l'événement de déconnexion prévu dans [`match_room.dart`](packages/gilous_server/lib/src/match_room.dart:129).
6. Avancer l'horloge contrôlable de 30 secondes. Laisser passer quelques ticks réels. Vérifier que la partie est toujours en cours et non forfaitée.
7. Reconnecter le second client avec son identifiant et son jeton de session.
8. Vérifier l'instantané complet reçu après reconnexion :
   - identifiant de partie et statut en cours ;
   - deux joueurs présents ;
   - manche courante avec 9 lettres choisies ;
   - phase de recherche ;
   - scores totaux présents ;
   - soumission du premier client présente mais masquée pour le second ;
   - aucune manche manquée comptabilisée.
9. Le client reconnecté soumet un mot valide formable. Point d'attention : avec les lettres du test existant, le mot de démonstration doit être formable. Ne pas réutiliser un mot exigeant des lettres absentes.
10. Vérifier le passage en résumé de manche. C'est seulement à la finalisation que les meilleurs mots sont calculés dans [`game_engine.dart`](packages/gilous_engine/lib/src/game_engine.dart:422). Vérifier alors au plus 5 meilleurs mots, triés par points décroissants.
11. Envoyer les deux confirmations de fin de manche. Vérifier le statut terminé, le gagnant et les scores attendus.
12. Vérifier aussi que le premier client reçoit l'événement de reconnexion prévu dans [`match_room.dart`](packages/gilous_server/lib/src/match_room.dart:85).

### Fichiers touchés

- [`gilous_server_test.dart`](packages/gilous_server/test/gilous_server_test.dart:80) : ajout d'un test. Réutiliser le client de test existant sans le dupliquer. Extraire au besoin un petit helper local pour la constitution des lettres, sans modifier le test existant.
- Aucun code de production modifié si le test passe tel quel.
- Si un défaut est révélé, corriger au plus près dans la salle ou le moteur, puis consigner la décision en une phrase dans [`DECISIONS.md`](DECISIONS.md:1).
- Mettre à jour [`ROADMAP.md`](ROADMAP.md:66) dans la section du mode Internet.

### Validation

- Lancer les tests du paquet serveur.
- Lancer ensuite la suite complète des paquets Dart et de l'application.
- Commit unique pour la tâche a après tests verts, puis push sur la branche principale. Aucun push forcé.

```mermaid
flowchart TD
  A[Client 2 se deconnecte] --> B[Serveur marque la deconnexion]
  B --> C[Avancee horloge 30 s]
  C --> D[Coupure sous la grace de 60 s]
  D --> E[Reconnexion avec jeton]
  E --> F[Instantane complet envoye]
  F --> G[Partie terminee et scores verifies]
```

## Tâche b — Dictionnaire : liste de contrôle

### Constat

- Des tests couvrent déjà une partie de la liste dans [`gilous_dict_test.dart`](packages/gilous_dict/test/gilous_dict_test.dart:55) : pluriels, conjugaisons courantes, accents, ligatures, refus des noms propres évidents et des mots de plus de 9 lettres.
- Manque une liste de contrôle explicite et complète, en particulier pour les mots anglais refusés.
- Le fichier [`exclusions.txt`](tools/build_dict/exclusions.txt:1) ne contient que des commentaires. Le fichier [`inclusions.txt`](tools/build_dict/inclusions.txt:3) ne contient que deux entrées.
- Les deux listes sont chargées et appliquées dans [`build_dict.py`](tools/build_dict/build_dict.py:199).
- La régénération complète exige le fichier source volumineux décrit dans [`README.md`](tools/build_dict/README.md:14). C'est un gros téléchargement : prévenir et demander avant de le lancer. Vérifier d'abord si le fichier source est déjà présent localement.

### Étapes

1. Sonder le dictionnaire actuel avant d'écrire les assertions, avec des candidats par catégorie :
   - pluriels réguliers et irréguliers ;
   - conjugaisons fréquentes de verbes usuels ;
   - mots accentués acceptés avec accent, et refus ou acceptation équivalente sans accent selon la normalisation ;
   - prénoms sans homographe nom commun ;
   - mots anglais sans usage français établi.
2. Pièges à traiter explicitement :
   - un prénom homographe d'un nom commun peut rester accepté légitimement ;
   - un anglicisme entré dans l'usage français peut être présent dans la source et ne doit pas être affirmé refusé sans preuve ;
   - ne figer une assertion de refus que pour un mot réellement absent après sondage.
3. Pour chaque mot indésirable présent, ajouter sa forme normalisée dans [`exclusions.txt`](tools/build_dict/exclusions.txt:1).
4. Pour chaque mot souhaité absent, ajouter sa forme dans [`inclusions.txt`](tools/build_dict/inclusions.txt:1).
5. Si le fichier source est absent et que la régénération exige un téléchargement, s'arrêter et demander l'autorisation avant tout téléchargement. Si accord, régénérer avec le script, puis vérifier taille du dictionnaire, nombre de mots et absence de régression.
6. Ajouter ou étendre les tests de contrôle dans [`gilous_dict_test.dart`](packages/gilous_dict/test/gilous_dict_test.dart:55), par catégorie lisible : pluriels, conjugaisons, accents, prénoms refusés, anglais refusés.
7. Lancer les tests du dictionnaire, puis la suite complète.
8. Mettre à jour [`ROADMAP.md`](ROADMAP.md:51) et commiter séparément après tests verts.

## Tâche d — README final

### Constat

- Le fichier [`README.md`](README.md:1) existe déjà et couvre architecture, prérequis, tests, serveur et modes de jeu.
- Il est daté sur trois points : il ne mentionne pas les meilleurs mots de fin de manche, il cite encore les seuls points provisoires A1 à A9 dans [`README.md`](README.md:70), et il ne signale pas le statut WIP du bot.

### Étapes

1. Ajouter les meilleurs mots de fin de manche dans la description du jeu et des modes.
2. Mettre à jour la liste des points provisoires pour inclure le point A10 déjà appliqué, sans présenter le bot comme une fonctionnalité livrée.
3. Ajouter une mention explicite : mode bot présent dans le code mais WIP, non vérifié et hors périmètre, en attente d'arbitrage. Ne pas le lister comme mode livré.
4. Documenter le test de reconnexion après coupure de 30 secondes ajouté en tâche a.
5. Documenter la régénération du dictionnaire en renvoyant vers [`README.md`](tools/build_dict/README.md:11), avec l'avertissement sur le téléchargement source.
6. Vérifier que chaque commande documentée a réellement été exécutée pendant les tâches a et b.
7. Commit séparé après vérification.

## Tâche c — Android et Windows

- État connu : Android SDK incomplet et Visual Studio C++ manquant, consignés dans [`ROADMAP.md`](ROADMAP.md:17).
- Ne rien installer sans demande préalable au propriétaire. Aucun téléchargement de SDK en autonomie.
- Si accord explicite : vérifier l'environnement, installer uniquement les composants manquants, accepter les licences gratuites requises, puis tenter les builds Android et Windows et corriger les erreurs de configuration du projet.
- Si refus ou absence de réponse : consigner précisément dans [`ROADMAP.md`](ROADMAP.md:115) ce que le propriétaire doit installer, puis continuer sans bloquer les autres tâches.

## Règles de livraison par tâche

- Un commit par tâche terminée, tests verts obligatoires avant le commit.
- Push sur la branche principale après chaque tâche. Aucun push forcé, aucun nettoyage destructif.
- Mise à jour de [`ROADMAP.md`](ROADMAP.md:1) à chaque lot. Décisions réversibles consignées en une phrase dans [`DECISIONS.md`](DECISIONS.md:1).
- Rapport de fin de lot de 15 lignes maximum.
- Le périmètre bot reste intouché pendant toutes les tâches.
