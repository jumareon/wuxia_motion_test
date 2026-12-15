[한국어](../../README.md) · Deutsch

# Wuxia-Bewegungstest

In dieser Arbeit werden zwei Wege erprobt, Einheiten im Wuxia-Stil zu erstellen. Godot 4.7.2.

| | 2.5D-Wuxia-Schwertkämpfer | 2D-Chibi-Wuxia-Einheit (drei Köpfe hoch) |
|---|---|---|
| Verfahren | Papierpuppe: Eine Ganzkörperillustration in Tuschemalerei wird in Teile zerschnitten und an ein 3D-Skelett geheftet | Pixel Art ohne Bilddateien: Der Code setzt die Farbe jedes Pixels direkt |
| Bildquelle | 3 mit NovelAI erzeugte Ganzkörperillustrationen (Seite, vorne, hinten) | Keine (alles Code) |
| Bewegung | 3D-Gelenk-Keyposen + Sekundärbewegung | Posentabelle pro Frame + Neigen, Ducken und Verschieben des ganzen Körpers |
| Effekte | 3D-Effekte + Tusche-Nachbearbeitung | Pixelweise gesetzte Effekte, hintere/vordere Ebene |
| Dokument | [1_2.5D_wuxia_swordsman.md](1_2.5D_wuxia_swordsman.md) | [2_2D_chibi_wuxia_unit.md](2_2D_chibi_wuxia_unit.md) |

![2.5D](../../samples/2.5d/side_moves_1.gif)

![Frontansicht](../../samples/2.5d/front_view.gif)

![2D](../../samples/2d/combo_hurt_win.gif)

![360°-Drehung](../../samples/2d/turn_360.gif)

![Stand und Gehen](../../samples/2d/idle_walk.gif)

## Ordner

```
main.tscn / main.gd   2.5D-Szene: Kamera, Hintergrund, Effekte, Tusche-Nachbearbeitung
hero.gd               3D-Skelett und Bewegungen für 2.5D
cutout.gd             heftet die 2.5D-Bildteile an das Skelett
parts/                2.5D-Bildteile (Seite · front · back) + parts.json
shaders/              Himmel, Tuschekontur, Tusche-Nachbearbeitung
source_art/           NovelAI-Originale (Hintergrund entfernt) · Referenzbilder für die Vorder-/Rückansicht
pixel/                2D-Pixel-Art: sprite.gd (Zeichnen) · viewer (Ansicht) · turn.gd (16 Richtungen) · Sheet-PNGs
tools/                Skripte zum Erzeugen, Zerschneiden und für GIF-Erstellung
samples/2.5d, 2d      Ergebnis-GIFs und Übersichtsbilder
docs/                 Beschreibung der Verfahren
```

## Direkt ansehen

```bash
# 2.5D (Tasten 1~5, Blickwinkel: -- --dir=side|down|up)
Godot_v4.7.2 --path .
# 2D-Pixel-Art-Viewer (Tab wechselt Basis/Kampf/Reaktion/Ebenen)
Godot_v4.7.2 --path . res://pixel/viewer.tscn
```
