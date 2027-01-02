# LIFE MONEY • Rivage 3.5

Projet Android en paysage dans le sous-dossier Unity, branche unity-android, scène Assets/Rivage.unity. Éditeur sélectionné 2022.3.62f3. L’identifiant com.rivage.lifemoney.unitytest conserve la configuration Unity Cloud existante. Utiliser une signature de développement et désactiver les app bundles pour obtenir un APK. Le jeu ouvre la carrière à 500 €. La sauvegarde Unity est séparée de Godot. Les missions en cours ne sont pas sauvegardées.

Déplacement à gauche, caméra à droite. Toucher la carte pour placer une destination. Le téléphone regroupe travail, placements, collection, garages, réseau et options. À la maison, se reposer passe au lendemain. Le temps est suspendu dans les menus.

Les modèles exportés de la ville, des voitures et des logements sont dans Assets/Resources/RivageData. Les logements se chargent à l’entrée. Leurs volumes de collision sont reconstruits depuis les formes du décor. Les contrôles Python vérifient les ressources, Roslyn vérifie la syntaxe sans lancer Unity. Ils ne valident ni la compilation Unity ni le rendu Android.

Adaptations : assemblage tactile en deux pressions, animations par déformation des sommets, éclairage et météo simplifiés. Le rendu adaptatif vise 720p à la hauteur native, UHD en option. La résolution et le débit réels dépendent de l’écran et du GPU. Pas de garantie de 60 images/s. La version Godot reste disponible sur main.

## Rendu Android 3.5.0
Le profil initial Équilibré limite la distance des brins et le nombre de points lumineux. Téléphone > Réglages > Élevé active la sonde de réflexion, les ombres de contact calculées à partir de la profondeur et la diffusion de la lumière autour du soleil. Les vitres simulent une profondeur par décalage selon le point de vue. Les mouvements du joueur utilisent un squelette procédural à 13 os. Les autres personnages conservent une animation de sommets. Les roues utilisent les pièces des douze modèles exportés. La vue maximale porte à 480 m, avec brume à partir de 142 m. Le réglage Courte rétablit une portée de 58 à 102 m. Les trois couches de gazon fixes disparaissent progressivement à 24, 46 et 80 m en Élevé, à 70 % de ces distances en Équilibré et à 40 % en vue courte. Économie conserve le sol texturé seul. La caméra filtre les parcelles de 8 m avant envoi au GPU. Les fenêtres reçoivent des appuis et linteaux. Le tissu suit le squelette en coordonnées de repos. Le ciel simule la profondeur des nuages par échantillonnage décalé dans la direction du soleil.

Sources des surfaces CC0 Poly Haven : leafy_grass, red_brick, concrete_wall_004, white_rough_plaster, clay_roof_tiles, bark_brown_01. Import via .github/workflows/rivage-materials.yml. La texture couleur du gazon est en 4096 × 4096, les 17 autres cartes de ces six matériaux sont en 2048 × 2048. La résolution du rendu est indépendante de cette définition. L’export Android cible ASTC 6×6. Ces effets sont à valider sur téléphone, y compris les performances et la stabilité au lancement.

## Ultra 120
Dans Téléphone > Réglages, Ultra 120 choisit 120 i/s, Ultra, la vue maximale, la résolution adaptative et coupe le flou. La sélection manuelle de 120 i/s conserve les autres réglages. UHD fixe plafonne la largeur à 3840 pixels en conservant le format de l’écran. Le profil Ultra utilise un tampon HDR interne si disponible, une compression des hautes lumières, un filtre de contours, des ombres de contact à deux échelles, des reflets 256 px et, en vue maximale, des ombres à 90 m et des brins à 100 m. La fréquence demandée et les images mesurées sont distinctes.

Après installation, contrôler le compteur en extérieur, puis à proximité des arbres et de nuit. Fermer et rouvrir le jeu pour vérifier la restauration des boutons sélectionnés. En cas de chauffe, repasser à 60 i/s sans changer la qualité. Aucun objectif de débit n’est garanti.

## Détails de la version 3.5

Les profils Élevé et Ultra ajoutent des rameaux animés par secteurs de 32 m. Chaque feuille est dessinée dans une texture de rameau générée au démarrage. Les volumes existants portent les ombres des arbres. Un masque de contact de 1200 × 1200 couvre le sol de la ville. Les vitrages simulent des pièces éclairées. Le modèle humain existant reçoit des détails de vêtement, de peau et de cheveux et des mouvements de repos. Les variations de teinte des façades et du toit dépendent de la position. La peinture des véhicules varie avec l’angle de vue et la pluie. Le ciel de nuit ajoute lune et étoiles. En Ultra les nuages combinent trois couches.

Pour comparer sur téléphone, observer un même arbre en Équilibré puis en Ultra. Vérifier les ombres au sol à pied et en voiture, les reflets en tournant la caméra, le personnage à l’arrêt et les fenêtres la nuit. Les vérifications GitHub ne rendent aucune image.
