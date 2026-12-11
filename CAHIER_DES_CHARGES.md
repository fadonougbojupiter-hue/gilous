# A à Z Gilous — Cahier des charges (v2.0)

Document destiné à Google Antigravity. **Version 2.0** : elle remplace la v1.4 et la prolonge sans repartir de zéro (liste des changements : `CHANGELOG.md`). **Les règles de jeu de la section 2 sont figées** : aucune modification sans autorisation écrite du propriétaire, à l'exception du départage, que le propriétaire a explicitement modifié pour cette version. Les points marqués ⚠ sont listés en Annexe A et attendent son arbitrage ; en attendant, Antigravity applique les valeurs provisoires de l'Annexe A sans bloquer le développement.

**Nom officiel affiché partout : « A à Z Gilous ».** Les identifiants techniques (`gilous_*`, identifiant d'application Android, identifiant de bundle iOS et macOS) ne changent pas : les modifier casserait les mises à jour des installations existantes.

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
| Projet existant | Le code de la v1.4 existe déjà. Son état exact est inconnu de ce document : Antigravity l'audite avant toute modification (Annexe B, règle 10). Modifier, ne pas réécrire ; aucune réécriture d'un module sans justification dans `DECISIONS.md` |
| Hors ligne | Aucune fonctionnalité de jeu ne dépend d'Internet (section 1 bis) |
| Non-régression | Les parties locales, le Wi-Fi, le Bluetooth et le bot fonctionnent toujours après chaque lot |

## 1. Présentation du projet

| Élément | Décision |
|---|---|
| Produit | **A à Z Gilous** : jeu de lettres compétitif à 2 joueurs, en manches |
| Plateformes | Android, iOS, Windows, macOS, Web |
| Modes de connexion | Wi-Fi local (sans Internet), Bluetooth (sans Internet), Internet (facultatif, pour jouer à distance) |
| Modes sur un seul appareil | 2 joueurs sur le même appareil ; **contre le bot** (5 niveaux, voir section 8 bis) ; **Gilous Arena** hors ligne contre des bots (section 8 ter) |
| Principe technique | Un moteur de jeu unique, indépendant de l'interface et du réseau, partagé par les 5 plateformes |
| Comptes | Aucun. Pas de compte, pas de classement mondial, pas de classement en ligne |
| Langue | Français uniquement (interface, dictionnaire, définitions) |
| Principe de conception | Simplicité : aucune fonctionnalité ni couche d'architecture qui ne sert pas directement le règlement ou les listes de la section 3 |

## 1 bis. Exigence fondamentale : le jeu fonctionne hors ligne

1. Un joueur peut **jouer sans connexion Internet**, sans aucune restriction, dans tous les modes sauf « Internet ». Wi-Fi local signifie un réseau local sans accès à Internet (routeur sans abonnement, point d'accès créé par un téléphone).
2. **Aucune requête réseau au lancement.** Aucun écran ne bloque ni n'attend le réseau.
3. **Progression, statistiques, récompenses, thèmes débloqués, historique et réglages sont sauvegardés localement** sur l'appareil (SQLite) et survivent à la fermeture de l'application et au redémarrage. Export et import JSON pour changer de téléphone.
4. **Toutes les ressources sont embarquées** : dictionnaire, définitions, polices, sons, musiques, images. Sur le Web, le moteur de rendu aussi (voir section 14).
5. Le mode Internet est le seul qui exige une connexion, par nature. S'il n'y en a pas, l'application l'explique clairement et propose les modes hors ligne. **Aucune récompense, progression ou fonctionnalité de jeu n'est réservée au mode Internet.**
6. **Aucun classement mondial ou en ligne**, sous aucun nom (classement général, saison, leaderboard, score partagé sur serveur).
7. Une connexion **facultative** reste possible pour des fonctions annexes (signal anonyme de comptage, section 14 bis). Elle est désactivée par défaut, silencieuse, jamais bloquante.

Le tableau d'audit hors ligne de chaque fonctionnalité est en Annexe C.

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

**Égalité (règle modifiée en v2.0 par le propriétaire)** : le départage ne s'applique que si les totaux sont égaux à la fin du match (A5). Il ne peut plus se terminer par un match nul.
1. L'application lance une épreuve de **3 minutes**.
2. Elle génère un **nouveau tirage de 9 lettres**.
3. Les deux joueurs cherchent **simultanément** un mot valide.
4. **Le premier joueur qui soumet un mot valide remporte le départage**, donc le match.
5. Si personne ne trouve de mot valide pendant les 3 minutes, l'application génère **automatiquement un nouveau tirage de 9 lettres**.
6. Elle relance **immédiatement** une nouvelle épreuve de 3 minutes.
7. Ce mécanisme se répète **jusqu'à ce qu'un joueur trouve un mot valide**. Il n'y a ni limite d'épreuves ni match nul pour cette situation.

Les règles de validité du dictionnaire et de disponibilité des lettres (section 2) s'appliquent sans changement.

## 2 bis. Départage : précisions d'application

Ces précisions complètent la règle ci-dessus sans la modifier. Les valeurs sont dans `rules_config.dart`.

| Sujet | Spécification |
|---|---|
| Tirage | Automatique, aléatoire, pondéré par la fréquence des lettres en français, 3 à 5 voyelles. **Garde-fou technique** : le tirage est refait en interne tant qu'il ne contient pas au moins 5 mots valides de 3 lettres ou plus (⚠ A13). Les lettres sont renouvelées à chaque épreuve |
| Soumission | Plusieurs tentatives autorisées pendant l'épreuve. Chaque tentative est vérifiée aussitôt par l'arbitre, avec retour visible « mot valide » ou « mot non valide ». Une tentative non valide n'a aucune pénalité. Limite de cadence de 1 tentative par seconde et par joueur, uniquement contre le spam (⚠ A13) |
| Premier arrivé | Le premier mot valide **reçu par l'arbitre** gagne. Si deux messages arrivent dans le même traitement, l'ordre d'arrivée fait foi (⚠ A13) |
| Chronomètre | L'arbitre envoie l'instant de début et la durée. Les clients calculent leur écart d'horloge par échanges d'aller-retour. Écart d'affichage entre les deux joueurs : 250 ms au plus en local, 500 ms au plus par Internet (mesuré par test avec latence simulée) |
| Interface | Compteur « Épreuve n° N », animation courte entre deux épreuves (1,5 à 2,5 s, ignorable), renouvellement visible des lettres, musique dédiée (section 9 bis) |
| Déconnexion | L'arbitre garde la place 60 s (comme A9). Au-delà, le joueur absent perd le départage et le match. Si **les deux** sont absents plus de 60 s, le match est enregistré « interrompu » (ni victoire ni nul) |
| Abandon | Bouton « Abandonner » avec confirmation : le match est perdu |
| Inactivité | Si aucun des deux joueurs n'a eu la moindre interaction (toucher, saisie, déplacement de tuile) pendant 3 épreuves consécutives, le match est enregistré « interrompu pour inactivité » (⚠ A13). Ce garde-fou évite un départage bloqué sans limiter le nombre d'épreuves de joueurs actifs |
| Contre le bot | Mêmes règles. Le bot trouve ou non un mot selon son niveau (section 8 bis) |
| Historique | Chaque épreuve (tirage, tentatives, gagnant, instant) est enregistrée dans `Tiebreak` |

## 3. Fonctionnalités par priorité

### 3.0 Corrections critiques (Lot E1, à traiter en premier)
- **C1 Wi-Fi local et QR code** : le QR code ne doit plus contenir `localhost` (section 8 B).
- **C2 Bot trop lent** : réponse quasi immédiate, aucun blocage de l'interface (section 8 bis).
- **C3 APK Android universel** compatible avec les téléphones modestes, dont le Redmi 14C (section 14).
- **C4 Nom « A à Z Gilous »** sur les 5 plateformes (section 14).
- **C5 Audit hors ligne** : retirer toute dépendance réseau au lancement et pendant le jeu (Annexe C).

### 3.1 Essentiel (sans cela, pas de jeu)
- Moteur de règles complet et testé (`gilous_engine`) ; toutes les valeurs de règles dans `rules_config.dart`.
- Dictionnaire hors ligne (`gilous_dict`) avec validation des mots et index rapide.
- Partie complète à 2, de l'accueil au résultat final, **y compris le nouveau départage**.
- Mode « 2 joueurs sur le même appareil » (mot de chaque joueur masqué à l'autre, écran de passation).
- Mode contre le bot (5 niveaux, hors ligne).
- Profil (pseudo, avatar), écran de résultats, paramètres de base.
- Modes Wi-Fi local, Bluetooth LE selon la matrice, Internet (facultatif), tels que déjà prévus en v1.4.

### 3.2 Nécessaire à la version 1.0
- **Tous les mots valides** à la fin de chaque manche, avec points, longueur et définition (section 9). Cela remplace les « 5 meilleurs mots » de la v1.4.
- Déplacement libre des lettres par glisser-déposer (conservé de la v1.4).
- **Identité sonore originale** et musique de chronomètre de 3 minutes (section 9 bis).
- **Progression locale** : profil enrichi, XP, niveaux, succès, séries de victoires, statistiques (section 8 ter).
- **Thèmes et cosmétiques de base** débloqués hors ligne, **défis hors ligne** contre les bots.
- Historique local, export et import JSON (progression comprise).
- **Version Web sur GitHub Pages**, utilisable hors ligne après le premier chargement (section 14).
- Animations, sons, interface responsive, exécutables, README.

### 3.3 Évolutions compétitives (après la 1.0)
- **Tournois hors ligne** contre des bots, à élimination directe.
- **Rangs** Bronze à Légende (progression locale).
- Cadres de profil, titres, effets de victoire et animations exclusives avancés ; thèmes **Cosmos** et **Légendaire**.

### 3.4 Améliorations futures (ne pas développer sans autorisation)
- Revanche en un clic.
- Partage du résultat.
- Signal anonyme facultatif pour compter les installations (section 14 bis).
- Comptes optionnels, **sans classement mondial**.

### 3.5 Fonctionnalités qui exigent un serveur, un compte, une dépense ou du matériel

| Fonctionnalité | Besoin | Observation |
|---|---|---|
| Mode Internet | Serveur WebSocket hébergé | Facultatif pour jouer. Hébergement distinct de GitHub Pages (section 14) |
| Signal anonyme de comptage | Petit point d'accès serveur | Futur, facultatif, avec consentement |
| Publication Google Play | Compte développeur (environ 25 $ une fois) | Autorisation du propriétaire requise |
| iOS et macOS | Compte Apple (environ 99 $ par an) et machine macOS ou CI macOS | Autorisation requise |
| Test Bluetooth | 2 appareils physiques | Vérification faite par le propriétaire |
| Test sur téléphone modeste | Un Redmi 14C ou équivalent | Vérification faite par le propriétaire |
| Clé de signature Android | Générée et conservée par le propriétaire | Voir section 14 |

### 3.6 Retiré ou remplacé
- Classement mondial, classement en ligne, saisons en ligne, match classé en ligne, comptes pour la compétition : **supprimés**.
- Missions quotidiennes (élément F4) : **supprimées** (⚠ A12).
- Les « 5 meilleurs mots » : remplacés par **tous les mots valides**.
- Départage par mot mélangé en 30 s et liste de 500 mots de départage : **supprimés**, remplacés par le départage de la section 2.

## 4. Parcours utilisateur

1. **Accueil** : Contre le bot, Gilous Arena, Créer une partie, Rejoindre, Profil, Historique, Paramètres.
2. **Création** : pseudo, nombre de manches, mode (Wi-Fi, Bluetooth, Internet, même appareil). Un code, un lien ou un QR code est affiché. Pour jouer contre le bot : pseudo, nombre de manches, niveau du bot (1 à 5), la partie démarre directement.
3. **Rejoindre** : scan du QR code, découverte automatique, saisie du code ou saisie manuelle de l'adresse IP et du port.
4. **Salle d'attente** : les deux pseudos sont visibles, puis le tirage au sort désigne le premier joueur.
5. **Constitution** : 9 étapes d'annonce puis de choix de lettre, chronomètre de 20 s.
6. **Recherche** : 3 minutes, tuiles déplaçables, validation. Le mot adverse reste masqué.
7. **Résultat de manche** : mots des deux joueurs, points, pénalités, score cumulé. Puis **liste de tous les mots possibles**, calculée à cet instant seulement.
8. **Départage** si égalité à la fin du match : épreuves de 3 minutes enchaînées jusqu'à un gagnant.
9. **Résultat final** : vainqueur, XP gagnée, récompenses éventuelles débloquées (animation), retour à l'accueil.
10. **Gilous Arena** : choix entre Défis, Tournois (après 1.0) et Parcours ; chaque match se déroule comme un match contre le bot, avec récompenses en fin de match.

## 5. Écrans et interface

| Écran | Contenu essentiel |
|---|---|
| Accueil | Logo, 7 entrées (voir section 4), niveau et titre du joueur, état de la connexion si un mode réseau est choisi |
| Profil | Pseudo, avatar, cadre, titre, rang, niveau, barre d'XP, victoires, défaites, taux de victoire, meilleur score, meilleur mot, série de victoires, thème équipé |
| Collection | Thèmes, avatars, cadres, titres, effets de victoire : aperçu de chaque élément, condition de déblocage et progression visibles pour les éléments verrouillés |
| Succès | Liste des succès, progression de chacun, récompense associée |
| Gilous Arena | Défis par chapitres, tournois (après 1.0), parcours, récompenses à venir |
| Créer / Rejoindre | Mode, code, QR code, adresse IP et port affichés en texte, liste d'appareils proches, saisie manuelle IP et port, bouton « Tester la connexion » |
| Configuration | Nombre de manches ; contre le bot : niveau de 1 à 5 avec description |
| Tirage au sort | Animation courte, annonce du premier joueur |
| Constitution | Grille de 9 cases, boutons Consonne / Voyelle, clavier A–Z, chronomètre 20 s |
| Recherche | 9 tuiles déplaçables, zone du mot, bouton Valider, chronomètre 3:00, mot adverse masqué. L'appui simple sur une tuile continue de l'ajouter au mot |
| Départage | Compteur « Épreuve n° N », chronomètre 3:00, 9 lettres, zone de saisie, retour immédiat sur chaque tentative, animation entre deux épreuves |
| Résultat de manche | Mots des joueurs, points, pénalités, score cumulé, puis **liste de tous les mots valides** : mot accentué, longueur, points, définition courte d'une phrase. Tri par longueur, par points ou alphabétique, recherche, liste fluide. Un clic ouvre une fenêtre de définition. Le mot de chaque joueur est repéré dans la liste |
| Résultat final | Vainqueur, détail par manche, XP, récompenses, retour à l'accueil |
| Déblocage | Animation courte d'un nouvel élément obtenu, bouton « Équiper » |
| Historique | Parties locales, tournois, défis |
| Paramètres | Musique (activer, volume), effets sonores (activer, volume), vibrations, thème, animations réduites, export et import JSON, réinitialisation (avec confirmation), signal anonyme (désactivé, futur), licences et sources, diagnostic réseau |

**Identité visuelle (évolution premium, base conservée)** : fond indigo profond, tuiles crème avec valeur en petit, accent jaune citron, rouge pour les pénalités. Polices Poppins (titres) et Nunito (texte), **embarquées** (jamais chargées depuis Internet). Priorité à la lisibilité et à la fluidité :
- une seule animation principale par écran, aucun effet permanent coûteux ;
- réglage « Animations réduites », activé automatiquement si l'appareil est détecté à faible mémoire (⚠ A16) ;
- écrans de victoire mémorables mais courts (3 s au plus, ignorables) ; présentation des rangs et déblocage animé ;
- interface testée sur petit écran (720 × 1600) et sur ordinateur ;
- chaque thème est défini par un jeu de couleurs (jetons) et des éléments légers dessinés par le code (vectoriel, aucun gros fichier image) ; contraste de texte d'au moins 4,5 à 1 vérifié par test automatique sur chaque thème.

## 6. Architecture technique

**Paquets Dart (monorepo)**

| Paquet | Rôle |
|---|---|
| `gilous_engine` | Dart pur, sans interface ni réseau : états de la partie, règles, score, validation des lettres, départage (nouvelle règle) |
| `gilous_dict` | Dictionnaire en structure compacte, validation, **index par signature de lettres**, recherche de tous les mots d'un tirage, choix de mot du bot, accès paresseux aux définitions |
| `gilous_progress` **(nouveau)** | Dart pur : XP, niveaux, rangs, succès, défis, tournois simulés, règles de déblocage des récompenses. Ne dépend que d'un résumé de fin de match fourni par le moteur, jamais l'inverse. Justification : logique volumineuse à tester seule, et garantie structurelle que les récompenses ne modifient jamais le jeu |
| `gilous_net` | Interface `GameTransport` et ses 3 implémentations : WebSocket (Internet), Wi-Fi local, Bluetooth LE |
| `gilous_server` | Serveur WebSocket en Dart pour le mode Internet, réutilise `gilous_engine` |
| `gilous_app` | Application Flutter : interface, thèmes, sons, stockage local, pilotage du bot |

**Principes (conservés de la v1.4)**
- Une seule source de vérité par partie, l'**arbitre** : le serveur en mode Internet, l'appareil hôte en Wi-Fi local et en Bluetooth, le moteur local pour le bot et le mode « même appareil ». L'arbitre contrôle les chronomètres, valide les actions et envoie l'état complet à chaque étape.
- Les clients envoient des intentions ; l'arbitre répond par des événements numérotés ; un client qui se reconnecte reçoit un instantané complet.
- Le même protocole JSON sur les 3 transports ; sur Bluetooth, messages fragmentés.
- Toutes les valeurs de règles dans `rules_config.dart`. Les valeurs de progression (XP, rangs, conditions de déblocage) sont dans un fichier séparé `progression_config.dart`, car elles ne touchent pas aux règles du jeu.
- Pas de paquet, couche ou abstraction supplémentaire sans besoin démontré ; toute exception est notée dans `DECISIONS.md`.

**Impacts des nouvelles fonctionnalités sur l'existant**
- **Comptes et identification** : aucun besoin, puisque la compétition est locale.
- **Stockage** : nouvelle version du schéma SQLite avec **migration depuis la v1.4** (historique et profils conservés), testée à partir d'une base v1.4 de référence.
- **Synchronisation multijoueur** : seul le départage change (épreuves répétées, tentatives vérifiées une à une). Le protocole gagne les messages `tiebreak_start`, `tiebreak_attempt`, `tiebreak_result`.
- **Dictionnaire enrichi** : fichiers séparés pour la validation (petit, chargé au démarrage) et les définitions (lus à la demande), afin de garder un démarrage rapide sur téléphone modeste.
- **Sécurité** : plus de classement à protéger. Les risques restants sont listés section 11.

## 7. Technologies retenues

| Besoin | Choix | Justification |
|---|---|---|
| Interface 5 plateformes | Flutter (dernière version stable) | Un seul code pour les 5 plateformes (conservé) |
| Langage | Dart | Moteur partagé application et serveur (conservé) |
| État | Riverpod | Simple, testable (conservé) |
| Stockage local | drift (SQLite, aussi sur le Web) | Historique, profils, progression, déblocages (conservé, schéma étendu) |
| Internet | web_socket_channel + serveur Dart (shelf) | Temps réel, léger (conservé, facultatif pour jouer) |
| Wi-Fi local | dart:io (serveur WebSocket lié à toutes les interfaces IPv4) + nsd (mDNS) + QR code + `NetworkInterface` pour l'adresse IP | Aucune infrastructure. Détection de changement d'IP : `connectivity_plus` plus contrôle périodique |
| Bluetooth | BLE (GATT) avec flutter_blue_plus + plugin ou code natif côté hôte | Seul Bluetooth disponible sur iOS pour cet usage (conservé) |
| Lecture du QR code | Le paquet déjà utilisé par le projet (à identifier lors de l'audit) | Ne pas en changer sans raison |
| Audio | `audioplayers` (ou équivalent couvrant les 5 plateformes, à valider) | Effets à faible latence et musique, sur toutes les plateformes. Aucune synthèse en temps réel sur l'appareil |
| Génération des sons | Scripts reproductibles dans `tools/build_audio` : Python 3 et numpy pour la synthèse, ffmpeg pour la compression, exécutés **à la construction du projet** (jamais sur l'appareil) | La synthèse en temps réel coûterait du processeur sur téléphone modeste. Les fichiers générés sont versionnés dans Git |
| Icônes d'application | `flutter_launcher_icons` (outil de développement) | Génère les icônes des 5 plateformes à partir d'une seule source |
| Tests | flutter_test, integration_test, glados ou équivalent | Voir section 12 |
| CI et déploiement Web | GitHub Actions et GitHub Pages | Voir section 14 |
| Suivi et sauvegarde | Git | Voir Annexe B |
| **Exclus** | SDK de statistiques tiers, polices ou ressources chargées depuis Internet, paquet `google_fonts` en mode téléchargement | Hors ligne et vie privée |

Si un paquet ne fonctionne pas sur une plateforme, Antigravity choisit l'alternative la plus simple et la note dans `DECISIONS.md`.

## 8. Architecture multijoueur

**A. Internet (facultatif, uniquement pour jouer à distance)**
- Salle privée créée sur le serveur, code de 6 caractères (alphabet sans O/0/I/1) et lien d'invitation. Le lien pointe vers la version Web hébergée sur GitHub Pages, avec le code dans la partie après `#` : `https://<utilisateur>.github.io/<dépôt>/#/join/<CODE>`. Un domaine personnalisé est possible plus tard.
- L'adresse du serveur est une variable de construction (`--dart-define=SERVER_URL=wss://...`), jamais écrite en dur.
- Connexion wss://. Battement de cœur toutes les 5 s.
- Coupure : l'arbitre garde la place pendant 60 s ⚠ ; les chronomètres continuent. À la reconnexion, instantané complet.
- Salles en mémoire, supprimées après 10 minutes d'inactivité. Le serveur vérifie l'origine (`Origin`) des connexions Web.
- Sans Internet ou sans serveur joignable : message clair et accès direct aux modes hors ligne.

**B. Wi-Fi local (correction C1 du QR code)**

*Cause à traiter.* Le QR code actuel contient `localhost`, qui désigne l'appareil qui le lit et non l'hôte. Un autre téléphone ne peut donc pas rejoindre la partie. Antigravity vérifie aussi que le serveur local écoute sur toutes les interfaces et non sur l'adresse de bouclage seule.

*Spécification corrigée.*

| Sujet | Exigence |
|---|---|
| Écoute | Le serveur de l'hôte est lié à `InternetAddress.anyIPv4` (toutes les interfaces), jamais à `loopback`. Port par défaut 8765 ; s'il est occupé, un port libre est choisi et c'est celui-là qui est affiché |
| Adresse de l'hôte | Récupération des interfaces IPv4 avec `NetworkInterface.list`. Sont retenues les adresses privées (10.x, 172.16 à 172.31, 192.168.x). Sont exclues : `127.x`, `0.0.0.0`, `169.254.x` (adresse automatique), interfaces virtuelles et VPN (noms contenant `docker`, `vEthernet`, `tun`, `utun`, `vmnet`), interface mobile (`rmnet`) |
| Point d'accès | Quand l'hôte partage sa connexion (hotspot Android ou iOS), l'adresse de l'interface de partage est retenue (par exemple 192.168.43.1 sur Android). Cas à tester sur appareil |
| Plusieurs adresses | Choix par priorité : Wi-Fi, puis point d'accès, puis Ethernet. Les autres adresses sont proposées dans « Autres adresses » sur l'écran de l'hôte |
| Contenu du QR code | Une adresse web ordinaire : `http://<IPv4>:<port>/join?c=<CODE>`. Elle est lisible par le scanner de l'application et par l'appareil photo d'un téléphone sans l'application, qui ouvre alors la version Web servie par l'hôte |
| Refus de contenu invalide | Le générateur et le lecteur **refusent** `localhost`, `127.x`, `0.0.0.0` et les adresses non privées, avec un message d'erreur. Test automatique obligatoire |
| Changement d'IP | Écoute des changements de réseau et contrôle toutes les 5 s. Si l'IP change pendant l'attente, le QR code et l'adresse affichée sont régénérés. Si elle change en cours de partie, l'invité tente de se reconnecter par découverte mDNS avec le code de la partie, puis affiche la saisie manuelle |
| Découverte mDNS | Annonce du service `_gilous._tcp` avec le code en métadonnée. L'invité détecte l'hôte automatiquement quand le réseau le permet. Si mDNS est bloqué, la saisie manuelle reste disponible |
| Solution de secours manuelle | Champs « adresse IP » et « port », plus le code. Validation du format avant connexion. Adresse et port toujours affichés en texte sous le QR code de l'hôte |
| Erreurs de connexion | Délai de connexion de 4 s. Messages distincts : adresse injoignable (« les deux appareils sont-ils sur le même réseau ? »), connexion refusée (« la partie est-elle toujours ouverte ? »), code incorrect, partie complète, version de l'application incompatible. Un réseau qui isole les appareils entre eux (fréquent en Wi-Fi public) est signalé, avec la suggestion d'utiliser le point d'accès d'un téléphone |
| Diagnostic | Bouton « Tester la connexion » : vérifie l'adresse, le port et un message de contrôle aller-retour avec l'hôte |
| Version Web de l'invité | Si l'hôte est une application native, il sert aussi la version Web en HTTP sur son adresse locale. Cette version Web est construite **sans ressource externe** (section 14) pour fonctionner sans Internet. Un navigateur ne peut pas être hôte |

*Permissions et configuration par plateforme.*

| Plateforme | À configurer |
|---|---|
| Android | `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE` (mDNS) ; `CAMERA` demandée **au moment du scan** avec message d'explication, et refus géré avec repli sur la saisie manuelle. Vérifier si l'accès réseau en clair vers les adresses locales est bloqué sur Android 9 et plus pour les connexions faites par l'application ; ne l'autoriser que si nécessaire et le noter dans `DECISIONS.md` |
| iOS | `NSCameraUsageDescription`, `NSLocalNetworkUsageDescription`, `NSBonjourServices` contenant `_gilous._tcp`. La permission « réseau local » apparaît à la première utilisation et son refus doit être géré par un message qui explique comment l'activer |
| macOS | Autorisations du bac à sable : serveur réseau, client réseau, caméra |
| Windows | Autorisation du pare-feu à la première écoute (l'expliquer à l'utilisateur) ; pas de scan de QR code par caméra, saisie manuelle et mDNS à la place |
| Web | Pas de rôle d'hôte. Le scan de QR code se fait avec l'appareil photo du téléphone, qui ouvre la page servie par l'hôte |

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

## 8 bis. Mode contre le bot (hors réseau, correction C2 : rapidité)

**Principe.** La partie se joue sur un seul appareil. L'arbitre est le moteur local et le bot occupe la place du second joueur. Aucun serveur, Wi-Fi ni Bluetooth n'est utilisé. Le bot ne dépend d'aucun calcul réseau.

**Cause à traiter.** Pendant certaines parties, le joueur attend trop longtemps que le bot « réfléchisse ». Antigravity commence par mesurer où le temps est perdu (parcours du dictionnaire, calcul sur le fil principal, délais artificiels du tableau v1.4) et note les mesures dans `DECISIONS.md`.

**Exigences de rapidité**

| Exigence | Critère mesurable |
|---|---|
| Calcul du mot du bot | Moins de 50 ms en objectif, 300 ms au plus, mesuré sur appareil d'entrée de gamme |
| Interface jamais bloquée | Aucun calcul du bot ne fait perdre une image de plus de 100 ms (mesure par `addTimingsCallback`). Sur mobile et ordinateur, calcul dans un isolat ; sur le Web, calcul découpé en petites tâches |
| Aucune attente artificielle en manche normale | Le bot choisit son mot dès le début de la recherche et le **valide en silence immédiatement**. Son mot et son statut ne sont révélés qu'à la fin de la manche. La manche se termine dès que le joueur valide, ou à 3:00. Le joueur n'attend donc jamais le bot |
| Choix de lettre du bot | Délai court et identique à tous les niveaux : 400 à 1 200 ms, avec une brève animation fluide, jamais l'impression d'un blocage |
| Animation de réflexion | Uniquement pendant ce délai, 1,2 s au plus. Aucune autre pause « le bot réfléchit » |
| Préparation à l'avance | Le dictionnaire et son index sont chargés pendant l'écran de démarrage et réchauffés (une recherche d'essai) avant la première partie |
| Qualité et non attente | Le niveau du bot change **la qualité de ses choix**, jamais le temps d'attente |

**Méthode de recherche rapide (obligatoire).** Un tirage de 9 lettres a au plus 511 sous-ensembles non vides de lettres. Le dictionnaire contient un index trié par **signature** (les lettres du mot rangées dans l'ordre alphabétique). Pour un tirage, on génère chaque sous-ensemble sous forme de signature et on la cherche par recherche dichotomique, ce qui évite de parcourir tous les mots. Le bot demande à `gilous_dict` uniquement `motPourNiveau(tirage, niveau, graine)`, qui s'arrête dès qu'un mot convenable est trouvé et **ne construit pas la liste complète** affichée en fin de manche. Le niveau 5 explore les longueurs de 9 vers 1 et s'arrête à la première longueur non vide (meilleur mot).

**Équité (aucune triche).** Le bot ne connaît que ce qu'un joueur humain voit : les lettres tirées et les catégories annoncées. Il ne lit jamais le mot du joueur. Il respecte toutes les règles de la section 2 : mot du dictionnaire, lettres du tirage, soumission unique et définitive (A7).

**Constitution des lettres.**
- Quand le bot annonce : il choisit « voyelle » ou « consonne » pour viser 3 à 5 voyelles sur les 9 lettres.
- Quand le bot choisit : il tire une lettre de la catégorie annoncée, pondérée par la fréquence des lettres en français.
- Les niveaux bas peuvent se tromper de catégorie, avec la pénalité habituelle (A2), selon le tableau.

**Niveaux** (valeurs provisoires, ⚠ A11)

| Niveau | Nom | Longueur du mot visé | Erreur de catégorie | Départage : chance de trouver un mot | Départage : instant de la trouvaille |
|---|---|---|---|---|---|
| 1 | Débutant | 3 à 4 lettres | 15 % | 35 % | 120 à 170 s |
| 2 | Facile | 4 à 5 lettres | 8 % | 50 % | 90 à 160 s |
| 3 | Moyen | 5 à 6 lettres | 3 % | 70 % | 60 à 140 s |
| 4 | Fort | 7 à 8 lettres | 0 % | 85 % | 40 à 110 s |
| 5 | Expert | le meilleur mot possible | 0 % | 95 % | 25 à 80 s |

Si aucun mot de la longueur visée n'existe, le bot prend le mot valide le plus proche en dessous.

**Départage contre le bot.** À chaque épreuve, le bot « trouve » un mot avec la probabilité du tableau, à un instant tiré dans l'intervalle du tableau. Si le joueur soumet un mot valide avant cet instant, il gagne. Sinon, le bot gagne à cet instant. Si le bot ne trouve pas, l'épreuve va jusqu'à 3:00, puis un nouveau tirage est lancé. Le chronomètre est visible : le joueur voit toujours le temps qui passe et il n'y a pas de pause inexpliquée.

**Affichage.** Le bot s'appelle « Bot (niveau N) » avec une icône dédiée. L'historique indique « contre le bot, niveau N ».

**Contraintes de test.** Comportement reproductible à partir d'une graine aléatoire. Le bot fonctionne en mode avion.

## 8 ter. Gilous Arena et progression hors ligne

**Principe.** Gilous Arena est un espace de compétition **entièrement hors ligne**, où le joueur affronte des bots, progresse, obtient des récompenses et consulte ses statistiques, le tout enregistré sur son téléphone. Il n'existe ni classement mondial, ni classement entre joueurs, ni serveur, ni compte. Les rangs sont une progression personnelle. Toutes les valeurs ci-dessous sont provisoires (⚠ A14) et regroupées dans `progression_config.dart`.

### Matchs
| Type | Description |
|---|---|
| Match amical | Les parties existantes (bot, même appareil, Wi-Fi, Bluetooth, Internet). Elles donnent de l'XP et alimentent les succès |
| Match de rang | Match contre un bot de niveau choisi ; seul type de match qui donne des points de rang |
| Défis | Objectifs permanents regroupés en chapitres, accomplis en jouant contre les bots |
| Défis entre amis | Matchs amicaux à 2 joueurs humains en mode local (même appareil, Wi-Fi, Bluetooth). Aucune dépendance à Internet |
| Tournois (après 1.0) | Élimination directe contre des bots, voir plus bas |

### XP et niveaux (éléments F1 et F2, ⚠ A12)
- XP par match terminé : 20. Victoire : +30, plus 10 fois le niveau du bot (+40 contre un humain). Mot valide de 7 lettres +5, de 8 lettres +10, de 9 lettres +25 (une fois par manche). Abandon : 0 XP.
- Série de victoires : bonus de +10 à 3 victoires, +20 à 5, +40 à 10.
- Niveau du joueur de 1 à 50. XP nécessaire pour passer du niveau n au suivant : 100 + 25 × (n − 1).

### Rangs (progression locale, après 1.0)
Six rangs : Bronze, Argent, Or, Platine, Diamant, Légende. Le rang dépend des **points de rang** (PR), obtenus uniquement en match de rang.
- PR gagnés par victoire contre un bot de niveau 1 à 5 : 3, 5, 8, 12, 18. Une défaite ne retire rien.
- Gain divisé par 2 si le niveau du bot est inférieur à l'indice du rang actuel (Argent = 2, Or = 3, Platine = 4, Diamant = 5) : cela évite de monter en jouant seulement les bots faciles.
- Seuils : Argent 100, Or 300, Platine 600, Diamant 1 000, Légende 1 500 **et** 10 victoires contre le bot niveau 5.
- **Aucune rétrogradation** : un rang atteint est définitivement acquis. Montée de rang : écran et son dédiés.

### Succès (élément F3)
| Succès | Condition | XP | Récompense |
|---|---|---|---|
| Première victoire | Gagner un match | 50 | Avatar |
| Neuf d'un coup | Trouver un mot de 9 lettres | 100 | Titre |
| Plume affûtée | 10 mots de 7 lettres ou plus | 80 | Avatar |
| Sans faute | Gagner un match sans pénalité | 60 | Titre |
| Dompteur de bot 1 à 5 | Battre le bot du niveau correspondant | 40, 60, 80, 120, 200 | Avatar (1 à 3), cadre (4), titre (5) |
| Série de 3, 5, 10 | Victoires consécutives (tous modes) | 40, 80, 150 | Titre, effet de victoire |
| Sang-froid | Gagner un départage | 100 | Effet de victoire |
| Jeu à deux | 5 matchs contre un humain en local | 60 | Cadre |
| Collectionneur | Débloquer 3 thèmes | 100 | Titre |

### Défis hors ligne (permanents, sans date limite, aucune mission quotidienne)
Trois chapitres de 5 défis. Un chapitre s'ouvre quand le précédent est terminé. Exemples :
- **Chapitre I « Apprenti »** : gagner contre le bot niveau 1 ; gagner une manche avec un mot de 5 lettres ou plus ; gagner un match sans pénalité ; totaliser 30 points sur un match de 3 manches ; battre le bot niveau 2.
- **Chapitre II « Lettré »** : battre le bot niveau 3 ; trouver un mot de 7 lettres ; remporter un match de 5 manches ; gagner 3 matchs d'affilée ; gagner avec 10 points d'avance ou plus.
- **Chapitre III « Maître »** : battre le bot niveau 4 puis niveau 5 ; trouver un mot de 8 lettres ou plus ; gagner un départage ; gagner 5 matchs d'affilée.

Chaque défi donne de l'XP ; chaque chapitre terminé donne une récompense (voir thèmes et titres).

### Tournois hors ligne (après 1.0)
- Formats : **mini-tournoi** à 4 participants (demi-finale puis finale) et **grand tournoi** à 8 (quarts, demis, finale). Le joueur et des bots.
- Le joueur choisit une difficulté D de 1 à 5. Adversaires du premier tour : niveau max(1, D − 1) ; deuxième tour : niveau D ; finale : niveau min(5, D + 1).
- Premiers tours en 1 manche, finale en 3 manches. Une égalité se règle par le départage de la section 2.
- Les autres rencontres sont **simulées** par `gilous_progress` : le bot de niveau supérieur gagne avec une probabilité de 50 % plus 10 points par écart de niveau, plafonnée à 90 %, tirée avec une graine enregistrée.
- Tableau des confrontations affiché, résultats et historique des tournois enregistrés localement. Un tournoi interrompu peut être repris.
- Récompenses : XP, titre, et thème Cosmos pour une victoire à un tournoi de difficulté 3 ou plus.

### Thèmes et récompenses cosmétiques
Un thème par défaut (le thème indigo actuel) plus cinq thèmes à débloquer. **Purement esthétiques**, ils ne changent ni les règles, ni les durées, ni le dictionnaire, ni le bot. Condition de déblocage visible dans la Collection, avec une barre de progression.

| Thème | Ambiance | Condition (provisoire) | Lot |
|---|---|---|---|
| Royal Gold | Noir et or | Terminer le chapitre I des défis | V1.0 |
| Cyberpunk | Violet et bleu électrique | Terminer le chapitre II | V1.0 |
| Mystique | Ésotérique et intellectuel (indigo profond, émeraude, motifs géométriques) | Trouver 3 mots de 8 lettres ou plus (cumulés) | V1.0 |
| Cosmos | Galaxies et étoiles (champ d'étoiles dessiné par le code) | Remporter un tournoi de difficulté 3 ou plus | Évolutions |
| Légendaire | Prestigieux, noir et or lumineux, animation discrète | Atteindre le rang Légende | Évolutions |

Autres récompenses : avatars (12 de base plus 12 à débloquer), cadres de profil (un par rang plus 2 spéciaux), au moins 12 titres, 3 à 4 effets de victoire, une animation exclusive par thème. Toutes les images sont **dessinées par le code ou créées pour le jeu**, jamais téléchargées. Une liste `ASSETS_LICENSES.md` consigne l'origine de chaque ressource.

### Profil et statistiques (locaux)
Pseudo, avatar, rang, niveau, XP, victoires, défaites, taux de victoire, meilleur score, meilleur mot, série en cours et meilleure série, thème équipé, cadre et titre équipés. Les statistiques détaillées (par mode et par niveau de bot) sont consultables.

### Persistance et intégrité
- Tout est enregistré dans la base locale à la fin de chaque match et à chaque déblocage (jamais seulement en mémoire).
- **Une récompense obtenue reste définitivement acquise** après fermeture du jeu, redémarrage ou mise à jour. Les actions « Réinitialiser les statistiques » ne retirent pas les déblocages ; seule « Tout réinitialiser » le fait, avec confirmation en deux étapes.
- Export et import JSON incluant la progression, avec numéro de version, somme de contrôle et validation stricte à l'import (valeurs bornées, champs inconnus ignorés) pour ne jamais faire planter l'application.
- Le Web enregistre dans le navigateur : vider les données du navigateur efface la progression. L'export JSON est proposé aux utilisateurs du Web.

### Protection contre les abus
Sans classement partagé, une modification locale des statistiques n'a aucune conséquence sur autrui. Sont tout de même prévus : pas d'XP ni de PR en cas d'abandon, gain de rang réduit contre les bots trop faibles, import JSON validé, récompenses calculées par `gilous_progress` à partir de résumés de match produits par le moteur.

## 9. Gestion du dictionnaire

Source : Wiktionnaire français, via un export structuré (extraction wiktextract ou dump officiel de Wikimedia). Aucune requête vers le Wiktionnaire pendant le jeu.

**Pipeline de génération (script reproductible `tools/build_dict`)**
1. Ne garder que les entrées de langue français : noms communs, verbes, adjectifs, adverbes, prépositions, etc., y compris les formes fléchies (pluriels, féminins, conjugaisons).
2. Exclure : noms propres, prénoms, abréviations, sigles, symboles, locutions avec espace, tiret ou apostrophe, sections d'autres langues.
3. Normaliser : majuscules, accents retirés (é devient E, ç devient C), ligatures œ → OE et æ → AE (la ligature compte pour deux lettres).
4. Ne garder que les mots de 1 à 9 lettres.
5. Appliquer `exclusions.txt` et `inclusions.txt`, modifiables à la main.
6. Conserver, pour chaque mot normalisé, **toutes ses formes accentuées** réelles (par exemple PECHE : pêche, péché, pêché).
7. Associer à chaque forme une **définition courte** (voir ci-dessous).
8. Produire un rapport `DICT_REPORT.md` : nombre de mots, tailles des fichiers, part de mots avec définition, nombre de définitions tronquées, ambiguës ou absentes. **Aucun chiffre n'est annoncé avant d'être mesuré.**

**Structure des fichiers (pour la vitesse et la mémoire).**
- Fichier de validation et d'index : tableaux d'octets triés, sans créer des centaines de milliers d'objets `String` en mémoire. Deux accès : par mot normalisé (validation, recherche dichotomique) et par **signature de lettres** (index du bot et de la liste complète, section 8 bis).
- Fichier des formes accentuées : lié aux mots normalisés.
- Fichier des définitions : **séparé**, consulté à la demande (accès par position), jamais chargé en entier en mémoire.
- Le chargement du fichier de validation et de l'index doit rester sous 2 s sur un téléphone d'entrée de gamme (mesuré, voir section 12). Budget indicatif pour l'ensemble dictionnaire, formes et définitions : 12 Mo ou moins dans l'application ; s'il est dépassé, les définitions des formes rares sont remplacées par la mention « forme de … » issue des données.

**Validation d'un mot** : (1) le mot normalisé existe dans le dictionnaire, (2) ses lettres respectent le multiensemble des 9 lettres. Un mot affiché garde ses accents d'origine (A8).

**Liste de tous les mots valides (fin de manche)**
- L'arbitre appelle `gilous_dict.tousLesMots(neufLettres)` **après la fin de la manche**, jamais pendant la recherche des joueurs, et jamais avant dans l'événement envoyé aux clients.
- Chaque entrée : mot correctement accentué, longueur en lettres, points (mêmes règles que le score, dont le bonus de 9 lettres, A1), définition courte.
- Une orthographe accentuée n'apparaît qu'une fois, même si le mot a plusieurs natures grammaticales (définition principale plus mention « autres sens »).
- Tri : par points (défaut, puis ordre alphabétique), par longueur, ou alphabétique. Recherche dans les résultats, insensible aux accents et à la casse, avec 150 ms d'attente avant filtrage.
- Affichage fluide même avec plusieurs milliers de mots : liste virtualisée (seules les lignes visibles sont construites), définitions chargées à la demande pour les lignes visibles.
- Calcul de la liste en moins de 300 ms en objectif. Pendant le calcul, l'affichage montre déjà le résultat de la manche (la liste apparaît ensuite, sans bloquer).

**Définitions**
- **Source** : le Wiktionnaire, première définition de chaque entrée. On retire le balisage, les modèles, les exemples et les renvois ; la définition est ramenée à **une phrase** de 140 caractères au plus, coupée à une limite de phrase ou de point-virgule, jamais au milieu d'un mot.
- **Formes fléchies** : la définition est celle du Wiktionnaire quand elle existe (par exemple « Pluriel de … »). Si elle manque, la mention est produite à partir des données de l'entrée (nature grammaticale et mot d'origine), marquée « forme de … », sans texte inventé.
- **Absente** : l'application affiche « Définition non disponible ». **Elle n'invente jamais de définition**, n'utilise aucun texte généré par intelligence artificielle, et ne présente jamais comme vérifiée une définition qui ne l'est pas.
- **Ambiguë** (plusieurs sens ou plusieurs natures) : la définition principale est affichée avec la mention « +N autres sens » ; la fenêtre de détail montre jusqu'à 3 sens.
- Fenêtre de détail au clic : mot, nature grammaticale si connue, définition(s), mention de la source.

**Licence et attribution** : le contenu du Wiktionnaire est publié sous licence Creative Commons avec partage à l'identique (version à confirmer). Obligations à respecter : mention de la source et du lien dans « Licences et sources » (Paramètres), indication que les définitions sont **adaptées** (raccourcies), et publication des fichiers de mots et de définitions dérivés sous la même licence, avec un fichier `DICTIONARY_LICENSE.md` dans le dépôt. Le code de l'application est un élément distinct. Ces points sont à faire confirmer avant publication (⚠ A19).

## 9 bis. Identité sonore originale

**Règles de provenance.** Aucun son ni aucune musique téléchargés sur Internet. Tout est **généré par programmation** ou créé spécialement pour le jeu. Le fichier `AUDIO_PROVENANCE.md` consigne, pour chaque fichier : nom, script générateur, graine, paramètres, outil d'encodage, date, et la mention que l'œuvre est originale. Les bibliothèques utilisées pour générer (numpy, ffmpeg) sont listées avec leur licence. Aucun échantillon externe.

**Fabrication.** `tools/build_audio` génère les sons de façon déterministe (même graine, même résultat), puis les compresse. Les fichiers obtenus sont ajoutés à Git : l'application et la CI n'ont pas besoin de Python. Format retenu après test des 5 plateformes parmi AAC, MP3 et OGG (le plus compatible). **Budget total de l'audio : 5 Mo.**

**Sons à produire**

| Son | Moment | Caractère |
|---|---|---|
| Ouverture | Lancement de l'application | Signature sonore de Gilous, 2 s |
| Début de partie | Après le tirage au sort | Motif ascendant, 1 s |
| Sélection de lettre | Annonce et choix de lettres | Petit son cristallin, 100 à 200 ms, légèrement différent selon la lettre (hauteur) |
| Validation | Mot soumis | Note nette |
| Pénalité | Mauvaise catégorie | Son grave et bref |
| Victoire, défaite | Fin de match | Phrases courtes de 2 à 3 s |
| Départage | Début de chaque épreuve | Motif tendu |
| Montée de rang | Nouveau rang | Fanfare brève |
| Récompense et déblocage de thème | Nouvel élément | Éclat lumineux, 2 s |
| Fin de manche, compte à rebours des 10 dernières secondes | Chronomètre | Tic discret |

**Musique principale du chronomètre (3 minutes)**
- Direction artistique : mystérieuse, intellectuelle, élégante, moderne, légèrement cinématique, reconnaissable. Synthèse sonore (nappes, notes pincées, percussions synthétiques), sans voix ni échantillon.
- Durée exacte : **180 s**, calée sur le chronomètre de la recherche.
- Progression :

| Intervalle | Tempo indicatif | Caractère |
|---|---|---|
| 0:00 à 1:30 | 80 à 88 battements par minute | Calme, mystérieux, concentré ; nappes et motif discret |
| 1:30 à 2:30 | 92 à 104 | Rythme progressivement plus présent, percussions légères |
| 2:30 à 3:00 | 110 à 140 | Accélération, percussions intensifiées, montée de tension |
| 3:00 | — | Arrêt contrôlé, suivi du son de fin de manche |

- **Musique du départage** : morceau distinct de 180 s, plus tendu, même progression d'intensité.
- Si la recherche se termine avant 3:00, la musique s'éteint en 500 ms. Après une reconnexion, la lecture se replace sur le temps écoulé donné par l'arbitre.
- **Optimisation téléphones modestes** : fichier pré-calculé lu par le décodeur de la plateforme ; aucune synthèse en temps réel ; effets courts chargés en mémoire au démarrage ; la lecture ne doit pas provoquer de chute de fluidité (mesure en section 12).
- **Réglages** : musique activable et désactivable, volume de la musique réglable, effets sonores activables, volume des effets réglable, **indépendants** les uns des autres. Les sons respectent le mode silencieux de l'appareil pour la musique.

**Vérifications.** Antigravity ne peut pas juger la qualité artistique. Il vérifie seulement des critères objectifs (durée de 180 s à 0,1 s près, absence d'écrêtage, niveau sonore homogène, taille, tempo du script conforme au tableau). **L'écoute et la validation artistique restent à la charge du propriétaire**, notées « à écouter » dans `ROADMAP.md`.

## 10. Modèle de données

**Partie « partie en cours » (conservée, modifiée pour le départage)**

| Entité | Champs principaux |
|---|---|
| Player | id, pseudo, avatar |
| Match | id, mode (bot, même appareil, Wi-Fi, Bluetooth, Internet, Arena), niveau du bot, nombre de manches, statut (en cours, terminé, **interrompu**, **interrompu pour inactivité**), graine aléatoire, date, version des règles |
| Round | id, numéro, premier joueur, 9 lettres, phase, début de phase (horloge arbitre) |
| LetterPick | round, ordre (1 à 9), annonceur, catégorie, choisisseur, lettre, source (manuel ou délai), pénalité |
| Submission | round, joueur, mot, valide, points, instant de soumission |
| **Tiebreak** (modifiée) | match, numéro d'épreuve, 9 lettres, graine, gagnant éventuel, instant du premier mot valide |
| **TiebreakAttempt** (nouvelle) | épreuve, joueur, mot, valide, instant |

**Partie « progression locale » (nouvelle, base SQLite versionnée avec migration depuis la v1.4)**

| Entité | Champs principaux |
|---|---|
| Profile | pseudo, avatar, cadre équipé, titre équipé, thème équipé, XP, niveau, points de rang, rang, séries (en cours, meilleure) |
| Stats | compteurs par mode et par niveau de bot : matchs, victoires, défaites, meilleur score, meilleur mot |
| Achievement | id, progression, date d'obtention |
| Unlock | type (thème, avatar, cadre, titre, effet), id, date, origine |
| Challenge | id, chapitre, progression, statut |
| Tournament | id, format, difficulté, graine, tableau, statut, résultat, date |
| Settings | musique, volume musique, effets, volume effets, vibrations, animations réduites, thème, consentement au signal anonyme (désactivé par défaut) |

**Messages du protocole** : join, ready, announce, pick, submit, snapshot, event, ping, error, plus `tiebreak_start`, `tiebreak_attempt`, `tiebreak_result`. Chaque événement porte un numéro de séquence et l'identifiant de la partie. La progression n'est **jamais** transmise sur le réseau.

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
| Départage bloqué | Délai de 60 s pour les déconnexions, abandon explicite, arrêt pour inactivité complète après 3 épreuves (section 2 bis) |
| Données locales altérées | Sans classement partagé, aucune conséquence pour autrui. Import JSON validé, bornes sur toutes les valeurs, version et somme de contrôle |
| Migration de la base | Sauvegarde automatique de la base avant migration, test depuis une base v1.4 de référence, retour impossible évité par copie de sécurité |
| QR code et réseau local | Refus des adresses de bouclage, du port invalide et des codes incorrects ; limitation du nombre de tentatives de code sur l'hôte |
| Serveur Internet (facultatif) | Vérification de l'origine (`Origin`), limitation de débit, aucune donnée personnelle, aucun secret dans le client |
| Signal anonyme (futur) | Désactivé par défaut, consentement explicite, aucun identifiant publicitaire, aucune adresse IP conservée, contenu exact affiché à l'utilisateur |
| Clé de signature Android | Générée et conservée par le propriétaire hors du dépôt, sauvegardée en double. Perdue, elle empêche toute mise à jour de l'application déjà installée |
| Licences des ressources | `DICTIONARY_LICENSE.md`, `AUDIO_PROVENANCE.md`, `ASSETS_LICENSES.md`, écran « Licences et sources » |
| Récompenses sans avantage | Le moteur, le dictionnaire et le bot ne dépendent d'aucun module de thème ou de récompense (contrôlé par test) |

## 12. Tests et critères de validation

| Niveau | Contenu |
|---|---|
| Unitaires | Règles, score (dont mot de 9 lettres), pénalités, multiensemble de lettres, alternance, tirage, départage, fin de partie |
| Dictionnaire | Listes de référence de mots acceptés et refusés, accents, pluriels, conjugaisons, exclusions |
| Aléatoires | Générer des milliers de parties simulées sans état incohérent |
| Glisser-déposer | Tests de widget : déplacer une tuile dans la rangée, de la rangée vers la zone du mot, réordonner dans la zone du mot, remettre une tuile dans la rangée ; chaque tuile n'est utilisée qu'une fois ; l'appui simple fonctionne toujours ; le mot soumis correspond à l'ordre affiché ; aucune tuile perdue ni dupliquée ; fonctionnement à la souris et au toucher |
| Intégration | Deux clients simulés contre l'arbitre : partie complète, coupure, reconnexion, latence élevée |
| Plateformes | Chaque combinaison de la matrice du paragraphe 8 testée et notée ; test Bluetooth sur appareils réels |
| Interface | Tests de parcours (integration_test) sur Android, Windows, Web, mobile et grand écran |
| Non-régression | Suite complète exécutée à la fin de chaque lot et avant chaque tag de phase ; pendant un lot, seuls les tests des paquets touchés |
| **Départage v2** | Épreuves enchaînées jusqu'à un gagnant sur des milliers de simulations (aucun match nul) ; nouveau tirage à chaque épreuve ; tirage contenant au moins 5 mots valides ; premier mot valide gagne ; tentatives invalides sans pénalité ; limite de cadence ; déconnexion 60 s, abandon, inactivité de 3 épreuves ; compteur d'épreuve et chronomètres synchronisés dans les tolérances ; départage contre bot de chaque niveau |
| **Bot : rapidité et niveaux** | Pour chaque niveau : mot valide et conforme au multiensemble ; score moyen croissant avec le niveau sur des centaines de tirages à graine fixe ; niveau 5 = longueur maximale ; le bot ne lit jamais le mot du joueur ; **calcul inférieur à 300 ms**, aucune image perdue de plus de 100 ms ; la manche se termine dès que le joueur valide ; délai de choix de lettre entre 400 et 1 200 ms ; fonctionne en mode avion |
| **Index et liste complète** | Pour des tirages de référence : tous les mots renvoyés sont valides, respectent le multiensemble, aucun mot valide n'est oublié (comparaison avec un parcours exhaustif du dictionnaire) ; mot de 9 lettres détecté ; tris et recherche corrects, insensibles aux accents ; liste calculée uniquement après la fin de manche ; liste de plusieurs milliers de mots fluide |
| **Définitions** | Définition d'une phrase au plus de 140 caractères, sans balisage ; mots sans définition affichent « Définition non disponible » ; aucune définition inventée ; formes fléchies traitées ; fenêtre de détail ; mention de la source présente dans l'écran des licences |
| **Wi-Fi et QR code** | Tests unitaires de sélection d'IP avec des listes d'interfaces simulées (Wi-Fi, hotspot, VPN, Docker) ; QR code jamais généré avec `localhost`, `127.x` ou `0.0.0.0` ; lecture et génération symétriques ; serveur lié à toutes les interfaces ; reconnexion après changement d'IP ; saisie manuelle ; refus de caméra ; **test réel sur 2 appareils** (hôte et invité) noté dans `ROADMAP.md` |
| **Hors ligne** | Pour chaque ligne de l'Annexe C : test en mode avion sans erreur ni blocage ; aucune requête réseau au lancement (vérifiée par un client réseau factice qui échoue le test s'il est appelé) ; version Web chargée sans accès à Internet après la première visite |
| **Progression** | Calculs d'XP, de niveau, de PR et de rang ; aucune rétrogradation ; conditions de déblocage de chaque thème et récompense ; persistance après redémarrage simulé ; export puis import identiques ; import d'un fichier corrompu sans plantage ; tournoi simulé reproductible avec sa graine ; reprise d'un tournoi |
| **Thèmes sans avantage** | Une partie jouée avec une graine fixe donne exactement le même résultat avec chaque thème équipé ; `gilous_engine` et `gilous_dict` n'importent aucun module de thème ou de récompense ; contraste du texte de chaque thème d'au moins 4,5 à 1 |
| **Migration de base** | Une base v1.4 de référence est migrée sans perte (profil, historique) |
| **Audio** | Durée des musiques de 180 s à 0,1 s près ; pas d'écrêtage ; taille totale inférieure à 5 Mo ; sons joués et coupés sans erreur sur les 5 plateformes ; réglages de musique et d'effets indépendants ; lecture sans perte de fluidité |
| **Nom et icônes** | Le nom « A à Z Gilous » est présent aux endroits listés en section 14, vérifié par un script de contrôle |
| **APK universel** | Contient les 3 architectures (contrôle de la liste des bibliothèques), version minimale d'Android vérifiée, installation et partie complète hors ligne sur appareil réel |
| **Web et GitHub Pages** | Construction sans ressource externe ; chemins relatifs corrects sous le sous-dossier du dépôt ; liens d'invitation avec `#` fonctionnels ; déploiement par le workflow |
| Performance (valeurs revues) | Démarrage inférieur à 3 s, chargement du dictionnaire inférieur à 2 s, validation d'un mot inférieure à 50 ms, **recherche du mot du bot inférieure à 300 ms, liste complète des mots inférieure à 300 ms**, au plus 5 % d'images dépassant 16 ms hors animations de victoire, mémoire inférieure à 250 Mo sur appareil d'entrée de gamme (valeurs à confirmer par mesure, jamais annoncées sans mesure) |

**Critères d'acceptation généraux** : une partie complète de bout en bout dans chaque mode annoncé ; reconnexion réussie après coupure de 30 s ; tous les tests automatiques verts ; aucun écart avec le règlement de la section 2 ; une fonctionnalité n'est « terminée » que si un test la couvre. Une vérification impossible sans matériel (Bluetooth réel, iOS, Redmi 14C, écoute des sons) est notée « non vérifiée » avec les étapes à faire par le propriétaire, **jamais « terminée »**. **Aucun résultat de test n'est inventé** : un test non exécuté est marqué « non exécuté ».

**Critères d'acceptation mesurables par fonctionnalité**

| N° | Fonctionnalité | Critère |
|---|---|---|
| AC-01 | QR code | Un invité sur un autre téléphone rejoint l'hôte par scan en moins de 10 s sur le même réseau ; aucun contenu `localhost` |
| AC-02 | Saisie manuelle | L'invité rejoint avec IP, port et code saisis à la main |
| AC-03 | Bot | Calcul du mot inférieur à 300 ms ; aucune attente de plus de 1,2 s attribuée au bot par manche |
| AC-04 | Départage | 0 match nul sur 10 000 simulations ; chronomètres affichés à moins de 250 ms d'écart en local |
| AC-05 | Liste de tous les mots | Aucun mot valide oublié sur 1 000 tirages de référence ; ouverture de la fenêtre de définition en moins de 100 ms |
| AC-06 | Définitions | 100 % des mots affichés ont soit une définition d'origine, soit « forme de … », soit « Définition non disponible » ; 0 définition inventée |
| AC-07 | Hors ligne | Tous les modes de jeu hors Internet démarrent et se terminent en mode avion |
| AC-08 | Progression | Progression identique après 3 redémarrages ; export et import identiques |
| AC-09 | Thèmes | Chaque thème se débloque par sa condition et reste débloqué après redémarrage |
| AC-10 | Audio | Musiques de 180 s, taille de l'audio inférieure à 5 Mo, réglages indépendants |
| AC-11 | APK | Un seul APK installe sur les 3 architectures ; taille à mesurer et reportée dans `ROADMAP.md` |
| AC-12 | Nom | « A à Z Gilous » affiché sur les 5 plateformes |
| AC-13 | GitHub Pages | Le workflow publie la version Web ; elle joue contre le bot sans Internet après le premier chargement |
| AC-14 | Migration | Base v1.4 migrée sans perte |
| AC-15 | Non-régression | Suite complète verte avant chaque tag de phase |

## 13. Feuille de route et lots

**Base (v1.4, déjà réalisée en tout ou partie)** : phases 0 à 8 (prototypes de risque, moteur, dictionnaire, interface, Internet, Wi-Fi, Bluetooth, sons et historique, tests et exécutables). Au début du travail, Antigravity relève l'état réel de chaque phase dans `ROADMAP.md` (fait, partiel, absent) à partir du code. **Il ne refait pas ce qui existe et fonctionne.**

| Lot | Phase | Contenu | Catégorie | Besoin particulier |
|---|---|---|---|---|
| E1 | 9 | Audit du code existant, état des phases 0 à 8, tests existants, mise en place de `ROADMAP.md` à jour | Critique | — |
| E1 | 10 | Nom « A à Z Gilous » (5 plateformes, icônes), **APK universel**, document de compatibilité Android | Critique | Redmi 14C : test par le propriétaire |
| E1 | 11 | **Wi-Fi local et QR code** (section 8 B) | Critique | 2 appareils pour le test réel |
| E1 | 12 | **Bot rapide** : index par signature, mesures avant et après | Critique | — |
| E2 | 13 | **Nouveau départage** (sections 2 et 2 bis), protocole, interface, bot | Essentielle | — |
| E2 | 14 | **Dictionnaire v2** : formes accentuées, tous les mots, définitions, licences, migration de la base | Essentielle | Validation licence (A19) |
| E2 | 15 | **Web sur GitHub Pages**, construction sans ressource externe, CI, audit hors ligne complet (Annexe C) | Essentielle | Dépôt GitHub public (ou offre adaptée) |
| V1 | 16 | **Identité sonore** : générateurs, sons, musiques, réglages | V1.0 | Écoute par le propriétaire |
| V1 | 17 | **Progression locale** : profil, XP, niveaux, succès, statistiques, défis, thèmes Royal Gold, Cyberpunk et Mystique, Collection, export JSON étendu | V1.0 | Valeurs A14 |
| V1 | 18 | Tests multiplateformes, non-régression, exécutables, documentation | V1.0 | Matériel (Bluetooth, iOS) |
| C | 19 | **Tournois hors ligne** | Évolution compétitive | — |
| C | 20 | **Rangs** et match de rang | Évolution compétitive | — |
| C | 21 | Cadres, titres, effets de victoire, thèmes Cosmos et Légendaire | Évolution compétitive | — |
| F | 22 | Signal anonyme facultatif, revanche en un clic, partage du résultat | Futur | Serveur, consentement (A17) |

**Lots et points de contrôle**

| Lot | Version à tester par le propriétaire |
|---|---|
| E1 | APK universel installé sur son téléphone, scan QR entre deux téléphones, bot rapide |
| E2 | Départage v2, liste complète avec définitions, version Web publiée |
| V1 | Version 1.0 complète : sons, progression, thèmes, défis |
| C | Tournois et rangs |

Un point de contrôle n'est **pas** un arrêt : à la fin d'un lot, Antigravity écrit un court rapport, prépare la version testable et **enchaîne sur le lot suivant**, sauf blocage ou décision réservée au propriétaire. Chaque phase se termine par ses tests verts, un commit, un tag Git `phase-N` et une mise à jour de `ROADMAP.md`.

## 14. Déploiement et publication

### Android : APK universel (correction C3)
- **Un seul APK** contenant toutes les architectures : `flutter build apk --release`, **sans** `--split-per-abi`. Les architectures à inclure sont celles prises en charge par la version de Flutter retenue (en pratique `arm64-v8a`, `armeabi-v7a` et `x86_64`). Le Redmi 14C est annoncé avec un processeur ARM 64 bits : à confirmer sur l'appareil.
- Le fichier AAB pour Google Play reste produit à part ; il n'est pas l'APK universel.
- **Version minimale d'Android** : la plus basse acceptée à la fois par la version de Flutter et par tous les paquets utilisés, relevée par Antigravity et justifiée dans `DECISIONS.md` (⚠ A16). L'objectif est de couvrir le plus de téléphones possible, jusqu'à Android 7.0 si les dépendances le permettent. **Aucune compatibilité totale n'est promise** : les limites sont listées dans `ANDROID_COMPATIBILITY.md` (version minimale, architectures, mémoire recommandée, téléphones dont le Bluetooth ne peut pas être hôte, taille de l'APK).
- **Procédure de génération et de test** (à écrire dans `ANDROID_COMPATIBILITY.md`) :
  1. Générer l'APK universel de release avec la clé de signature du propriétaire.
  2. Vérifier la présence des 3 architectures (liste des bibliothèques de l'archive) et la version minimale (`aapt2 dump badging` ou `apkanalyzer`).
  3. Vérifier la signature (`apksigner verify --print-certs`).
  4. Installer sur appareil (`adb install -r`) ; jouer une partie complète contre le bot **en mode avion**, un départage, une partie Wi-Fi avec QR code, l'écran de résultats avec la liste complète des mots.
  5. Tester au moins : un appareil d'entrée de gamme (Redmi 14C), un petit écran, un émulateur à 2 Go de mémoire à la version minimale d'Android.
  6. Noter taille de l'APK, mémoire utilisée et fluidité mesurée. **Aucun résultat n'est inscrit sans mesure.**
- **Optimisation** : peu d'animations simultanées, thèmes dessinés par le code, définitions chargées à la demande, effets sonores courts, aucune image volumineuse, option « Animations réduites ».
- **Signature** : une clé unique, créée et conservée par le propriétaire hors du dépôt. Sans la même clé, aucune mise à jour n'est possible sur les appareils où l'APK est déjà installé.
- Installer un APK hors du Play Store demande d'autoriser les sources inconnues et peut déclencher un avertissement de sécurité : à expliquer dans le README.

### Nom de l'application (correction C4)
Le nom affiché est « A à Z Gilous » dans :
- Android : libellé de l'application, titre de l'écran de démarrage ;
- iOS et macOS : nom d'affichage et nom de bundle affiché ;
- Windows : nom du produit et description du fichier, titre de la fenêtre ;
- Web : balise `title`, `manifest.json` (nom et nom court), métadonnées de partage ;
- icônes de toutes les plateformes (générées depuis une seule source), écran de démarrage, textes de l'application, README, documents de publication.
Les identifiants techniques ne changent pas. Un script de contrôle cherche les anciens libellés (« GILOUS » en capitales dans les textes affichés).

### Web : GitHub Pages (correction D)
- **Construction** : `flutter build web --release --base-href "/<dépôt>/" --no-web-resources-cdn`. L'option `--no-web-resources-cdn` embarque le moteur de rendu dans la construction au lieu de le charger depuis Internet : indispensable pour le jeu hors ligne et pour la version Web servie par un hôte Wi-Fi local sans Internet. Les polices sont embarquées. Le service worker met l'application en cache : après un premier chargement, le jeu se lance sans connexion.
- **Dépôt** : dépôt public (les dépôts privés exigent une offre payante de GitHub). Dans les réglages du dépôt, source de Pages : **GitHub Actions**.
- **Automatisation** : un workflow `.github/workflows/deploy-web.yml`, déclenché à chaque envoi sur la branche principale et à la demande : récupération du code, installation de Flutter (version fixée), `flutter pub get`, tests des paquets, construction Web comme ci-dessus, envoi de l'artefact Pages, déploiement. Permissions minimales (`pages: write`, `id-token: write`), versions des actions fixées, aucun secret.
- **Chemins et routage** : le dépôt est servi dans un sous-dossier (`https://<utilisateur>.github.io/<dépôt>/`), d'où le `--base-href`. Pages ne sait pas réécrire les adresses : on garde la **stratégie d'adresses avec `#`** de Flutter Web (liens d'invitation en `/#/join/<CODE>`), pas de chemins sans `#`.
- **HTTPS** : fourni automatiquement sur `github.io` ; il l'est aussi sur un domaine personnalisé une fois configuré.
- **Limites** : GitHub Pages sert uniquement des fichiers statiques. **Il n'héberge pas le serveur WebSocket Dart.** Le mode Internet exige un hébergement distinct (offre gratuite d'un hébergeur de conteneurs ou petit serveur), dont l'adresse est fournie à la construction. Conséquences : l'hébergeur gratuit peut mettre le serveur en veille (premier démarrage lent), sa disponibilité n'est pas garantie, et une panne n'affecte aucun mode hors ligne. La progression du Web est enregistrée dans le navigateur et n'est pas synchronisée avec le téléphone.

### Autres cibles (conservées)

| Cible | Livrable | Remarque |
|---|---|---|
| Android | AAB (Play Store) et APK universel | Compte développeur Google nécessaire pour publier |
| iOS | IPA | Compilation uniquement sur macOS : CI macOS (GitHub Actions ou Codemagic, minutes gratuites limitées) |
| macOS | Application signée et notarisée | Programme développeur Apple |
| Windows | Installateur MSIX ou EXE | Sans signature de code, avertissement de Windows |
| Serveur (facultatif) | Conteneur du serveur Dart | Hébergeur à offre gratuite ou petit serveur |

Limites de l'autonomie d'Antigravity : il ne peut pas tester le Bluetooth sans deux appareils physiques, ni compiler iOS et macOS sans machine macOS, ni écouter la musique, ni tester sur un Redmi 14C. Ces vérifications nécessiteront le propriétaire. Toute publication (stores, hébergement payant) exige son autorisation préalable.

## 14 bis. Mesurer le nombre de joueurs qui possèdent le jeu

**Ce que la technique permet.** Un jeu totalement hors ligne **ne peut pas** connaître le nombre exact d'installations sur tous les téléphones. Il faut choisir entre des chiffres partiels sans collecte et des chiffres plus complets avec un signal facultatif.

| Solution | Ce qu'elle donne | Limites | Décision |
|---|---|---|---|
| **Google Play Console** | Statistiques officielles d'installations, de désinstallations et d'appareils actifs, par version d'Android et par modèle, pour les installations faites **via Google Play** | Ne voit pas les APK partagés hors du Play Store. Libellés exacts des indicateurs à vérifier dans la console | **Solution principale, aucun code, aucune collecte** |
| Version Web (GitHub Pages) | Aucune statistique de visites fournie par défaut | Aucun comptage | Non comptée |
| **Signal anonyme facultatif** | Pour les APK partagés hors Play Store : une estimation en plus | Seulement pour les joueurs qui acceptent ; sous-estime le total ; exige un petit serveur | **Futur (A17)**, après la version 1.0 |
| SDK de statistiques tiers (par exemple Firebase) | Statistiques détaillées | Collecte difficile à contrôler, dépendance et poids, non conforme à « aucune collecte cachée » | **Rejeté** |

**Signal anonyme (si le propriétaire l'autorise).**
- Écran de consentement clair au premier lancement ou dans les Paramètres, **désactivé par défaut**, avec le contenu exact envoyé affiché.
- Contenu : un identifiant aléatoire généré par l'application, la version de l'application, la plateforme, la date. Aucun nom, aucune adresse, aucun identifiant publicitaire ou d'appareil, aucune adresse IP conservée par le serveur.
- Envoi en tâche de fond, avec un délai court, **sans jamais bloquer ni ralentir** le jeu ; échec silencieux et nouvelle tentative plus tard. Aucun envoi sans consentement.
- Définitions pour ne pas tout mélanger :
  - **installation** : un identifiant vu pour la première fois ;
  - **appareil actif** : un identifiant vu au moins une fois dans les 30 derniers jours ;
  - **joueur actif** : un appareil actif qui a terminé au moins un match dans les 30 derniers jours (un appareil n'est pas forcément une personne).
- Une réinstallation ou un effacement des données crée un nouvel identifiant : les chiffres sont des **estimations**, jamais des totaux exacts.
- La réglementation sur les données personnelles applicable (selon les pays de diffusion) est à vérifier avant la mise en service.

## 15. Coûts éventuels (ordres de grandeur, à vérifier)

| Poste | Estimation | Obligatoire ? |
|---|---|---|
| Compte Google Play | environ 25 $ une fois | Pour publier sur Google Play |
| Programme développeur Apple | environ 99 $ par an | Pour iOS et macOS |
| GitHub Pages | Gratuit pour un dépôt public | Pour la version Web |
| Nom de domaine | 10 à 15 $ par an | Non (l'adresse `github.io` suffit) |
| Serveur Internet (facultatif) | 0 à 7 $ par mois | Seulement pour le mode Internet |
| Serveur du signal anonyme | 0 $ avec une offre gratuite | Non, futur |
| Signature Windows | de 0 à plusieurs centaines de $ par an | Non, mais recommandé |
| Génération des sons (Python, numpy, ffmpeg) | Gratuit | Outils de développement |
| Antigravity | Gratuit avec quotas variables | Non |

Le développement sur Android, Windows et Web peut se faire à coût zéro. Les dépenses concernent la publication. Quand le quota d'Antigravity est épuisé, le travail reprend à la prochaine session grâce à `ROADMAP.md` ; aucune dépense n'est engagée pour contourner un quota sans autorisation.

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
| A6 | ~~Départage sans gagnant après 30 s~~ | **Résolu en v2.0** : la règle a été remplacée par le propriétaire (épreuves de 3 minutes répétées jusqu'à un gagnant, section 2). Les détails d'application sont en A13 |
| A7 | Soumission du mot | Un seul mot par manche, soumission unique et définitive, validité révélée en fin de manche. Fin de manche quand les deux ont validé ou à 3:00 |
| A8 | Accents, tirets, apostrophes, mots d'une lettre | Accents acceptés (comparaison sans accent), tirets et apostrophes exclus, mots d'une lettre acceptés s'ils sont au dictionnaire |
| A9 | Déconnexion définitive d'un joueur | Après 60 s hors ligne, la manche est perdue pour lui, puis le match est perdu après 2 manches manquées |
| A10 | Liste de tous les mots de fin de manche : tri et mots rares | Tri par points décroissants puis ordre alphabétique, choix de tri par longueur ou alphabétique. Aucune liste de fréquence : des formes rares du Wiktionnaire peuvent apparaître. `exclusions.txt` permet d'en retirer. Aucun effet sur le score ni sur la validité des mots des joueurs |
| A11 | Mode contre le bot : valeurs des 5 niveaux (longueur visée, erreurs de catégorie, délai de choix de lettre, chance et instant de trouvaille au départage) | Valeurs de la section 8 bis, provisoires. Elles ne modifient aucune règle de la section 2 |
| A12 | Lecture des éléments « B, C, F1, F3, F4 » cités dans la consigne du propriétaire | Le texte exact de ces éléments n'était pas dans les documents reçus. Lecture retenue d'après la numérotation de la première consigne : **B** = rangs, conservés en progression locale sans rétrogradation ; **C** = tournois, conservés hors ligne contre des bots ; **F1** = XP et **F3** = succès, conservés ; **F4** = missions quotidiennes, **supprimées**. F2 (niveaux), F5 (séries) et F6 (récompenses de progression) sont conservés car indissociables de F1 et F3. À confirmer ou corriger |
| A13 | Départage : détails non précisés par la consigne | Garde-fou de tirage (au moins 5 mots valides de 3 lettres ou plus), plusieurs tentatives avec limite de cadence de 1 par seconde, premier message reçu par l'arbitre gagnant, match « interrompu » si les deux joueurs sont absents plus de 60 s, arrêt pour inactivité complète après 3 épreuves. Aucune limite d'épreuves pour des joueurs actifs |
| A14 | Valeurs de progression : XP, niveaux, points de rang, seuils, conditions de déblocage, format des tournois | Valeurs de la section 8 ter, dans `progression_config.dart`, ajustables sans toucher au jeu |
| A15 | Priorité des tournois et des rangs | Placés après la version 1.0 (lot C) pour limiter la complexité. Le propriétaire peut les avancer |
| A16 | Version minimale d'Android et réduction automatique des animations | Version minimale la plus basse acceptée par Flutter et les paquets, justifiée en `DECISIONS.md`. « Animations réduites » activé automatiquement sur appareil à faible mémoire, désactivable |
| A17 | Signal anonyme de comptage des installations | Non développé avant autorisation. Statistiques de Google Play Console seules pour l'instant |
| A18 | Hébergeur du serveur Internet et budget | Offre gratuite d'un hébergeur de conteneurs pour commencer, remplacée si la veille du serveur gêne les joueurs. Choix et dépense à autoriser par le propriétaire |
| A19 | Licence du dictionnaire et des définitions (partage à l'identique) | Publier les fichiers dérivés sous la même licence que le Wiktionnaire, avec attribution. À faire confirmer avant publication |
| A20 | Dépôt GitHub public et clé de signature Android | GitHub Pages gratuit exige un dépôt public (le code serait visible). Clé de signature créée et conservée par le propriétaire. À confirmer |

## Annexe B — Instruction de développement autonome (à donner à Antigravity)

Tu développes le projet A à Z Gilous à partir de `CAHIER_DES_CHARGES.md`. Lis-le en entier une fois, puis travaille par lots (section 13). Au début de chaque session : lis `ROADMAP.md` et reprends là où tu t'étais arrêté. Si `ROADMAP.md` n'existe pas, crée-le avec la feuille de route des phases 0 à 22.

**Consignes de travail**
1. **Autonomie maximale** : analyse le projet, établis une feuille de route et exécute les tâches dans l'ordre, sans attendre ma validation à chaque étape.
2. **Travail par lots** : regroupe les tâches liées et réalise plusieurs fonctionnalités avant de me demander de vérifier.
3. **Économie de tokens** : pas de longues réflexions répétitives, d'explications inutiles, de recherches redondantes ni de confirmations superflues. Actions concrètes, réponses courtes. Ne relis pas un fichier entier si une recherche ciblée suffit. Rapport de fin de lot : 15 lignes maximum.
4. **Anticipation** : identifie les problèmes techniques, les dépendances et les tâches suivantes avant qu'ils ne bloquent le projet (par exemple, permissions iOS et Android, pare-feu Windows, limites du Bluetooth).
5. **Tests automatiques** : teste chaque fonctionnalité, corrige les erreurs détectées et vérifie que les anciennes fonctionnalités continuent de fonctionner (non-régression, section 12).
6. **Continuité** : tiens `ROADMAP.md` à jour (fait, en cours, prochaines étapes, tests en échec, blocages, actions à faire par moi). Il remplace tout autre fichier de suivi.
7. **Vérification espacée** : ne m'interromps pas pour des décisions techniques ordinaires. Prends seul les décisions réversibles et note-les en une phrase dans `DECISIONS.md`. Prépare des versions fonctionnelles et cohérentes avant de demander mon avis.
8. **Protection du projet** : initialise Git dès le début, fais un commit par tâche terminée (tests verts), un tag par phase, tiens un `.gitignore` correct, n'écris jamais de secret dans le dépôt. Si je fournis un dépôt distant (privé, ou public si GitHub Pages gratuit est utilisé, voir A20), pousse-y régulièrement.
9. **Limites** : demande mon autorisation **uniquement** pour (a) toute décision qui change les règles du jeu, (b) les dépenses, (c) les abonnements, (d) la publication payante, (e) les actions irréversibles (suppression de données, push forcé, etc.). Tout le reste : décide et continue.

**Règles complémentaires**
- Ne modifie jamais le règlement (section 2). Utilise les valeurs provisoires de l'Annexe A et signale-les dans `ROADMAP.md`.
- Ne déclare jamais une fonctionnalité terminée sans l'avoir testée. Si une tâche est bloquée, consigne le blocage dans `ROADMAP.md` et passe aux tâches réalisables.
- Si une ambiguïté du cahier des charges n'est pas couverte, choisis l'option la plus simple et la plus proche du règlement, note-la dans `DECISIONS.md`, et continue.
- Si une vérification exige du matériel que tu n'as pas (deux téléphones pour le Bluetooth, un Mac pour iOS), écris précisément dans `ROADMAP.md` ce que je dois faire pour la réaliser, puis passe à la suite.
- Livre une application réelle et fonctionnelle, pas une maquette : chaque écran doit être relié au moteur et, selon la phase, au réseau.
- Au plus tard à la fin de la phase 8 : exécutables, `README.md` (installation et utilisation) et liste des vérifications restant à ma charge.

**Règles complémentaires de la v2.0 (projet existant)**
10. **Lis le code existant avant toute modification.** Relève la structure, les dépendances, les tests et l'état réel de chaque phase ; exécute la suite de tests actuelle et note son résultat dans `ROADMAP.md`. Ne suppose rien.
11. **Modifications minimales et maîtrisées.** Ne remplace pas l'architecture existante. Ne réécris pas un module qui fonctionne. Tout remplacement est justifié en une phrase dans `DECISIONS.md`.
12. **Tests avant correction.** Pour chaque correction critique (QR code, rapidité du bot), écris d'abord un test qui échoue, puis corrige, puis vérifie qu'il passe.
13. **Non-régression.** Exécute la suite complète à la fin de chaque lot. Les parties locales, le Wi-Fi, le Bluetooth et le bot ne doivent jamais régresser.
14. **Git.** Une branche par lot, un commit par tâche terminée (tests verts) avec un message clair, un tag `phase-N` par phase.
15. **Roadmap vivante.** `ROADMAP.md` est mis à jour à chaque phase : fait, en cours, prochaines étapes, tests en échec, blocages, actions à faire par le propriétaire, mesures réelles.
16. **Aucun faux résultat.** Ne déclare jamais un test passé sans l'avoir exécuté. Un test non exécuté ou une vérification impossible est écrit « non exécuté » ou « non vérifié ».
17. **Hors ligne d'abord.** N'ajoute aucune dépendance réseau au jeu. Aucune ressource n'est chargée depuis Internet à l'exécution. Teste chaque mode en mode avion.
18. **Aucune technologie non prévue** sans justification dans `DECISIONS.md`.
19. **Récompenses sans effet sur le jeu.** Les thèmes et cosmétiques ne touchent jamais au moteur, au dictionnaire ni au bot.
20. **Rapports honnêtes.** Les tailles, durées et performances annoncées sont mesurées, jamais estimées.

## Annexe C — Audit hors ligne et impacts sur l'architecture existante

**Audit hors ligne de chaque fonctionnalité**

| Fonctionnalité | Internet requis ? | Comportement sans connexion |
|---|---|---|
| Contre le bot | Non | Complet |
| 2 joueurs sur le même appareil | Non | Complet |
| Wi-Fi local | Non (réseau local suffisant) | Complet, y compris sur un point d'accès créé par un téléphone |
| Bluetooth | Non | Complet selon la matrice de compatibilité |
| Internet (jouer à distance) | **Oui, par nature** | Message clair et accès direct aux autres modes |
| Gilous Arena (défis, tournois, rangs) | Non | Complet |
| Progression, statistiques, thèmes, succès | Non | Enregistrés localement |
| Liste des mots et définitions | Non | Fichiers embarqués |
| Sons et musiques | Non | Fichiers embarqués |
| Historique, export et import JSON | Non | Complet |
| Version Web | Première visite uniquement | Après le premier chargement, jeu hors ligne grâce au cache |
| Version Web servie par l'hôte local | Non | Construction sans ressource externe, sinon l'invité sans Internet n'aurait pas de page |
| Polices et images | Non | Embarquées ; aucun téléchargement à l'exécution |
| Signal anonyme (futur) | Facultatif | Désactivé par défaut, jamais bloquant |

**Impacts sur l'architecture existante**

| Élément existant | Modification | Risque |
|---|---|---|
| Serveur Wi-Fi local et QR code | Liaison à toutes les interfaces, sélection d'IP, QR sans `localhost`, repli manuel, détection de changement d'IP | Moyen : dépend des réseaux réels, tests sur appareils |
| Logique du bot | Index par signature, calcul hors du fil principal, suppression des délais artificiels | Faible |
| Départage du moteur | Remplacement de la règle, nouveaux messages de protocole | Moyen : touche le moteur et le réseau |
| Dictionnaire | Nouveau format, formes accentuées, définitions séparées, migration | Moyen : taille et licence |
| Base locale | Schéma étendu avec migration depuis la v1.4 | Moyen : perte de données si mal testée |
| Interface | Nouveaux écrans, thèmes par jetons, Collection, Arena | Faible à moyen |
| Audio | Nouveau module de lecture et assets générés | Faible |
| Construction Web | Options sans ressource externe, base d'adresse, CI | Faible |
| Construction Android | APK universel, signature, nom | Faible |
| Mode Internet | Devient facultatif ; aucune progression ne passe par lui | Faible |
