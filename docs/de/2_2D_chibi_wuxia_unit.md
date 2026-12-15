[한국어](../2_2D_3등신_무협유닛.md) · Deutsch

# 2D-Chibi-Wuxia-Einheit — Pixel Art, per Code gesetzt, ohne Bilddateien

Ein drei Köpfe hoher Chibi-Schwertkämpfer in weißem Gewand mit kegelförmigem Bambushut, erstellt mit **null Bilddateien**.
`pixel/sprite.gd` setzt in jedem Frame die Farbe jedes Pixels direkt, und `pixel/viewer.tscn` ordnet die Frames nach Richtung × Bewegung an und animiert sie.

![Kampfbewegungen](../../samples/2d/battle_slash_thrust_wave.gif)

![Stand und Gehen](../../samples/2d/idle_walk.gif)

![360°-Drehung](../../samples/2d/turn_360.gif)

## Leinwände und Bewegungen

| Gruppe | Leinwandgröße | Bewegungen (Frames) |
|---|---|---|
| Basis | 48×48 | Ruhe 4, Gehen 6 |
| Kampf | 96×64 | Hieb 6, Stich 5, Schwert-Qi-Welle 6 |
| Reaktion | 96×64 | 3-Schlag-Kombo (zisch, zisch, ZACK!) 9, Treffer 4, Sieg 5 |
| Drehung | 64×64 | Ruhe in 16 Richtungen, je 4 Frames |

- Es gibt 4 Richtungen: unten (vorne) · oben (hinten) · rechts · links (rechts gespiegelt).
- Die Figur wird immer in 48×48-Koordinaten gezeichnet. Auf großen Leinwänden wird sie zentriert, der übrige Platz dient Effekten und Körperverschiebungen.
- Jeder Frame hat seine eigene Anzeigedauer (ms). Treffer-Frames halten länger an (Hit-Stop).

## Zeichenreihenfolge (ein Frame)

```
Werte des Frames aus der Posentabelle lesen (Handposition, Schwertwinkel, Fußabstand, Absenken des Körpers, Neigung, Gesichtsausdruck …)
  → Körperteile setzen: Zopf → Füße → Schöße → Rumpf und Gürtel → Arme und Ärmel → Gesicht → Kegelhut und Schleier → Schwert
  → Schattierung (shade) → Kontur (outline)
  → Bewegung des ganzen Körpers: Oberkörper neigen · Ducken/Strecken · Verschieben
  → 3 Ebenen erzeugen: hintere Effekte / Einheit / vordere Effekte (+ Nachbild, Schatten unter den Füßen)
```

### 1. Posentabelle (`pose_front`, `pose_side`)

- Für jede Bewegung werden die Werte pro Frame in einer Tabelle festgehalten:
  - Handposition, Schwertwinkel und -länge, Position der freien Hand
  - Anheben und Spreizen der Füße (`sp`, `fs`/`bs`), Absenken des Körpers (`b`)
  - Wehen der Haare (`sw`), Effektname (`fx`), Treffer-Frame (`hit`)
  - Körperbewegung `ux`/`uy`, `lean`, `sy`, Nachbild `ghost`
- Die Rückansicht verwendet die Vorderpose horizontal gespiegelt. Links spiegelt die Zeichnung von rechts.

### 2. Werkzeuge für Körperteile

- Füllen von Polygonen, Ellipsen und dicken Linien
- Funktionen pro Körperteil:
  - `robe_skirt`: nach unten ausgestellte Schöße mit verlaufenem Tuschesaum
  - `hat`: Rippenmuster des Kegelhuts, rotes Band, Haarknoten
  - `veil`: Schleier
  - `sword`: Griff, Stichblatt und Klinge; ist es kurz, wirkt es perspektivisch verkürzt
  - `sleeve`: Der Ärmel endet 2 Pixel vorher, damit er die Hand nicht verdeckt
- Die Ärmel werden zuerst mit einer Innenlinie umrandet, so hebt sich der Arm vom Rumpf ab.

### 3. Schattierung und Kontur

- **Schattierung (`shade`)**: Licht wird von links oben angenommen, und der Randpixel wird nach der Farbstufentabelle (`RAMP`) eingefärbt.
  - Ist rechts oder unten leer, eine Stufe dunkler; ist links oder oben leer, eine Stufe heller.
- **Kontur (`outline`)**: Statt reinem Schwarz wird ein violettstichiges Tuscheschwarz (25,21,41) verwendet.

### 4. Gesichtsstempel

- Das Gesicht wird mit kleinen, aus Textzeilen gezeichneten Stempeln (`FACE_FRONT`, `FACE_SIDE`) aufgesetzt.
- Die Auswahl erfolgt automatisch je nach Bewegung:
  - Treffer- und Stoß-Frames: Kampfschrei (Kiai)
  - Frames zum Qi-Sammeln: Konzentration
  - Treffer einstecken: Schmerz
  - Sieg: Lächeln

### 5. Bewegung des ganzen Körpers (`_unit`)

- Das fertige Bild der Einheit wird noch einmal versetzt kopiert (per Rückwärts-Abtastung, daher ohne Lücken):
  - **Neigen**: Alles oberhalb der Taille wird als Block verschoben; nur die 3 Zeilen direkt über der Taille werden schrittweise verschoben, damit der Übergang zusammenhängt.
    - Anfangs wurde jede Zeile unterschiedlich verschoben, doch Kegelhut und Gesicht verzerrten sich zu einem Parallelogramm, deshalb wurde es geändert.
  - **Ducken und Strecken**: vertikales Stauchen oder Strecken mit den Füßen als Bezugspunkt.
  - **Verschieben**: Gleiten oder Springen innerhalb der Leinwand.
- Nachbild: Die Einheit des vorherigen Frames wird halbtransparent in Tuschefarbe auf die hintere Ebene gesetzt.
- Schatten unter den Füßen: bleibt am Boden und wird beim Springen kleiner.

### 6. Effektebenen

- Auch Effekte werden pixelweise gesetzt, liegen aber auf eigenen Ebenen, getrennt von der Einheit. Im Spiel lassen sich Einheiten- und Effekt-Sheet getrennt verwenden.
- Hiebspuren und Ringe, die den Körper umschließen, werden nach Höhe aufgeteilt: oberhalb der Schulter auf der hinteren, darunter auf der vorderen Ebene – so scheinen sie sich um den Körper zu winden.
- Effekte wandern um denselben Betrag mit, um den sich der Körper verschiebt. Das Aufblitzen der Schwertspitze wird an der Position der geneigten Spitze gesetzt.
- Arten:
  - Sichelförmige Hiebspur: Tuschekontur + weißes Inneres + bläulicher Rand
  - Vierzackiger Stern und Funken, Ringe, Geschwindigkeitslinien, Staub
  - Glitzern beim Qi-Sammeln, fliegende Schwert-Qi-Welle, Tuschespritzer, Explosionen
- Für jede Richtung wird eigens festgelegt, wo die Effekte platziert werden (`_fx_front` / `_fx_back` / `_fx_side`).
  - Treffer von vorne: platzt mitten auf der Brust auf und strahlt in alle Richtungen aus.
  - Treffer von hinten: scheint von der hinteren Ebene durch, jenseits des Körpers.

### 7. Drehung in 16 Richtungen (`draw_turn`)

- Jedes Körperteil hat einen Winkel um den Körper (Gesicht 0°, rechte Hand −90°, linke Hand +90°, Zopf 180°).
  - Dreht sich der Körper um deg, gilt: Bildschirm-x = Radius · sin(deg+φ), Tiefe = cos(deg+φ).
  - Gesetzt wird in Reihenfolge der Tiefe.
- Kopf: Für jeden Kopfpixel wird berechnet, ob er auf der Gesichts- oder der Hinterkopfseite liegt, und danach zwischen Haut und Haar aufgeteilt.
- Schwert: Seine nach unten, außen und vorne gespreizte Richtung wird auf den Bildschirm projiziert.

## Ausführen

- Viewer: `Godot_v4.7.2 --path . res://pixel/viewer.tscn`
  - Tasten:
    - Tab: Seite wechseln (Basis / Kampf / Reaktion / Ebenen)
    - B / U / F: Ebenen hintere Effekte / Einheit / vordere Effekte ein- und ausblenden
    - G: Raster · Space: Pause · ←→: Frame für Frame · +/-: Geschwindigkeit
- Szene aufzeichnen: `... res://pixel/viewer.tscn -- --page=battle --shot=<Ordner> --frames=40`
  - `--page` ist eines von basic / battle / react / layers.
  - Speichert PNGs im Abstand von 1/15 Sekunde und beendet sich dann.
  - Zu einem GIF zusammenfügen: `python tools/make_gif.py <Ordner> out.gif 67 96`
- Beim Start des Viewers werden die Sheets neu erzeugt (`pixel/swordsman_*.png`).
- Sheet für 16 Richtungen: `Godot_v4.7.2 --headless --path . --script res://pixel/turn.gd` → `pixel/swordsman_turn16.png`

## Sheets (`pixel/`)

| Datei | Anordnung |
|---|---|
| `swordsman_basic.png` | Zeile = Richtung, Zelle = Ruhe 4 + Gehen 6 (48×48) |
| `swordsman_battle.png` | Zeile = Bewegung × Richtung, Zelle = Frame (96×64) |
| `swordsman_battle_back.png`, `swordsman_battle_unit.png`, `swordsman_battle_front.png` | Sheets pro Ebene in derselben Anordnung |
| `swordsman_react.png` | Kombo, Treffer und Sieg × Richtung (96×64) |
| `swordsman_turn16.png` | Zeile = 16 Richtungen (ab 0° in 22.5°-Schritten), Zelle = Ruhe 4 (64×64) |

## Beispiele (`samples/2d`)

| Datei | Inhalt |
|---|---|
| `idle_walk.gif` | Ruhe und Gehen, in 1- und 2-facher Originalgröße |
| `fx_layers.gif` | Ebenen getrennt betrachtet |
| `battle_slash_thrust_wave.gif` | Hieb, Stich und Schwert-Qi-Welle in 4 Richtungen |
| `combo_hurt_win.gif` | 3-Schlag-Kombo, Treffer und Sieg in 4 Richtungen |
| `idle_16dir.gif` | Ruhe in 16 Richtungen |
| `turn_360.gif` | 360°-Drehung |

## Rückmeldungen und Korrekturen im Verlauf

1. Das Verklumpen beim frontalen Hieb, die Hand in der Rückansicht und das seitliche Gehen wurden korrigiert. Das seitliche Gehen wurde auf 6 Frames erweitert. Die Kampfbewegungen wurden separat auf einer vergrößerten Leinwand (96×64) erstellt.
2. Effekte wurden separat gesetzt und auf Ebenen (hinten / Einheit / vorne) verteilt.
3. Die Einheit selbst wurde dynamisch bewegt:
   - Neigen, Ducken, Verschieben, Nachbild
   - Wehende Haare und Bänder
   - Hiebspuren, die den Körper umschließen
4. Erkenntnisse aus der Durchsicht anderer Pixel-Art-Einheiten wurden übernommen:
   - Schattierungsstufen, violette Kontur, Innenlinie der Ärmel
   - Gesichtsausdrücke, Schatten unter den Füßen
   - Treffer und Sieg
5. „Der Hieb wirkt verdreht“, „auch die Beine spreizen, für das Gleichgewicht“ → Das Neigen wurde auf Blockverschiebung umgestellt. In tiefer Haltung werden die Beine gespreizt und der Hosenschritt wird sichtbar.
6. „Schwertposition beim Sieg“ → Das Schwert wird hoch neben dem Kegelhut aufgerichtet.
7. „Treffer von vorne und hinten wirken, als kämen sie von der Seite“ → Aufprallstelle und Rückstoßrichtung wurden je Richtung angepasst.
8. Die 3-Schlag-Kombo (zisch, zisch, ZACK!) wurde hinzugefügt. Schlag 1 und 2 sind kurz abgehackt, Schlag 3 hält lange an.
9. Ruhe in 16 Richtungen wurde hinzugefügt.

## Verbleibende Einschränkungen

- In 1- bis 2-facher Größe ist das Gesicht unter dem Kegelhut klein, der Ausdruck kommt kaum zur Geltung.
- Bilder in 16 Richtungen:
  - Auf den hinteren Diagonalen verdeckt der Zopf den Arm.
  - In reiner Seitenansicht überlappen sich beide Füße.
  - Sie sind gröber als die von Hand nachbearbeiteten Bilder in 4 Richtungen.
- Bei starker Neigung wirkt die Kontur in den 3 Zeilen nahe der Taille leicht unterbrochen.
