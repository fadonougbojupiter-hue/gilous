# A À Z GILOUS — Cahier des charges (v1.4)

Document destiné à Google Antigravity. **Les règles de jeu de la section 2 sont figées** : aucune modification sans autorisation écrite du propriétaire. Les points marqués ⚠ sont listés en Annexe A et attendent son arbitrage ; en attendant, Antigravity applique les valeurs provisoires de l'Annexe A sans bloquer le développement.

## 0. Exigence majeure : développement autonome, efficace et économe en tokens

Le propriétaire dispose de peu de temps. Antigravity doit donc réaliser le maximum de travail entre deux vérifications et livrer une **véritable application fonctionnelle** (pas une maquette) sur Android, iOS, Windows, macOS et Web, avec les 3 modes multijoueurs. Cette exigence prime sur toute autre consigne de méthode. Détail des consignes : Annexe B.

| Exigence | Critère mesurable |
|---|---|
| Autonomie | Le travail enchaîne les tâches dans l'ordre de la feuille de route, sans attendre de validation. Interruption du propriétaire uniquement pour les cas de l'Annexe B, règle 9 |
| Travail par lots | Un lot = plusieurs tâches liées (une phase ou un groupe cohérent). Un compte rendu est produit à la fin de chaque lot, pas de chaque tâche |
| Économie de tokens | Réponses et rapports courts, pas de réflexion répétée, pas de recherche redondante, pas de confirmation superflue, relecture ciblée des fichiers |
| Fiabilité | Aucune fonctionnalité déclarée terminée sans test passé ; tests de non-régression à chaque lot |
| Continuité | `ROADMAP.md` tenu à jour ; toute nouvelle session le lit en premier et reprend exactement où la précédente s'est arrêtée, même si le quota est épuisé |
| Blocages | Une tâche bloquée est consignée dans `ROADMAP.md` ; Antigravity passe aux tâches réalisables |
| Protection | Git, commits fréquents, un tag par phase terminée |

## 1. Présentation du projet

| Élément | Décision |
|---|---|
| Produit | Jeu de lettres compétitif à 2 joueurs, en manches |
| Plateformes | Android, iOS, Windows, macOS, Web |
| Modes de connexion | Internet, Wi-Fi local (sans Internet), Bluetooth (sans Internet) |
| Modes sur un seul appareil | 2 joueurs sur le même appareil ; **contre le bot** (5 niveaux, sans Internet, voir section 8 bis) |
| Principe technique | Un moteur de jeu unique, indépendant de l'interface et du réseau, partagé par les 5 plateformes |
| Comptes | Aucun au MVP : pseudonyme seulement |
| Langue | Français uniquement (interface et dictionnaire) |
| Principe de conception | Simplicité : aucune fonctionnalité ni couche d'architecture qui ne sert pas directement le règlement ou la liste de la section 3 |

## 2. Règlement officiel (figé)

Avant la partie : choix des pseudonymes, du nombre de manches ⚠, du mode de connexion, puis tirage au sort du premier joueur.

**Constitution des 9 lettres communes**
- Le joueur qui annonce dit « consonne » ou « voyelle ». Son adversaire choisit une lettre de cette catégorie. Les rôles alternent à chaque lettre.
- Toutes les lettres A à Z sont autorisées. Voyelles : A, E, I, O, U, Y. Les autres lettres sont des consonnes.
- Les lettres peuvent se répéter.
- 20 secondes maximum par lettre ⚠.
- Lettre d'une mauvaise catégorie : pénalité de -3 points ⚠.

**Recherche du mot**
- 3 minutes. Les deux joueurs travaillent sur les mêmes 9 lettres, en même temps.
- Aucune longueur minimale.
- Le mot doit être français. Noms propres, prénoms et mots étrangers non reconnus en français sont interdits.
- Une lettre ne peut pas être utilisée plus de fois qu'elle n'apparaît dans les 9 lettres.
- Aucun mot valide : 0 point.

**Score**
- 1 point par lettre utilisée. Un mot de 9 lettres rapporte 18 points ⚠.
- Pénalité de mauvaise catégorie : -3 points.

**Égalité** : épreuve de départage. Un mot aux lettres mélangées est affiché, les deux joueurs ont 30 secondes, le premier qui le retrouve gagne. Si personne ne trouve, une procédure supplémentaire est nécessaire ⚠.

## 3. Fonctionnalités par priorité

### 3.1 Essentiel (sans cela, pas de jeu)
- Moteur de règles complet et testé (`gilous_engine`) ; toutes les valeurs de règles dans `rules_config.dart`.
- Dictionnaire hors ligne (`gilous_dict`) avec validation des mots.
- Partie complète à 2, de l'accueil au résultat final, y compris départage.
- Mode « 2 joueurs sur le même appareil » (outil de test et mode jouable). Le mot de chaque joueur reste masqué à l'autre : écran de passation de l'appareil avant et après la saisie.
- Mode Internet : serveur, salles, chronomètres de l'arbitre, reconnexion après coupure, sauvegarde de la partie en cours.
- Profil (pseudo, avatar parmi 12 icônes locales), écran de résultats, paramètres de base (sons, vibrations, thème).

### 3.2 Important (nécessaire pour la version livrable 1.0)
- Mode Wi-Fi local (hôte, QR code, mDNS, invité web via l'hôte).
- Mode Bluetooth LE selon la matrice de compatibilité (section 8).
- Historique local des parties, export et import JSON.
- **Meilleurs mots de fin de manche** : à la fin de chaque manche, l'application affiche les 5 meilleurs mots qu'on pouvait former avec les 9 lettres (voir sections 4, 5, 9 et A10).
- **Déplacement libre des lettres** : pendant la recherche du mot, les tuiles se déplacent par glisser-déposer (souris et écran tactile), sans toucher aux règles ni au chronomètre. Ce qui est envoyé à l'arbitre reste uniquement le mot soumis ; l'ordre des tuiles est un simple confort d'affichage, local à chaque joueur.
- **Mode contre le bot** : le joueur affronte un adversaire géré par l'application, sans Internet ni second appareil. Il choisit le niveau du bot parmi 5 (de débutant à expert). Mêmes règles, même moteur, même dictionnaire que les autres modes (voir section 8 bis et A11).
- Animations, sons, identité visuelle complète, interface responsive.
- Exécutables et versions déployables, README, documentation d'installation.

### 3.3 Évolutions futures (hors version 1.0, ne pas développer avant autorisation)
- Revanche en un clic.
- Statistiques (meilleur mot, série de victoires) et partage du résultat.
- Comptes optionnels.

## 4. Parcours utilisateur

1. Accueil : Créer une partie, Rejoindre, Contre le bot, Historique, Paramètres.
2. Création : pseudo, nombre de manches, mode (Internet, Wi-Fi, Bluetooth). Un code, un lien ou un QR code est affiché. Pour jouer contre le bot : pseudo, nombre de manches, niveau du bot (1 à 5), puis la partie démarre directement, sans salle d'attente.
3. Rejoindre : saisie du code, scan du QR code, ou choix dans la liste des appareils proches.
4. Salle d'attente : les deux pseudos sont visibles, puis le tirage au sort désigne le premier joueur.
5. Constitution : 9 étapes d'annonce puis de choix de lettre, avec chronomètre de 20 s.
6. Recherche : 3 minutes, saisie du mot avec les lettres tactiles, que le joueur peut aussi déplacer librement par glisser-déposer (voir section 5), validation.
7. Résultat de manche : mots, points, pénalités, score cumulé, puis les 5 meilleurs mots possibles avec leurs points. Puis manche suivante.
8. Départage si égalité, puis résultat final et retour à l'accueil (la revanche est une évolution future).

## 5. Écrans et interface

| Écran | Contenu essentiel |
|---|---|
| Accueil | Logo, 5 boutons (dont « Contre le bot »), état de la connexion |
| Profil | Pseudo, avatar (choix parmi 12 icônes locales) |
| Créer / Rejoindre | Mode, code, QR code, liste d'appareils proches |
| Configuration | Nombre de manches ; contre le bot : niveau du bot de 1 à 5, chaque niveau avec une courte description (par exemple « Débutant » à « Expert ») |
| Tirage au sort | Animation, annonce du premier joueur |
| Constitution | Grille de 9 cases, boutons Consonne / Voyelle, clavier A–Z, chronomètre 20 s |
| Recherche | 9 tuiles, zone du mot, bouton Valider, chronomètre 3:00, mot adverse masqué. **Glisser-déposer** : le joueur déplace les tuiles comme il veut, à la souris ou au doigt, pour réorganiser la rangée de tuiles, les placer dans la zone du mot dans l'ordre voulu, les réordonner dans la zone du mot ou les remettre dans la rangée. Le simple appui sur une tuile continue de l'ajouter au mot |
| Départage | Mot mélangé, saisie, chronomètre 30 s |
| Résultat de manche | Mots des joueurs, points, pénalités, score cumulé, **liste des 5 meilleurs mots possibles** (mot avec accents, points), mot de chaque joueur repéré dans la liste s'il en fait partie |
| Résultats | Détail par manche, vainqueur, retour à l'accueil |
| Historique | Liste des parties locales |
| Paramètres | Sons, vibrations, thème, à propos et licences |

**Identité visuelle (décision)** : fond indigo profond, tuiles de lettres crème avec valeur en petit, accent jaune citron, rouge pour les pénalités. Polices Poppins (titres) et Nunito (texte), embarquées dans l'application pour fonctionner hors ligne. Animations : retournement des tuiles, compte à rebours qui change de couleur sous 10 s. Sons courts : tuile, validation, pénalité, victoire. Mise en page responsive : téléphone en portrait, tablette, ordinateur et web en fenêtre centrée.

## 6. Architecture technique

**Paquets Dart (monorepo)**

| Paquet | Rôle |
|---|---|
| `gilous_engine` | Dart pur, sans interface ni réseau : états de la partie, règles, score, validation des lettres, départage. Testable seul |
| `gilous_dict` | Chargement et interrogation du dictionnaire, normalisation des mots, **recherche des meilleurs mots pour 9 lettres données** |
| `gilous_net` | Interface `GameTransport` et ses 3 implémentations : WebSocket, Wi-Fi local, Bluetooth LE |
| `gilous_server` | Serveur WebSocket en Dart pour le mode Internet, réutilise `gilous_engine` |
| `gilous_app` | Application Flutter, interface, sons, stockage local |

**Principes**
- Une seule source de vérité par partie, l'arbitre : le serveur en mode Internet, l'appareil hôte en Wi-Fi local et en Bluetooth. L'arbitre contrôle les chronomètres, valide les actions et envoie l'état complet à chaque étape.
- Les clients envoient des intentions (annoncer, choisir une lettre, soumettre un mot). L'arbitre répond par des événements numérotés. Un client qui se reconnecte reçoit un instantané complet.
- Le même protocole JSON est utilisé sur les 3 transports. Sur Bluetooth, les messages sont découpés en fragments.
- Toutes les valeurs de règles (durées, points, pénalités) sont dans un seul fichier `rules_config.dart`, jamais écrites en dur ailleurs.
- Pas de paquet, couche ou abstraction supplémentaire sans besoin démontré ; toute exception est notée dans `DECISIONS.md`. Le bot ne demande aucun nouveau paquet : sa logique de choix de mot vit dans `gilous_dict` (elle réutilise la recherche des meilleurs mots) et son pilotage de partie dans `gilous_app`.

## 7. Technologies retenues

| Besoin | Choix | Justification |
|---|---|---|
| Interface 5 plateformes | Flutter (dernière version stable) | Un seul code pour Android, iOS, Windows, macOS et Web ; les alternatives (React Native, Capacitor, Unity) gèrent mal le desktop ou le Bluetooth ou sont trop lourdes |
| Langage | Dart | Même langage côté application et côté serveur, donc le moteur est partagé |
| État | Riverpod | Simple, testable |
| Stockage local | drift (SQLite, fonctionne aussi sur le web) | Historique, profils, sauvegarde |
| Internet | web_socket_channel + serveur Dart (shelf) | Temps réel, léger |
| Wi-Fi local | dart:io (serveur WebSocket sur l'hôte) + découverte nsd (mDNS) + QR code | Aucune infrastructure |
| Bluetooth | BLE (GATT) avec flutter_blue_plus côté client et un plugin ou du code natif côté hôte | Seul Bluetooth disponible sur iOS pour cet usage |
| Tests | flutter_test, integration_test, glados ou équivalent pour tests aléatoires | Voir section 12 |
| Suivi et sauvegarde | Git | Voir Annexe B, règle 8 |

## 8. Architecture multijoueur

**A. Internet**
- Salle privée créée sur le serveur, code de 6 caractères (alphabet sans O/0/I/1) et lien `https://<domaine>/join/<CODE>` ouvrant l'application ou la version web.
- Connexion wss://. Battement de cœur toutes les 5 s.
- Coupure : l'arbitre garde la place pendant 60 s ⚠ ; les chronomètres continuent. À la reconnexion, instantané complet.
- Salles en mémoire, supprimées après 10 minutes d'inactivité.

**B. Wi-Fi local**
- L'hôte lance un serveur WebSocket local et affiche un QR code (adresse + port + code). Le second appareil scanne, saisit l'adresse ou détecte l'hôte par mDNS.
- iOS : permission « réseau local » et service Bonjour à déclarer. Windows : autorisation du pare-feu à la première utilisation.
- Web : une page web HTTPS ne peut pas se connecter à un serveur local non chiffré. Contournement à valider : l'hôte sert aussi la version web en HTTP sur le réseau local, ce qui permet à un invité de jouer depuis un simple navigateur. Un navigateur ne peut pas être hôte.

**C. Bluetooth**
- Bluetooth Low Energy : l'hôte annonce un service GATT personnalisé, le second appareil se connecte. Messages fragmentés selon la taille de paquet négociée.
- Android 12 et plus : permissions de scan, de connexion et de publicité. iOS : description d'usage Bluetooth.

**Matrice de compatibilité (à confirmer par prototype en phase 0)**

| Plateforme | Internet | Wi-Fi hôte | Wi-Fi invité | Bluetooth hôte | Bluetooth invité |
|---|---|---|---|---|---|
| Android | Oui | Oui | Oui | Oui | Oui |
| iOS | Oui | Oui | Oui | Oui | Oui |
| macOS | Oui | Oui | Oui | Oui (natif) | Oui |
| Windows | Oui | Oui | Oui | À valider (code natif à écrire) | Oui |
| Web | Oui | Non | Oui (voir B) | Non | Chrome et Edge seulement, pas Safari ni iOS |

Le Bluetooth ne sera pas annoncé comme universel. Une combinaison non prise en charge affiche un message clair et propose le Wi-Fi local ou Internet.

## 8 bis. Mode contre le bot (hors réseau)

**Principe.** La partie se joue sur un seul appareil. L'arbitre est le moteur local (comme pour le mode « 2 joueurs sur le même appareil ») et le bot occupe la place du second joueur. Il n'utilise ni serveur, ni Wi-Fi, ni Bluetooth.

**Équité (aucune triche).**
- Le bot ne connaît que ce qu'un joueur humain voit : les lettres déjà tirées et les catégories annoncées.
- Il calcule son mot au début de la recherche, à partir des 9 lettres seulement, et ne lit jamais le mot du joueur. Son mot n'est révélé qu'à la fin de la manche, comme celui d'un humain.
- Il respecte toutes les règles de la section 2 : mot du dictionnaire, lettres du tirage, une seule soumission définitive (A7).

**Constitution des lettres.**
- Quand le bot annonce : il choisit « voyelle » ou « consonne » pour viser 3 à 4 voyelles sur les 9 lettres.
- Quand le bot choisit : il tire une lettre de la catégorie annoncée, pondérée par la fréquence des lettres en français. Il répond après un délai de 1 à 6 secondes, jamais au-delà des 20 secondes.
- Les niveaux bas peuvent se tromper de catégorie, avec la pénalité habituelle (A2) : voir le tableau.

**Recherche du mot.** À partir de la liste des mots valides pour les 9 lettres (la même que celle des « 5 meilleurs mots »), le bot choisit un mot selon son niveau :

| Niveau | Nom | Longueur du mot visé | Moment de la soumission | Erreur de catégorie |
|---|---|---|---|---|
| 1 | Débutant | 3 à 4 lettres | entre 2:00 et 2:45 | 15 % |
| 2 | Facile | 4 à 5 lettres | entre 1:50 et 2:30 | 8 % |
| 3 | Moyen | 5 à 6 lettres | entre 1:30 et 2:15 | 3 % |
| 4 | Fort | 7 à 8 lettres | entre 1:00 et 1:45 | 0 % |
| 5 | Expert | le meilleur mot possible (longueur maximale) | entre 0:40 et 1:20 | 0 % |

Si aucun mot de la longueur visée n'existe, le bot prend le mot valide le plus proche en dessous. Les valeurs de ce tableau sont provisoires (A11).

**Fin de manche.** Si le joueur valide son mot avant le moment prévu pour le bot, le bot valide aussitôt, avec le mot qu'il avait déjà choisi : le joueur n'attend pas.

**Départage.** Le bot cherche le mot mélangé avec un délai et une probabilité de succès croissants avec le niveau (provisoire, A11).

**Affichage.** Le bot s'appelle « Bot (niveau N) » et a une icône dédiée. L'historique indique « contre le bot, niveau N ».

**Contraintes.** Calcul du mot en moins de 300 ms (hors thread d'interface si nécessaire). Comportement reproductible à partir d'une graine aléatoire, pour les tests.

## 9. Gestion du dictionnaire

Source : Wiktionnaire français, via un export structuré (extraction wiktextract ou dump officiel de Wikimedia).

**Pipeline de génération (script reproductible `tools/build_dict`)**
1. Ne garder que les entrées de langue français : noms communs, verbes, adjectifs, adverbes, prépositions, etc., y compris les formes fléchies (pluriels, féminins, conjugaisons).
2. Exclure : noms propres, prénoms, abréviations, sigles, symboles, locutions avec espace, tiret ou apostrophe, sections d'autres langues.
3. Normaliser : majuscules, accents retirés (é devient E, ç devient C), ligatures œ → OE et æ → AE.
4. Ne garder que les mots de 1 à 9 lettres, ce qui réduit fortement la taille (les joueurs n'ont que 9 lettres).
5. Appliquer `exclusions.txt` (mots à retirer) et `inclusions.txt` (mots à ajouter), fichiers modifiables à la main.
6. Produire un fichier compressé (gzip) chargé une fois en mémoire sous forme d'ensemble de mots. La taille sera mesurée et rapportée ; objectif inférieur à 3 Mo.

**Meilleurs mots d'une manche** : à la fin de la manche, l'arbitre appelle `gilous_dict` avec les 9 lettres. La fonction parcourt le dictionnaire, garde les mots dont les lettres respectent le multiensemble des 9 lettres, calcule leurs points avec les mêmes règles que le score (mot de 9 lettres = 18, voir A1), les trie par points décroissants puis selon le critère de A10, et renvoie les 5 premiers. S'il y en a moins de 5, elle renvoie ceux qui existent. Le résultat est inclus dans l'événement de fin de manche et n'est jamais envoyé avant (aucune aide pendant la recherche). L'affichage utilise la forme avec accents (A8), ce qui impose de conserver cette forme dans le dictionnaire généré, à côté de la forme normalisée.

**Validation d'un mot** : (1) le mot normalisé existe dans le dictionnaire, (2) ses lettres respectent le multiensemble des 9 lettres. Un mot affiché garde ses accents d'origine pour l'affichage (voir A8).

**Départage** : liste d'au moins 500 mots courants de 6 à 9 lettres, sans ambiguïté d'anagramme, constituée à partir d'une liste de fréquence dont la licence doit être vérifiée.

**Licence** : le contenu du Wiktionnaire est publié sous licence Creative Commons avec partage à l'identique. Obligations à respecter : mention de la source dans les paramètres de l'application, et publication du fichier de mots dérivé sous la même licence. À faire confirmer avant publication.

## 10. Modèle de données

| Entité | Champs principaux |
|---|---|
| Player | id, pseudo, avatar |
| Match | id, mode, nombre de manches, statut, graine aléatoire, date, version des règles |
| Round | id, numéro, premier joueur, 9 lettres, phase, début de phase (horloge arbitre) |
| LetterPick | round, ordre (1 à 9), annonceur, catégorie, choisisseur, lettre, source (manuel ou délai), pénalité |
| Submission | round, joueur, mot, valide, points, instant de soumission |
| Tiebreak | match, mot mélangé, réponse, gagnant, instant de réponse |
| Settings | sons, vibrations, thème |

Messages du protocole : join, ready, announce, pick, submit, snapshot, event, ping, error. Chaque événement porte un numéro de séquence et l'identifiant de la partie.

## 11. Sécurité et fiabilité

| Risque | Mesure |
|---|---|
| Triche sur les chronomètres | Seule l'horloge de l'arbitre compte ; les clients n'affichent qu'une estimation |
| Actions invalides ou hors tour | Validation systématique par l'arbitre, rejet avec message d'erreur |
| Mot adverse visible | Le mot d'un joueur n'est envoyé à l'autre qu'à la fin de la manche |
| Client modifié (mode Internet) | Le serveur revalide le mot avec son propre dictionnaire |
| Hôte modifié (modes locaux) | Risque accepté, parties entre joueurs qui se connaissent |
| Devinette de codes de salle | Code à 6 caractères, durée de vie limitée, limitation de tentatives |
| Transport | wss:// uniquement en Internet |
| Données personnelles | Aucune collecte au MVP, pseudo stocké localement |
| Perte de données | Sauvegarde de la partie à chaque changement de phase, export et import JSON de l'historique |
| Erreurs | Journalisation locale, messages clairs pour l'utilisateur |
| Secrets et clés | Jamais dans Git (`.gitignore`, variables d'environnement) |

## 12. Tests et critères de validation

| Niveau | Contenu |
|---|---|
| Unitaires | Règles, score (dont mot de 9 lettres), pénalités, multiensemble de lettres, alternance, tirage, départage, fin de partie |
| Dictionnaire | Listes de référence de mots acceptés et refusés, accents, pluriels, conjugaisons, exclusions |
| Aléatoires | Générer des milliers de parties simulées sans état incohérent |
| Glisser-déposer | Tests de widget : déplacer une tuile dans la rangée, de la rangée vers la zone du mot, réordonner dans la zone du mot, remettre une tuile dans la rangée ; chaque tuile n'est utilisée qu'une fois ; l'appui simple fonctionne toujours ; le mot soumis correspond à l'ordre affiché ; aucune tuile perdue ni dupliquée ; fonctionnement à la souris et au toucher |
| Bot | Pour chaque niveau : le mot choisi est valide et respecte le multiensemble des 9 lettres ; sur des centaines de tirages à graine fixe, le score moyen augmente avec le niveau ; le niveau 5 trouve la longueur maximale ; le bot ne lit jamais le mot du joueur ; il soumet avant 3:00 et valide aussitôt si le joueur valide avant lui ; ses lettres respectent la catégorie, sauf les erreurs prévues au tableau ; des milliers de parties joueur simulé contre bot sans état incohérent ; le mode fonctionne sans réseau |
| Meilleurs mots | Pour des tirages de référence : les 5 mots renvoyés sont valides, respectent le multiensemble, sont triés par points ; le meilleur mot est au moins égal au mot valide de chaque joueur ; mot de 9 lettres bien détecté ; moins de 5 résultats gérés ; rien envoyé avant la fin de manche |
| Intégration | Deux clients simulés contre l'arbitre : partie complète, coupure, reconnexion, latence élevée |
| Plateformes | Chaque combinaison de la matrice du paragraphe 8 testée et notée ; test Bluetooth sur appareils réels |
| Interface | Tests de parcours (integration_test) sur Android, Windows, Web, mobile et grand écran |
| Performance | Démarrage inférieur à 3 s, chargement du dictionnaire inférieur à 2 s, validation d'un mot inférieure à 50 ms, recherche des 5 meilleurs mots inférieure à 300 ms |
| Non-régression | Suite complète exécutée à la fin de chaque lot et avant chaque tag de phase ; pendant un lot, seuls les tests des paquets touchés |

**Critères d'acceptation** : une partie complète de bout en bout dans chaque mode annoncé ; reconnexion réussie après coupure de 30 s ; tous les tests automatiques verts ; aucun écart avec le règlement de la section 2 ; une fonctionnalité n'est « terminée » que si un test la couvre. Une vérification impossible sans matériel (Bluetooth réel, iOS) est notée « non vérifiée » avec les étapes à faire par le propriétaire, jamais « terminée ».

## 13. Feuille de route et lots

| Phase | Contenu | Sortie | Priorité |
|---|---|---|---|
| 0 | Prototypes de risque : Bluetooth LE entre 2 appareils, serveur Wi-Fi local, mDNS, hôte web | Matrice de compatibilité confirmée (ou marquée « à vérifier par le propriétaire ») | Important |
| 1 | `gilous_engine`, `rules_config.dart` et tests unitaires | Moteur complet et testé | Essentiel |
| 2 | `gilous_dict` et script de génération | Dictionnaire livré, taille mesurée | Essentiel |
| 3 | Interface Flutter, mode « 2 joueurs sur un appareil » | Partie jouable localement | Essentiel |
| 4 | Mode Internet : serveur, salles, reconnexion | Partie en ligne | Essentiel |
| 5 | Mode Wi-Fi local | Partie sans Internet | Important |
| 6 | Mode Bluetooth | Partie en Bluetooth selon la matrice | Important |
| 7 | Sons, animations, historique, sauvegarde, export JSON | Produit poli | Important |
| 8 | Tests multiplateformes, correctifs, exécutables, documentation | Version livrable 1.0 | Important |

**Lots et points de contrôle**

| Lot | Phases | Version à tester par le propriétaire |
|---|---|---|
| A | 0, 1, 2 | Moteur et dictionnaire testés (rapport de tests) |
| B | 3, 4 | Partie jouable sur un appareil et en ligne |
| C | 5, 6 | Parties en Wi-Fi local et en Bluetooth |
| D | 7, 8 | Version 1.0 complète |

Un point de contrôle n'est **pas** un arrêt : à la fin d'un lot, Antigravity écrit un court rapport, prépare la version testable et **enchaîne sur le lot suivant** sans attendre, sauf blocage ou décision réservée au propriétaire. Chaque phase se termine par ses tests verts, un commit, un tag Git `phase-N` et une mise à jour de `ROADMAP.md`.

## 14. Déploiement et publication

| Cible | Livrable | Remarque |
|---|---|---|
| Android | Fichier AAB (Play Store) et APK de test | Compte développeur Google nécessaire pour publier |
| iOS | IPA | Compilation uniquement sur macOS : utiliser un service de CI macOS (GitHub Actions ou Codemagic, minutes gratuites limitées) |
| macOS | Application signée et notarisée | Nécessite le programme développeur Apple |
| Windows | Installateur MSIX ou EXE | Sans signature de code, Windows affiche un avertissement |
| Web | Build Flutter web | Hébergement statique gratuit avec HTTPS |
| Serveur | Conteneur du serveur Dart | Hébergeur à offre gratuite ou petit serveur |

Limites de l'autonomie d'Antigravity : il ne peut pas tester le Bluetooth sans deux appareils physiques ni compiler iOS et macOS sans machine macOS. Ces vérifications nécessiteront le propriétaire. Toute publication (stores, hébergement payant) exige son autorisation préalable.

## 15. Coûts éventuels (ordres de grandeur, à vérifier)

| Poste | Estimation | Obligatoire ? |
|---|---|---|
| Compte Google Play | environ 25 $ une fois | Pour publier sur Android |
| Programme développeur Apple | environ 99 $ par an | Pour iOS et macOS |
| Nom de domaine | 10 à 15 $ par an | Pour les liens d'invitation |
| Serveur Internet | 0 à 7 $ par mois | Offre gratuite possible, avec réveil lent |
| Signature Windows | de 0 à plusieurs centaines de $ par an | Non, mais recommandé |
| Antigravity | Gratuit avec quotas variables | Non |

Le développement sur Android, Windows et Web peut commencer à coût zéro. Les dépenses concernent surtout la publication. Quand le quota d'Antigravity est épuisé, le travail reprend à la prochaine session grâce à `ROADMAP.md` ; aucune dépense n'est engagée pour contourner un quota sans autorisation.

---

## Annexe A — Règles nécessitant l'arbitrage du propriétaire

Tant que ces points ne sont pas validés, les valeurs sont provisoires et regroupées dans `rules_config.dart`. Antigravity les applique, les signale dans `ROADMAP.md` et **ne s'arrête pas** pour les attendre.

| N° | Point | Proposition provisoire |
|---|---|---|
| A1 | « 1 point par lettre » mais « 9 lettres = 18 points » : le calcul simple donnerait 9 | Bonus : un mot de 9 lettres vaut le double (18). Aucun autre bonus |
| A2 | Mauvaise catégorie : que devient la lettre ? | La lettre est refusée, -3 points, le joueur rechoisit dans le temps restant. L'interface laisse les 26 lettres cliquables |
| A3 | Délai de 20 s dépassé | Lettre tirée au hasard dans la catégorie annoncée, sans pénalité |
| A4 | Nombre de manches proposé | 1, 3, 5 ou 7. Le vainqueur est celui qui a le plus de points au total |
| A5 | Quand le départage s'applique-t-il ? | Uniquement si les totaux sont égaux à la fin du match |
| A6 | Départage sans gagnant après 30 s | Nouveau mot (30 s) jusqu'à 3 mots, puis mort subite : plus long mot valide trouvé en 60 s, sinon match nul |
| A7 | Soumission du mot | Un seul mot par manche, soumission unique et définitive, validité révélée en fin de manche. Fin de manche quand les deux ont validé ou à 3:00 |
| A8 | Accents, tirets, apostrophes, mots d'une lettre | Accents acceptés (comparaison sans accent), tirets et apostrophes exclus, mots d'une lettre acceptés s'ils sont au dictionnaire |
| A9 | Déconnexion définitive d'un joueur | Après 60 s hors ligne, la manche est perdue pour lui, puis le match est perdu après 2 manches manquées |
| A10 | Meilleurs mots de fin de manche : critère de tri à égalité de points, et mots rares | Tri par points décroissants, puis ordre alphabétique. Aucune liste de fréquence au départ : des formes rares du Wiktionnaire peuvent apparaître. Si c'est gênant, `exclusions.txt` permet de les retirer. Aucun effet sur le score ni sur la validité des mots des joueurs |
| A11 | Mode contre le bot : valeurs des 5 niveaux (longueur visée, délai, erreurs de catégorie, départage) | Valeurs du tableau de la section 8 bis, provisoires. Elles ne modifient aucune règle de la section 2 |

## Annexe B — Instruction de développement autonome (à donner à Antigravity)

Tu développes le projet A À Z GILOUS à partir de `CAHIER_DES_CHARGES.md`. Lis-le en entier une fois, puis travaille par lots (section 13). Au début de chaque session : lis `ROADMAP.md` et reprends là où tu t'étais arrêté. Si `ROADMAP.md` n'existe pas, crée-le avec la feuille de route des phases 0 à 8.

**Consignes de travail**
1. **Autonomie maximale** : analyse le projet, établis une feuille de route et exécute les tâches dans l'ordre, sans attendre ma validation à chaque étape.
2. **Travail par lots** : regroupe les tâches liées et réalise plusieurs fonctionnalités avant de me demander de vérifier.
3. **Économie de tokens** : pas de longues réflexions répétitives, d'explications inutiles, de recherches redondantes ni de confirmations superflues. Actions concrètes, réponses courtes. Ne relis pas un fichier entier si une recherche ciblée suffit. Rapport de fin de lot : 15 lignes maximum.
4. **Anticipation** : identifie les problèmes techniques, les dépendances et les tâches suivantes avant qu'ils ne bloquent le projet (par exemple, permissions iOS et Android, pare-feu Windows, limites du Bluetooth).
5. **Tests automatiques** : teste chaque fonctionnalité, corrige les erreurs détectées et vérifie que les anciennes fonctionnalités continuent de fonctionner (non-régression, section 12).
6. **Continuité** : tiens `ROADMAP.md` à jour (fait, en cours, prochaines étapes, tests en échec, blocages, actions à faire par moi). Il remplace tout autre fichier de suivi.
7. **Vérification espacée** : ne m'interromps pas pour des décisions techniques ordinaires. Prends seul les décisions réversibles et note-les en une phrase dans `DECISIONS.md`. Prépare des versions fonctionnelles et cohérentes avant de demander mon avis.
8. **Protection du projet** : initialise Git dès le début, fais un commit par tâche terminée (tests verts), un tag par phase, tiens un `.gitignore` correct, n'écris jamais de secret dans le dépôt. Si je fournis un dépôt distant privé, pousse-y régulièrement.
9. **Limites** : demande mon autorisation **uniquement** pour (a) toute décision qui change les règles du jeu, (b) les dépenses, (c) les abonnements, (d) la publication payante, (e) les actions irréversibles (suppression de données, push forcé, etc.). Tout le reste : décide et continue.

**Règles complémentaires**
- Ne modifie jamais le règlement (section 2). Utilise les valeurs provisoires de l'Annexe A et signale-les dans `ROADMAP.md`.
- Ne déclare jamais une fonctionnalité terminée sans l'avoir testée. Si une tâche est bloquée, consigne le blocage dans `ROADMAP.md` et passe aux tâches réalisables.
- Si une ambiguïté du cahier des charges n'est pas couverte, choisis l'option la plus simple et la plus proche du règlement, note-la dans `DECISIONS.md`, et continue.
- Si une vérification exige du matériel que tu n'as pas (deux téléphones pour le Bluetooth, un Mac pour iOS), écris précisément dans `ROADMAP.md` ce que je dois faire pour la réaliser, puis passe à la suite.
- Livre une application réelle et fonctionnelle, pas une maquette : chaque écran doit être relié au moteur et, selon la phase, au réseau.
- Au plus tard à la fin de la phase 8 : exécutables, `README.md` (installation et utilisation) et liste des vérifications restant à ma charge.
