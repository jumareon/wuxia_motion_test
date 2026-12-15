[한국어](../../README.md) · English

# Wuxia Motion Test

This project tests two different ways of building wuxia-style units. Godot 4.7.2.

| | 2.5D wuxia swordsman | 2D three-heads-tall (chibi) wuxia unit |
|---|---|---|
| Approach | A paper cutout puppet: an ink-wash standing portrait cut into pieces and attached to a 3D skeleton | Pixel art with every pixel color plotted directly in code, no image files |
| Art source | 3 standing portraits made with NovelAI (side, front, back) | None (all code) |
| Motion | 3D joint key poses + secondary motion | Per-frame pose table + whole-body lean, squash and movement |
| Effects | 3D effects + ink-wash post-processing | Pixel-plotted effects on back/front layers |
| Docs | [1_2.5D_wuxia_swordsman.md](1_2.5D_wuxia_swordsman.md) | [2_2D_chibi_wuxia_unit.md](2_2D_chibi_wuxia_unit.md) |

![2.5D](../../samples/2.5d/side_moves_1.gif)

![Front view](../../samples/2.5d/front_view.gif)

![2D](../../samples/2d/combo_hurt_win.gif)

![360° turn](../../samples/2d/turn_360.gif)

![Idle and walk](../../samples/2d/idle_walk.gif)

## Folders

```
main.tscn / main.gd   2.5D scene: camera, background, effects, ink-wash post-processing
hero.gd               2.5D 3D skeleton and moves
cutout.gd             2.5D: attaches the art pieces to the skeleton
parts/                2.5D art pieces (side · front · back) + parts.json
shaders/              sky, ink outline, ink-wash post-processing
source_art/           original NovelAI standing portraits (background removed) · reference images used to generate front/back
pixel/                2D pixel art: sprite.gd (drawing) · viewer (viewing) · turn.gd (16 directions) · sheet pngs
tools/                scripts for generating art, cutting pieces and making GIFs
samples/2.5d, 2d      result GIFs and summary images
docs/                 write-ups of each approach
```

## Quick look

```bash
# 2.5D (keys 1–5, view: -- --dir=side|down|up)
Godot_v4.7.2 --path .
# 2D pixel viewer (Tab cycles basic/battle/react/layers)
Godot_v4.7.2 --path . res://pixel/viewer.tscn
```
