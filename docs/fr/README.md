[한국어](../../README.md) · Français

# Test de mouvements wuxia

Ce travail teste deux manières de créer des unités de style wuxia. Godot 4.7.2.

| | Épéiste wuxia 2.5D | Unité wuxia 2D chibi (trois têtes de haut) |
|---|---|---|
| Méthode | Marionnette de papier : une illustration en pied au lavis découpée en morceaux fixés sur un squelette 3D | Pixel art sans fichier image : le code peint directement la couleur de chaque pixel |
| Source des images | 3 illustrations en pied générées avec NovelAI (profil, face, dos) | Aucune (tout est en code) |
| Mouvement | Poses clés des articulations 3D + mouvement secondaire | Table de poses par image + inclinaison, accroupissement et déplacement du corps entier |
| Effets | Effets 3D + post-traitement au lavis | Effets peints pixel par pixel, calques arrière/avant |
| Document | [1_2.5D_wuxia_swordsman.md](1_2.5D_wuxia_swordsman.md) | [2_2D_chibi_wuxia_unit.md](2_2D_chibi_wuxia_unit.md) |

![2.5D](../../samples/2.5d/side_moves_1.gif)

![Vue de face](../../samples/2.5d/front_view.gif)

![2D](../../samples/2d/combo_hurt_win.gif)

![Rotation à 360°](../../samples/2d/turn_360.gif)

![Attente et marche](../../samples/2d/idle_walk.gif)

## Dossiers

```
main.tscn / main.gd   scène 2.5D : caméra, décor, effets, post-traitement au lavis
hero.gd               squelette 3D et mouvements du 2.5D
cutout.gd             fixe les morceaux d'illustration 2.5D sur le squelette
parts/                morceaux d'illustration 2.5D (profil · front · back) + parts.json
shaders/              ciel, contour à l'encre, post-traitement au lavis
source_art/           originaux NovelAI (fond supprimé) · images de référence utilisées pour générer face et dos
pixel/                pixel art 2D : sprite.gd (dessin) · viewer (visionneuse) · turn.gd (16 directions) · planches png
tools/                scripts de génération d'images, de découpage et de création de GIF
samples/2.5d, 2d      GIF de résultats et planches récapitulatives
docs/                 explication des méthodes
```

## Voir tout de suite

```bash
# 2.5D (touches 1~5, point de vue : -- --dir=side|down|up)
Godot_v4.7.2 --path .
# Visionneuse pixel art 2D (Tab pour basculer de base/combat/réaction/calques)
Godot_v4.7.2 --path . res://pixel/viewer.tscn
```
