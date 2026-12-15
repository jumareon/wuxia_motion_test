[한국어](../2_2D_3등신_무협유닛.md) · Français

# Unité wuxia 2D chibi — du pixel art peint par le code, sans fichier image

Un épéiste chibi de trois têtes de haut, en robe blanche et coiffé d'un chapeau conique en bambou, créé avec **zéro fichier image**.
`pixel/sprite.gd` peint directement la couleur de chaque pixel à chaque image, et `pixel/viewer.tscn` les dispose par direction × mouvement pour les animer.

![Mouvements de combat](../../samples/2d/battle_slash_thrust_wave.gif)

![Attente et marche](../../samples/2d/idle_walk.gif)

![Rotation à 360°](../../samples/2d/turn_360.gif)

## Canevas et mouvements

| Groupe | Taille du canevas | Mouvements (nombre d'images) |
|---|---|---|
| Base | 48×48 | Attente 4, marche 6 |
| Combat | 96×64 | Taille 6, estoc 5, onde de qi d'épée 6 |
| Réaction | 96×64 | Combo de 3 coups (fiou, fiou, SHLAK !) 9, coup reçu 4, victoire 5 |
| Rotation | 64×64 | Attente sur 16 directions, 4 images chacune |

- Il y a 4 directions : bas (face) · haut (dos) · droite · gauche (la droite retournée).
- Le personnage est toujours dessiné en coordonnées 48×48. Sur les grands canevas, il est centré et l'espace restant sert aux effets et aux déplacements du corps.
- Chaque image a sa propre durée d'affichage (ms). Les images d'impact s'arrêtent plus longtemps (hit-stop).

## Ordre de dessin (une image)

```
Lire dans la table de poses les valeurs de l'image (position de la main, angle de l'épée, écart des pieds, abaissement du corps, inclinaison, expression …)
  → Peindre les parties : natte → pieds → pans → torse et ceinture → bras et manches → visage → chapeau conique et voile → épée
  → Ombrage (shade) → contour (outline)
  → Mouvement du corps entier : inclinaison du buste · accroupissement/étirement · déplacement
  → Créer 3 calques : effets arrière / unité / effets avant (+ image rémanente, ombre au sol)
```

### 1. Table de poses (`pose_front`, `pose_side`)

- Pour chaque mouvement, les valeurs de chaque image sont notées dans un tableau :
  - Position de la main, angle et longueur de l'épée, position de la main libre
  - Levée et écart des pieds (`sp`, `fs`/`bs`), abaissement du corps (`b`)
  - Mouvement des cheveux (`sw`), nom de l'effet (`fx`), image d'impact (`hit`)
  - Mouvement du corps `ux`/`uy`, `lean`, `sy`, image rémanente `ghost`
- La vue de dos réutilise la pose de face retournée horizontalement. La gauche retourne le dessin de la droite.

### 2. Outils pour les parties

- Remplissage de polygones, d'ellipses et de traits épais
- Fonctions par partie :
  - `robe_skirt` : pans qui s'évasent vers le bas, ourlet aux bavures d'encre
  - `hat` : motif des lattes du chapeau conique, bande rouge, chignon
  - `veil` : voile
  - `sword` : poignée, garde et lame ; vue en perspective quand elle est courte
  - `sleeve` : la manche s'arrête 2 pixels avant pour ne pas couvrir la main
- Les manches sont d'abord cernées d'une ligne intérieure, ce qui détache le bras du torse.

### 3. Ombrage et contour

- **Ombrage (`shade`)** : on considère que la lumière vient d'en haut à gauche, et le bord d'un pixel est peint selon la table de tons (`RAMP`).
  - Si le côté droit ou bas est vide, un ton plus sombre ; si le côté gauche ou haut est vide, un ton plus clair.
- **Contour (`outline`)** : au lieu du noir pur, on utilise un noir d'encre violacé (25,21,41).

### 4. Tampons d'expression

- Le visage est apposé à l'aide de petits tampons dessinés en lignes de caractères (`FACE_FRONT`, `FACE_SIDE`).
- Le choix se fait automatiquement selon le mouvement :
  - Image d'impact ou de frappe : cri de kiai
  - Image de concentration du qi : concentration
  - Coup reçu : douleur
  - Victoire : sourire

### 5. Mouvement du corps entier (`_unit`)

- L'image de l'unité terminée est recopiée une seconde fois avec un décalage (par échantillonnage inverse, donc sans trous) :
  - **Inclinaison** : tout ce qui est au-dessus de la taille est décalé d'un bloc, et seules les 3 lignes juste au-dessus de la taille sont décalées progressivement pour assurer la continuité.
    - Au départ, chaque ligne était décalée différemment, mais le chapeau et le visage se déformaient en parallélogramme, d'où ce changement.
  - **Accroupissement et étirement** : compression ou étirement vertical en prenant les pieds pour référence.
  - **Déplacement** : glisse ou saute à l'intérieur du canevas.
- Image rémanente : l'unité de l'image précédente est apposée sur le calque arrière en encre semi-transparente.
- Ombre au sol : elle reste au sol et rétrécit quand le personnage saute.

### 6. Calques d'effets

- Les effets sont eux aussi peints pixel par pixel, mais sur des calques distincts de l'unité. En jeu, la planche de l'unité et celle des effets peuvent donc être utilisées séparément.
- Les entailles et anneaux qui entourent le corps sont répartis selon la hauteur : au-dessus de l'épaule sur le calque arrière, en dessous sur le calque avant, de sorte qu'ils semblent s'enrouler autour du corps.
- Les effets se déplacent autant que le corps. L'éclat de la pointe de l'épée est apposé à la position de la pointe inclinée.
- Types :
  - Entaille en croissant : contour d'encre + intérieur blanc + bord bleuté
  - Étoile à quatre branches et étincelles, anneaux, lignes de vitesse, poussière
  - Scintillements de concentration du qi, onde de qi d'épée projetée, éclaboussures d'encre, explosions
- L'emplacement des effets est défini séparément pour chaque direction (`_fx_front` / `_fx_back` / `_fx_side`).
  - Coup reçu de face : éclate au centre de la poitrine et rayonne dans toutes les directions.
  - Coup reçu de dos : transparaît depuis le calque arrière, derrière le corps.

### 7. Rotation sur 16 directions (`draw_turn`)

- Chaque partie a un angle autour du corps (visage 0°, main droite −90°, main gauche +90°, natte 180°).
  - Si le corps tourne de deg, x à l'écran = rayon · sin(deg+φ) et profondeur = cos(deg+φ).
  - Les parties sont peintes dans l'ordre de profondeur.
- Tête : pour chaque pixel de la tête, on calcule s'il est du côté du visage ou de la nuque, pour répartir peau et cheveux.
- Épée : sa direction, écartée vers le bas, l'extérieur et l'avant, est projetée à l'écran.

## Exécution

- Visionneuse : `Godot_v4.7.2 --path . res://pixel/viewer.tscn`
  - Touches :
    - Tab : changer de page (base / combat / réaction / calques)
    - B / U / F : afficher/masquer les calques effets arrière / unité / effets avant
    - G : grille · Space : pause · ←→ : image par image · +/- : vitesse
- Enregistrer la scène : `... res://pixel/viewer.tscn -- --page=battle --shot=<dossier> --frames=40`
  - `--page` vaut basic / battle / react / layers.
  - Enregistre des png à intervalles de 1/15 s puis se ferme.
  - Assembler en GIF : `python tools/make_gif.py <dossier> out.gif 67 96`
- Lancer la visionneuse régénère les planches (`pixel/swordsman_*.png`).
- Planche 16 directions : `Godot_v4.7.2 --headless --path . --script res://pixel/turn.gd` → `pixel/swordsman_turn16.png`

## Planches (`pixel/`)

| Fichier | Disposition |
|---|---|
| `swordsman_basic.png` | Ligne = direction, case = attente 4 + marche 6 (48×48) |
| `swordsman_battle.png` | Ligne = mouvement × direction, case = image (96×64) |
| `swordsman_battle_back.png`, `swordsman_battle_unit.png`, `swordsman_battle_front.png` | Planches par calque, même disposition |
| `swordsman_react.png` | Combo, coup reçu et victoire × direction (96×64) |
| `swordsman_turn16.png` | Ligne = 16 directions (à partir de 0°, par pas de 22.5°), case = attente 4 (64×64) |

## Exemples (`samples/2d`)

| Fichier | Contenu |
|---|---|
| `idle_walk.gif` | Attente et marche, taille réelle ×1 et ×2 |
| `fx_layers.gif` | Calques affichés séparément |
| `battle_slash_thrust_wave.gif` | Taille, estoc et onde de qi d'épée sur 4 directions |
| `combo_hurt_win.gif` | Combo de 3 coups, coup reçu et victoire sur 4 directions |
| `idle_16dir.gif` | Attente sur 16 directions |
| `turn_360.gif` | Rotation à 360° |

## Retours reçus et corrections au fil du travail

1. Corrigé l'empâtement de la taille de face, la main en vue de dos et la marche de profil. La marche de profil passe à 6 images. Les mouvements de combat ont été créés à part sur un canevas agrandi (96×64).
2. Les effets ont été peints séparément et répartis en calques (arrière / unité / avant).
3. L'unité elle-même a été rendue dynamique :
   - Inclinaison, accroupissement, déplacement, image rémanente
   - Mouvement des cheveux et des rubans
   - Entailles qui entourent le corps
4. Intégration des leçons tirées de l'examen d'autres unités en pixel art :
   - Tons d'ombrage, contour violacé, ligne intérieure des manches
   - Expressions, ombre au sol
   - Coup reçu et victoire
5. « La taille paraît tordue », « écarte aussi les jambes pour l'équilibre » → l'inclinaison est passée à un décalage en bloc. En posture basse, les jambes s'écartent et l'entrejambe du pantalon est visible.
6. « Position de l'épée à la victoire » → l'épée est dressée haut à côté du chapeau conique.
7. « Les coups reçus de face et de dos semblent venir du côté » → le point d'impact et la direction du recul ont été modifiés selon la direction.
8. Ajout du combo de 3 coups (fiou, fiou, SHLAK !). Les coups 1 et 2 sont brefs, le coup 3 marque un long arrêt.
9. Ajout de l'attente sur 16 directions.

## Limites restantes

- En taille ×1–×2, le visage sous le chapeau conique est petit et l'expression peu lisible.
- Dessins sur 16 directions :
  - Sur les diagonales arrière, la natte masque le bras.
  - En profil strict, les deux pieds se chevauchent.
  - Ils sont plus grossiers que les dessins sur 4 directions retouchés à la main.
- Quand le corps s'incline beaucoup, le contour semble un peu coupé sur les 3 lignes proches de la taille.
