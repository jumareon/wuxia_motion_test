[한국어](../2_2D_3등신_무협유닛.md) · Español

# Unidad wuxia 2D chibi — pixel art pintado por código, sin archivos de imagen

Un espadachín chibi de tres cabezas de alto, con túnica blanca y sombrero cónico de bambú, creado con **cero archivos de imagen**.
`pixel/sprite.gd` pinta directamente el color de cada píxel en cada fotograma, y `pixel/viewer.tscn` los dispone por dirección × movimiento y los anima.

![Movimientos de combate](../../samples/2d/battle_slash_thrust_wave.gif)

![Reposo y caminar](../../samples/2d/idle_walk.gif)

![Giro de 360°](../../samples/2d/turn_360.gif)

## Lienzos y movimientos

| Grupo | Tamaño del lienzo | Movimientos (fotogramas) |
|---|---|---|
| Básico | 48×48 | Reposo 4, caminar 6 |
| Combate | 96×64 | Tajo 6, estocada 5, onda de qi de espada 6 |
| Reacción | 96×64 | Combo de 3 golpes (zas, zas, ¡ZAS!) 9, recibir golpe 4, victoria 5 |
| Giro | 64×64 | Reposo en 16 direcciones, 4 fotogramas cada una |

- Hay 4 direcciones: abajo (frente) · arriba (espalda) · derecha · izquierda (la derecha volteada).
- El personaje siempre se dibuja en coordenadas de 48×48. En los lienzos grandes se centra, y el espacio sobrante se usa para efectos y desplazamientos del cuerpo.
- Cada fotograma tiene su propia duración (ms). Los fotogramas de impacto se detienen más tiempo (hit-stop).

## Orden de dibujo (un fotograma)

```
Leer de la tabla de poses los valores del fotograma (posición de la mano, ángulo de la espada, apertura de pies, descenso del cuerpo, inclinación, expresión …)
  → Pintar partes: coleta → pies → faldón → torso y cinturón → brazos y mangas → cara → sombrero cónico y velo → espada
  → Sombreado (shade) → contorno (outline)
  → Movimiento de todo el cuerpo: inclinar el torso · agacharse/estirarse · desplazamiento
  → Crear 3 capas: efectos traseros / unidad / efectos delanteros (+ imagen residual, sombra bajo los pies)
```

### 1. Tabla de poses (`pose_front`, `pose_side`)

- Para cada movimiento se anotan en una tabla los valores de cada fotograma:
  - Posición de la mano, ángulo y longitud de la espada, posición de la mano libre
  - Elevación y apertura de los pies (`sp`, `fs`/`bs`), descenso del cuerpo (`b`)
  - Ondeo del pelo (`sw`), nombre del efecto (`fx`), fotograma de impacto (`hit`)
  - Movimiento del cuerpo `ux`/`uy`, `lean`, `sy`, imagen residual `ghost`
- La vista de espalda reutiliza la pose frontal volteada horizontalmente. La izquierda voltea el dibujo de la derecha.

### 2. Herramientas para las partes

- Relleno de polígonos, elipses y líneas gruesas
- Funciones por parte:
  - `robe_skirt`: faldón que se abre hacia abajo con un bajo de tinta corrida
  - `hat`: varillas del sombrero cónico, cinta roja, moño
  - `veil`: velo
  - `sword`: empuñadura, guarda y hoja; si es corta, se ve en perspectiva
  - `sleeve`: la manga se detiene 2 píxeles antes para no tapar la mano
- Las mangas se rodean primero con una línea interior, de modo que el brazo se distingue del torso.

### 3. Sombreado y contorno

- **Sombreado (`shade`)**: se supone que la luz llega desde arriba a la izquierda y el borde de un píxel se pinta según la tabla de tonos (`RAMP`).
  - Si el lado derecho o inferior está vacío, un tono más oscuro; si el izquierdo o superior está vacío, un tono más claro.
- **Contorno (`outline`)**: en lugar de negro puro se usa un tono tinta violáceo (25,21,41).

### 4. Sellos de expresión

- La cara se estampa con pequeños sellos dibujados con líneas de texto (`FACE_FRONT`, `FACE_SIDE`).
- Se eligen automáticamente según el movimiento:
  - Fotograma de impacto o de golpe: grito de kiai
  - Fotograma de concentrar qi: concentración
  - Recibir golpe: dolor
  - Victoria: sonrisa

### 5. Movimiento de todo el cuerpo (`_unit`)

- La imagen de la unidad ya terminada se vuelve a copiar desplazada (se hace por muestreo inverso, así que no quedan huecos):
  - **Inclinación**: todo lo que está por encima de la cintura se desplaza como un bloque, y solo las 3 filas justo encima de la cintura se desplazan poco a poco para que la unión sea continua.
    - Al principio cada fila se desplazaba de forma distinta, pero el sombrero y la cara se deformaban en un paralelogramo, así que se cambió.
  - **Agacharse y estirarse**: se comprime o se estira verticalmente tomando los pies como referencia.
  - **Desplazamiento**: se desliza o salta dentro del lienzo.
- Imagen residual: la unidad del fotograma anterior se estampa en la capa trasera en tinta semitransparente.
- Sombra bajo los pies: se queda en el suelo y se encoge al saltar.

### 6. Capas de efectos

- Los efectos también se pintan píxel a píxel, pero en capas separadas de la unidad. En el juego, la hoja de la unidad y la de efectos pueden usarse por separado.
- Los tajos y anillos que envuelven el cuerpo se dividen por altura: por encima del hombro van en la capa trasera y por debajo en la delantera, así parecen rodear el cuerpo.
- Los efectos se desplazan tanto como el cuerpo. El destello de la punta de la espada se estampa en la posición de la punta inclinada.
- Tipos:
  - Tajo en media luna: contorno de tinta + interior blanco + borde azulado
  - Estrella de cuatro puntas y chispas, anillos, líneas de velocidad, polvo
  - Destellos al concentrar qi, onda de qi de espada en vuelo, salpicaduras de tinta, estallidos
- Para cada dirección se define por separado dónde se colocan los efectos (`_fx_front` / `_fx_back` / `_fx_side`).
  - Golpe recibido de frente: estalla en el centro del pecho y se extiende en todas direcciones.
  - Golpe recibido por la espalda: se transparenta desde la capa trasera, detrás del cuerpo.

### 7. Giro en 16 direcciones (`draw_turn`)

- Cada parte tiene un ángulo alrededor del cuerpo (cara 0°, mano derecha −90°, mano izquierda +90°, coleta 180°).
  - Si el cuerpo gira deg grados, x en pantalla = radio · sin(deg+φ) y profundidad = cos(deg+φ).
  - Se pintan por orden de profundidad.
- Cabeza: para cada píxel de la cabeza se calcula si queda del lado de la cara o de la nuca, y así se reparte entre piel y pelo.
- Espada: su dirección, abierta hacia abajo, hacia fuera y hacia delante, se proyecta en la pantalla.

## Ejecución

- Visor: `Godot_v4.7.2 --path . res://pixel/viewer.tscn`
  - Teclas:
    - Tab: cambiar de página (básico / combate / reacción / capas)
    - B / U / F: activar/desactivar las capas de efectos traseros / unidad / efectos delanteros
    - G: cuadrícula · Space: pausa · ←→: fotograma a fotograma · +/-: velocidad
- Guardar la escena: `... res://pixel/viewer.tscn -- --page=battle --shot=<carpeta> --frames=40`
  - `--page` es uno de basic / battle / react / layers.
  - Guarda png a intervalos de 1/15 s y se cierra.
  - Unir en un GIF: `python tools/make_gif.py <carpeta> out.gif 67 96`
- Al ejecutar el visor se regeneran las hojas (`pixel/swordsman_*.png`).
- Hoja de 16 direcciones: `Godot_v4.7.2 --headless --path . --script res://pixel/turn.gd` → `pixel/swordsman_turn16.png`

## Hojas (`pixel/`)

| Archivo | Disposición |
|---|---|
| `swordsman_basic.png` | Fila = dirección, celda = reposo 4 + caminar 6 (48×48) |
| `swordsman_battle.png` | Fila = movimiento × dirección, celda = fotograma (96×64) |
| `swordsman_battle_back.png`, `swordsman_battle_unit.png`, `swordsman_battle_front.png` | Hojas por capa con la misma disposición |
| `swordsman_react.png` | Combo, recibir golpe y victoria × dirección (96×64) |
| `swordsman_turn16.png` | Fila = 16 direcciones (desde 0° en pasos de 22.5°), celda = reposo 4 (64×64) |

## Muestras (`samples/2d`)

| Archivo | Contenido |
|---|---|
| `idle_walk.gif` | Reposo y caminar, a tamaño real ×1 y ×2 |
| `fx_layers.gif` | Vista de las capas por separado |
| `battle_slash_thrust_wave.gif` | Tajo, estocada y onda de qi de espada en 4 direcciones |
| `combo_hurt_win.gif` | Combo de 3 golpes, recibir golpe y victoria en 4 direcciones |
| `idle_16dir.gif` | Reposo en 16 direcciones |
| `turn_360.gif` | Giro de 360° |

## Comentarios recibidos y correcciones durante el proceso

1. Se corrigieron el amontonamiento en el tajo frontal, la mano en la vista de espalda y el caminar de perfil. El caminar de perfil se amplió a 6 fotogramas. Los movimientos de combate se crearon aparte en un lienzo más grande (96×64).
2. Los efectos se pintaron por separado y se dispusieron en capas (trasera / unidad / delantera).
3. Se hizo que la propia unidad se moviera de forma dinámica:
   - Inclinación, agachado, desplazamiento, imagen residual
   - Ondeo del pelo y las cintas
   - Tajos que envuelven el cuerpo
4. Se incorporó lo aprendido al revisar otras unidades de pixel art:
   - Tonos de sombreado, contorno violáceo, línea interior de las mangas
   - Expresiones, sombra bajo los pies
   - Recibir golpe y victoria
5. «El tajo se ve retorcido», «abre también las piernas para equilibrar» → la inclinación pasó a desplazar el bloque entero. En la postura baja se abren las piernas y se ve la entrepierna del pantalón.
6. «Posición de la espada en la victoria» → la espada se alza alta junto al sombrero cónico.
7. «Los golpes de frente y de espalda parecen venir de un lado» → se cambiaron por dirección el punto del estallido y la dirección del retroceso.
8. Se añadió el combo de 3 golpes (zas, zas, ¡ZAS!). Los golpes 1 y 2 son cortos y el 3 se detiene más tiempo.
9. Se añadió el reposo en 16 direcciones.

## Limitaciones pendientes

- A tamaño ×1–×2 la cara bajo el sombrero cónico es pequeña y la expresión se aprecia poco.
- Dibujos de 16 direcciones:
  - En las diagonales traseras la coleta tapa el brazo.
  - De perfil puro los dos pies se superponen.
  - Son más toscos que los dibujos de 4 direcciones retocados a mano.
- Si el cuerpo se inclina mucho, el contorno parece cortarse un poco en las 3 filas cercanas a la cintura.
