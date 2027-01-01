# LIFE MONEY — De 500 € à millionnaire

Jeu Android 3D original en français, développé avec Godot 4.4.1.
La version 1.1 contient 5 activités rémunérées, 12 voitures, 4 espaces de stationnement dont 3 garages achetables, de l'immobilier, des actions fictives, une sauvegarde et des options graphiques.

Les sources Godot se trouvent dans `game/`. Le workflow GitHub Actions compile une APK de test Android arm64, exécute les vérifications du système automobile et publie le résultat dans les artefacts du workflow. Des essais réels sur téléphone restent nécessaires.

## Compilation
Ouvrir Actions > Compiler LIFE MONEY Android > Run workflow si la compilation ne se lance pas automatiquement. Une fois la compilation réussie, télécharger l'artefact LIFE-MONEY-APK, extraire le ZIP puis installer LIFE_MONEY.apk.
Pour les détails du jeu, lire [la documentation du projet](game/README.md).
