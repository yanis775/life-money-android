# LIFE MONEY • Rivage 3D

Projet de modélisation pour Unity 2022.3 avec le rendu intégré. Le jeu Android, ses interactions et ses sauvegardes restent dans Godot.

1. Décompresser le dossier et ouvrir la racine contenant Assets, Packages et ProjectSettings depuis Unity Hub.
2. Attendre la fin de l’import, puis choisir Life Money → Construire Rivage complet. Le générateur crée un nouveau dossier Assets/RivageWorld à chaque exécution, avec suffixe si nécessaire.
3. Ouvrir Ville.unity, Garage.unity ou Interieur.unity dans ce dossier. Le garage présente les 12 modèles de véhicules. L’intérieur présente une maison témoin. Pour changer de logement, remplacer son prefab par un autre LogementNNN.
4. Le menu Life Money → Creer le personnage construit le prefab du personnage en pose de repos.

Le fichier Assets/RivageData/Index.json associe les 93 plans du jour 1 à leurs portes dans la ville. Les intérieurs sont des décors séparés à leur propre échelle, comme dans le jeu. Les maillages sont regroupés par secteur et matériau. Les surfaces sont projetées à partir des positions 3D. Le ciel panoramique utilise Palermo Park. Les réglages de ciel, l’eau et le feuillage diffèrent du rendu Godot. Les passants, les cartes de feuillage détaillées, les effets de particules, les textes et la logique de jeu restent propres à l’APK.

Les fichiers GLB de l’archive Modeles-3D sont des aperçus indépendants à matériaux simples, sans les cartes PBR ni le ciel Unity. Le modèle du joueur est inclus dans le dossier du projet Unity.

Les données sont contrôlées pendant la compilation Android. Le générateur de scènes et les shaders Unity n’ont pas été exécutés dans l’éditeur Unity.
Textures de Poly Haven (CC0) et textures procédurales du projet. Les modèles et variantes de LIFE MONEY sont générés par les scripts du dépôt.
