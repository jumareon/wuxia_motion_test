[한국어](../../README.md) · Español

# Prueba de movimiento wuxia

Este trabajo pone a prueba dos formas de crear unidades de estilo wuxia. Godot 4.7.2.

| | Espadachín wuxia 2.5D | Unidad wuxia 2D chibi (tres cabezas de alto) |
|---|---|---|
| Método | Marioneta de papel: una ilustración de cuerpo entero a la aguada se recorta en piezas que se pegan a un esqueleto 3D | Pixel art sin archivos de imagen: el código pinta directamente el color de cada píxel |
| Origen del arte | 3 ilustraciones de cuerpo entero generadas con NovelAI (perfil, frente, espalda) | Ninguno (todo es código) |
| Movimiento | Poses clave de articulaciones 3D + movimiento secundario | Tabla de poses por fotograma + inclinación, agachado y desplazamiento de todo el cuerpo |
| Efectos | Efectos 3D + posprocesado a la aguada | Efectos pintados píxel a píxel, capas trasera/delantera |
| Documento | [1_2.5D_wuxia_swordsman.md](1_2.5D_wuxia_swordsman.md) | [2_2D_chibi_wuxia_unit.md](2_2D_chibi_wuxia_unit.md) |

![2.5D](../../samples/2.5d/side_moves_1.gif)

![Vista frontal](../../samples/2.5d/front_view.gif)

![2D](../../samples/2d/combo_hurt_win.gif)

![Giro de 360°](../../samples/2d/turn_360.gif)

![Reposo y caminar](../../samples/2d/idle_walk.gif)

## Carpetas

```
main.tscn / main.gd   escena 2.5D: cámara, fondo, efectos, posprocesado a la aguada
hero.gd               esqueleto 3D y movimientos del 2.5D
cutout.gd             pega las piezas de la ilustración 2.5D al esqueleto
parts/                piezas de ilustración 2.5D (perfil · front · back) + parts.json
shaders/              cielo, contorno de tinta, posprocesado a la aguada
source_art/           originales de NovelAI (sin fondo) · imágenes de referencia usadas para generar frente y espalda
pixel/                pixel art 2D: sprite.gd (dibujo) · viewer (visor) · turn.gd (16 direcciones) · hojas png
tools/                scripts para generar ilustraciones, recortar piezas y crear GIF
samples/2.5d, 2d      GIF de resultados e imágenes resumen
docs/                 explicación de los métodos
```

## Verlo directamente

```bash
# 2.5D (teclas 1~5, punto de vista: -- --dir=side|down|up)
Godot_v4.7.2 --path .
# Visor de pixel art 2D (Tab cambia entre básico/combate/reacción/capas)
Godot_v4.7.2 --path . res://pixel/viewer.tscn
```
