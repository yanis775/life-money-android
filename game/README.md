# LIFE MONEY — De 500 € à millionnaire • v2.2 • VILLE & GRAPHISMES (projet source)
Jeu de simulation original en français, pour téléphone Android en paysage.
Le projet est construit en GDScript pour Godot 4.4.1. Il ne contient pas de musique, d'assets commerciaux, de publicité, d'achat intégré ni de compte.

## Jouer
- Deux joysticks multitouch : gauche pour se déplacer, droite pour orienter la caméra dans les deux axes. Pousser le joystick droit vers le haut lève le regard. La marche suit les virages sans relâcher le joystick gauche.
- À droite : Interagir, Voiture; approche les repères colorés.
- Le téléphone donne accès aux missions, à la bourse, aux propriétés, au garage, à la progression et aux paramètres.
- 33 points de travail, dont les 5 missions initiales : tondre 12 parcelles en marchant, assembler 4 pièces avec une jauge, laver une voiture, livrer un colis, déplacer 3 cartons.
- 12 voitures achetables et 4 lieux de rangement (conduite arcade, carburant individuel, coût d'entretien), 6 biens immobiliers, 3 sociétés boursières fictives.
- Les prix, les loyers, les vacances locatives et les dépenses peuvent faire varier le patrimoine. Les choix ne garantissent pas les gains. Économie fictive accélérée, non représentative des prix réels.
- Chaque journée dure 210 secondes réelles hors menus; on peut aussi dormir à la maison. Les loyers sont versés au changement de jour.
- Sauvegarde automatique locale des finances et de la progression (les missions inachevées et la position ne sont pas sauvegardées).

## Nouveau : collection automobile
- 12 modèles originaux de 60 à 1 000 ch. Les prix, la puissance, la vitesse réelle en jeu (43 à 137 km/h), l'accélération et les frais croissent ensemble.
- Une place de départ gratuite et trois garages achetables de 3, 4 et 6 places (14 au total). Les garages sont matérialisés dans la ville. Ils ouvrent de nouvelles places de stockage et ont un coût d'entretien.
- Chaque voiture conserve sa propre place, son carburant et sa position de stationnement. Le joueur peut marcher jusqu'à sa voiture, la conduire, la garer dans la ville ou utiliser le service de voiturier pour la ranger dans un garage possédé.
- Les véhicules restent dans la collection lors d'un nouvel achat, sauf si le joueur décide de les revendre. Les reventes rapportent 70 % du prix initial. Les garages et voitures sont comptés dans le patrimoine.
- Une sauvegarde de la v1 peut migrer vers v1.1 si l'application est mise à jour avec la même signature.
- Les modèles sont stylisés et la conduite est arcade, non une simulation automobile réaliste.

## Graphismes
- Ville originale procédurale de 300 × 300 m, bâtiments et routes, arbres, habitants statiques, véhicules et personnage modélisés avec des primitives.
- Matériaux PBR originaux : textures 512/1024 px générées de façon déterministe (albedo, normals, occlusion/roughness), briques, chaussée, enduit, bois, pavés, toits, herbe et tissu.
- Ciel atmosphérique stylisé avec dégradé et halo solaire, cycle jour/nuit et brume.
- Nuages procéduraux par échantillonnage de bruit 3D dans le shader de ciel (approximation volumétrique).
- Émetteurs GPU pour pluie et poussière; compatibilité et performances à confirmer.
- Flou caméra par reprojection de profondeur et de la matrice caméra précédente sur Vulkan Mobile; flou de vitesse radial en mode Compatibility. Pas de vecteurs de mouvement individuels pour chaque objet.
- Niveaux Économie, Équilibré, Élevé. Moteur Godot Mobile/Vulkan pour Android, GL Compatibility sur le Web et en repli; qualité Ultra avec une cible de 60 FPS, sans garantie de performances sur appareil réel.
- Ville, voitures et personnages originaux en géométrie procédurale plus détaillée; pas de scan photoréaliste, d'intérieurs complexes ou d'animations squelettiques. Le rendu ne prétend pas atteindre celui d'un jeu AAA.

## Compiler sans PC avec GitHub Actions
1. Télécharger l'archive LIFE_MONEY_Android_V1_1.zip. Ne pas l'extraire pour cette méthode.
2. Sur le dépôt GitHub, Code > Add file > Upload files. Envoyer **LIFE_MONEY_Android_V1_1.zip** à la racine et enregistrer (Commit changes).
3. Code > Add file > Create new file. Nom exact : **.github/workflows/build.yml**. Coller le contenu de tools/build.yml (également fourni dans le message).
4. Enregistrer. Dans Actions > Compiler LIFE MONEY Android > Run workflow > Run workflow.
5. Quand le workflow réussit (coche verte), ouvrir le résultat et télécharger LIFE-MONEY-APK dans Artifacts. Le téléchargement est un ZIP contenant LIFE_MONEY.apk.
6. Sur Android, ouvrir le ZIP avec Mes fichiers puis Extraire. Appuyer sur LIFE_MONEY.apk. Android peut demander l'autorisation Installer applis inconnues pour Mes fichiers. Ne l'autoriser que pour cet APK construit dans ton dépôt, puis désactiver l'autorisation.
La compilation utilise une APK de débogage signée, pas une version Google Play. Une clé de test est générée et mise en cache pour les mises à jour; si la clé change, il peut être nécessaire de désinstaller l'ancienne version, ce qui efface sa sauvegarde.
Les 3 anciens fichiers à la racine du dépôt ne sont pas utilisés par le workflow; les sources compilées viennent de l'archive.
Le Web a également un preset d'export; pas d'hébergement Web automatique pour le moment.

## État de validation
Les fichiers du projet, références et intégrité du ZIP ont été vérifiés. Godot n'était pas exécutable dans l'environnement de création; aucun résultat de compilation Android, de rendu graphique ou de test sur téléphone n'est garanti. Le workflow exécute l'import Godot, détecte les erreurs de scripts, exécute les contrôles du système automobile dans des données de test isolées et vérifie la signature de l'APK. Il peut aussi démarrer automatiquement lors de l'ajout du ZIP et du workflow au dépôt. En cas d'échec, ouvrir le journal du workflow et transmettre les erreurs pour correction.

## Génération des textures et contrôle
Avant ouverture dans Godot, lancer python3 tools/generate_textures.py (NumPy et Pillow). GitHub Actions le fait automatiquement et lance les contrôles de la collection, des commandes caméra et de la ville.
