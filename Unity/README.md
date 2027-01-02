# LIFE MONEY • Rivage 3.2

Projet Android en paysage dans le sous-dossier Unity, branche unity-android, scène Assets/Rivage.unity. Éditeur sélectionné 2022.3.62f3. L’identifiant com.rivage.lifemoney.unitytest conserve la configuration Unity Cloud existante. Utiliser une signature de développement et désactiver les app bundles pour obtenir un APK. Le jeu ouvre la carrière à 500 €. La sauvegarde Unity est séparée de Godot. Les missions en cours ne sont pas sauvegardées.

Déplacement à gauche, caméra à droite. Toucher la carte pour placer une destination. Le téléphone regroupe travail, placements, collection, garages, réseau et options. À la maison, se reposer passe au lendemain. Le temps est suspendu dans les menus.

Les modèles exportés de la ville, des voitures et des logements sont dans Assets/Resources/RivageData. Les logements se chargent à l’entrée. Leurs volumes de collision sont reconstruits depuis les formes du décor. Les contrôles Python vérifient les ressources, Roslyn vérifie la syntaxe sans lancer Unity. Ils ne valident ni la compilation Unity ni le rendu Android.

Adaptations : assemblage tactile en deux pressions, animations par déformation des sommets, éclairage et météo simplifiés. Le rendu adaptatif vise 720p à la hauteur native, UHD en option. La résolution et le débit réels dépendent de l’écran et du GPU. Pas de garantie de 60 images/s. La version Godot reste disponible sur main.

## Rendu Android 3.2.0
Le profil initial Équilibré limite la distance des brins et le nombre de points lumineux. Téléphone > Réglages > Élevé active la sonde de réflexion, les ombres de contact calculées à partir de la profondeur et la diffusion de la lumière autour du soleil. Les vitres simulent une profondeur par décalage selon le point de vue. Les mouvements du joueur utilisent un squelette procédural à 13 os. Les autres personnages conservent une animation de sommets. Les roues utilisent les pièces des douze modèles exportés. La densité d’herbe est limitée près de la caméra.

Sources des surfaces CC0 Poly Haven : leafy_grass, red_brick, concrete_wall_004, white_rough_plaster, clay_roof_tiles, bark_brown_01. Import via .github/workflows/rivage-materials.yml. La texture couleur du gazon est en 4096 × 4096, les 17 autres cartes de ces six matériaux sont en 2048 × 2048. La résolution du rendu est indépendante de cette définition. L’export Android cible ASTC 6×6. Ces effets sont à valider sur téléphone, y compris les performances et la stabilité au lancement.
