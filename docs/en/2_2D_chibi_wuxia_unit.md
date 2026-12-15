[한국어](../2_2D_3등신_무협유닛.md) · English

# 2D Three-Heads-Tall (Chibi) Wuxia Unit — pixel art plotted in code with no image files

A three-heads-tall (chibi) swordsman in a white robe and conical bamboo hat is built with **zero image files**.
`pixel/sprite.gd` plots every pixel color for each frame, and `pixel/viewer.tscn` lays them out by direction × move and animates them.

![Battle moves](../../samples/2d/battle_slash_thrust_wave.gif)

![Idle and walk](../../samples/2d/idle_walk.gif)

![360° turn](../../samples/2d/turn_360.gif)

## Canvases and moves

| Group | Canvas size | Moves (frames) |
|---|---|---|
| Basic | 48×48 | idle 4, walk 6 |
| Battle | 96×64 | slash 6, thrust 5, sword-qi wave 6 |
| React | 96×64 | 3-hit combo (swish-swish-SLASH) 9, hit 4, victory 5 |
| Turnaround | 64×64 | 16-direction idle, 4 frames each |

- There are 4 directions: down (front) · up (back) · right · left (right mirrored).
- The character is always drawn in 48×48 coordinates. On larger canvases it is centered, and the extra space is used for effects and body movement.
- Each frame has its own display time (ms). Impact frames hold longer (hit-stop).

## Drawing order (one frame)

```
Read that frame's values from the pose table (hand position, sword angle, foot spread, body drop, lean, expression …)
  → plot parts: hair tail → feet → robe flaps → torso/sash → arms/sleeves → face → conical bamboo hat/veil → sword
  → shading (shade) → outline (outline)
  → whole-body motion: upper-body lean · squash/stretch · movement
  → build 3 layers: back effects / unit / front effects (+ afterimage, ground shadow)
```

### 1. Pose table (`pose_front`, `pose_side`)

- Per-frame values for each move are written as a table:
  - hand position, sword angle and length, free-hand position
  - foot lift and spread (`sp`, `fs`/`bs`), body drop (`b`)
  - hair sway (`sw`), effect name (`fx`), impact frame (`hit`)
  - body motion `ux`/`uy`, `lean`, `sy`, afterimage `ghost`
- The back view reuses the front-view poses mirrored horizontally. The left view mirrors the right-view art.

### 2. Part tools

- Polygon, ellipse and thick-line fills
- Part functions:
  - `robe_skirt`: robe flaps flaring downward with an ink-bled hem
  - `hat`: conical bamboo hat rib pattern, red band, topknot
  - `veil`: veil
  - `sword`: grip, guard and blade; when short, it reads as foreshortened
  - `sleeve`: stops 2 pixels short so the sleeve does not cover the hand
- Sleeves get an inner line drawn first, so the arm reads as separate from the torso.

### 3. Shading and outline

- **Shading (`shade`)**: assuming light from the upper left, the edge pixel is colored according to the color ramp (`RAMP`).
  - If the right or bottom neighbor is empty, one step darker; if the left or top neighbor is empty, one step lighter.
- **Outline (`outline`)**: a purplish ink color (25,21,41) is used instead of pure black.

### 4. Expression stamps

- The face is a small stamp drawn as rows of characters (`FACE_FRONT`, `FACE_SIDE`).
- It is picked automatically by move:
  - impact and lunge frames: battle cry
  - qi-charging frames: focus
  - hit: pain
  - victory: smile

### 5. Whole-body motion (`_unit`)

- The finished unit image is stamped once more with a transform (reverse mapping, so there are no holes):
  - **Lean**: everything above the waist is shifted as one block, and only the 3 rows just above the waist are shifted gradually so they stay connected.
    - At first every row was shifted by a different amount, but the conical bamboo hat and face got skewed into parallelograms, so this was changed.
  - **Squash/stretch**: compresses or stretches vertically, anchored at the feet.
  - **Movement**: slides or jumps within the canvas.
- Afterimage: the previous frame's unit is stamped on the back layer in semi-transparent ink.
- Ground shadow: stays on the ground and shrinks when the unit jumps.

### 6. Effect layers

- Effects are also plotted as pixels but kept on separate layers from the unit, so a game can use the unit sheet and effect sheets separately.
- Slashes and rings that wrap around the body are split by height: above the shoulders goes on the back layer, below goes on the front layer, so they wrap around the body.
- Effects move along with the body's displacement. The sword-tip glint is plotted at the tilted sword-tip position.
- Types:
  - Crescent slash: ink outline + white core + blue edge
  - Four-pointed stars and sparks, rings, speed lines, dust
  - Qi-charge sparkles, flying sword-qi wave, ink splatter, burst
- Effect placement is defined separately per direction (`_fx_front` / `_fx_back` / `_fx_side`).
  - Front hit: bursts from the center of the chest and radiates in all directions.
  - Back hit: shows through from the back layer beyond the body.

### 7. 16-direction turnaround (`draw_turn`)

- Each part has an angle around the body (face 0°, right hand −90°, left hand +90°, hair tail 180°).
  - When the body turns by deg, screen x = radius · sin(deg+φ) and depth = cos(deg+φ).
  - Parts are plotted in depth order.
- Head: for each head pixel, it computes whether the point is on the face side or the back of the head, splitting skin from hair.
- Sword: the direction angled down, outward and forward is projected onto the screen.

## Running

- Viewer: `Godot_v4.7.2 --path . res://pixel/viewer.tscn`
  - Keys:
    - Tab: switch page (basic / battle / react / layers)
    - B / U / F: toggle back effect / unit / front effect layers
    - G: grid · Space: pause · ←→: step one frame · +/-: speed
- To save frames: `... res://pixel/viewer.tscn -- --page=battle --shot=<폴더> --frames=40`
  - `--page` is one of basic / battle / react / layers.
  - Saves pngs at 1/15 s intervals and then closes.
  - To join them into a GIF: `python tools/make_gif.py <폴더> out.gif 67 96`
- Running the viewer regenerates the sheets (`pixel/swordsman_*.png`).
- 16-direction sheet: `Godot_v4.7.2 --headless --path . --script res://pixel/turn.gd` → `pixel/swordsman_turn16.png`

## Sheets (`pixel/`)

| File | Layout |
|---|---|
| `swordsman_basic.png` | rows = directions, cells = idle 4 + walk 6 (48×48) |
| `swordsman_battle.png` | rows = move × direction, cells = frames (96×64) |
| `swordsman_battle_back.png`, `swordsman_battle_unit.png`, `swordsman_battle_front.png` | per-layer sheets with the same layout as above |
| `swordsman_react.png` | combo, hit, victory × direction (96×64) |
| `swordsman_turn16.png` | rows = 16 directions (from 0° in 22.5° steps), cells = idle 4 (64×64) |

## Samples (`samples/2d`)

| File | Contents |
|---|---|
| `idle_walk.gif` | idle and walk, at 1× and 2× actual size |
| `fx_layers.gif` | layers shown separately |
| `battle_slash_thrust_wave.gif` | slash, thrust, sword-qi wave in 4 directions |
| `combo_hurt_win.gif` | 3-hit combo, hit, victory in 4 directions |
| `idle_16dir.gif` | 16-direction idle |
| `turn_360.gif` | 360° turn |

## Feedback received and fixes along the way

1. Fixed the clumped front slash, the back-view hands and the side walk. The side walk was extended to 6 frames. Battle moves were made separately on an enlarged canvas (96×64).
2. Effects were plotted separately and laid out in layers (back / unit / front).
3. Made the unit itself move dynamically:
   - lean, squash, movement, afterimage
   - hair and ribbon sway
   - slashes wrapping around the body
4. Applied lessons from reviewing other pixel-art units:
   - shading steps, purplish outline, sleeve inner line
   - expressions, ground shadow
   - hit and victory
5. "The slash looks twisted", "spread the legs too for balance" → changed the lean to a block shift. Spread the legs in a low stance and made the trouser legs visible.
6. "Sword position on victory" → raised the sword high beside the conical bamboo hat.
7. "Front and back hits look like they come from the side" → changed the burst position and knockback direction per direction.
8. Added the 3-hit combo (swish-swish-SLASH). Hits 1 and 2 are cut short, and hit 3 holds long.
9. Added 16-direction idle.

## Remaining limitations

- At 1–2× size, the face under the conical bamboo hat is small, so expressions are weak.
- 16-direction art:
  - On the rear diagonals, the hair tail covers the arm.
  - In pure side view, the two feet overlap.
  - It is rougher than the hand-tuned 4-direction art.
- With a strong lean, the silhouette looks slightly broken in the 3 rows around the waist.
