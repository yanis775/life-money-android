# Rivage • personnage 3D

Projet pour Unity 2022.3 avec le moteur de rendu intégré. Dans Unity Hub, ouvrir le dossier contenant Assets et ProjectSettings. Après import, choisir Life Money → Creer le personnage. Le script construit le maillage, recalcule les normales et enregistre Rivage.prefab dans Assets. Glisser ce prefab dans une scène éclairée.

Modèle statique en pose de repos. Les animations et les effets Android restent dans le jeu Godot. Le fichier Rivage.bytes est produit à partir du même maillage que player.glb par le script de compilation. La première coordonnée UV identifie les membres, la seconde paire distingue peau et vêtements.
