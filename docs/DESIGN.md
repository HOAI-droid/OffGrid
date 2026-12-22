# OffGrid – Design-System

Maßgeblich sind die 16 Bildvorlagen des Auftraggebers. Wo eine Regel hier und
ein Bild sich widersprechen, gilt das Bild. Alle Werte unten sind an den
Bildern gemessen (logische Pixel, Bildschirm 390 breit).

Umsetzung: `app/lib/ascii/theme.dart` (Farben, Schrift, Abstände),
`app/lib/ascii/widgets.dart` (Bausteine), `app/lib/screens/shell.dart`
(Statuszeile, Seitenkopf, Navigation).

## 1. Grundcharakter

Funk-Terminal auf fast schwarzem Grund: weißer Monospace-Text, dünne
graugrüne Rahmen mit eingelassenen Titeln, eckige Klammern (`[ AKTION ]`).
Farbe nur nach Funktion, mindestens 80–85 % einer Seite sind neutral. Keine
Schatten, keine Systemschalter. Die App zeigt nur echte Werte (Version, Akku,
Nachbarn, Pakete); was nicht gemessen wird, steht nicht da.

## 2. Farben (`Og`)

| Name | Hex | Rolle |
| :--- | :--- | :--- |
| `bg` | `#070C0A` | Grund aller Seiten |
| `panel` / `panelActive` | `#1B221D` / `#243128` | fremde / eigene Blasen, Eingabefelder |
| `panelInfo` | `#17211D` | Zustands-Kasten |
| `frame` / `line` | `#5F6B66` / `#46504C` | Rahmen / Trennlinien über die ganze Breite |
| `text` | `#F0F4F2` | Lesetext, Titel, Knöpfe |
| `mid` | `#A3ABA7` | Metadaten, Untertitel, Statuszeile |
| `faint` | `#5A6561` | leere Balkenpunkte (nie Lesetext) |
| Akzent | `#52EE86` | aktiv, verbunden, gewählt, Seitenkopf |
| `lamp` / `onLamp` | `#3DFF88` / `#07391C` | volle Fläche der Hauptaktion und ihr Text |
| `amber` | `#FFB02E` | wartet, Suche, Peilung, Sammelpunkt |
| `red` / `redBg` | `#F25549` / `#34110F` | Notruf, verschüttet, Gefahr, Löschen |
| `water` | `#6FA8C8` | Wasser auf der Karte |

Farbschemata unter *Ich* ersetzen nur den Akzent. Rot, Amber und Blau bleiben.

## 3. Schrift

JetBrains Mono, schmal gestellt: `JetBrainsMonoNarrow`, gebaut mit
`tools/build_font.py` aus den Originalen in `tools/fonts` (OFL 1.1).

| Rolle | Größe | Funktion |
| :--- | :--- | :--- |
| großer Seitentitel, SOS | 27 fett | `ogHero` |
| Seitenkopf | 19 fett | `ogHead` |
| Kastentitel | 17 fett | `ogTitle` |
| Lesetext, Knöpfe | 16,5 | `ogStyle(13…)`, `ogButton` |
| Statuszeile | 15,5 | `ogMicro` |
| Metadaten | 14,5 | `ogMeta` |

`ogStyle(größe, farbe)` hebt jede Größe auf die nächste Stufe. „Große Schrift“
und die Systemeinstellung vergrößern höchstens auf 125 %.

**Schreibung:** Standard ist klein, GROSS sind Kastentitel, Knöpfe und
Zustände (`ogUpper`). Einige Texte bleiben wie in den Bildern normal
geschrieben (`asWritten` in `app/tool/lower_strings.dart`), ebenso Eigennamen
(`OpenStreetMap`, `BLE`, `Ed25519`). Namen mit Kennung bleiben immer klein.

## 4. Aufbau einer Seite

1. **Statuszeile** (mittig, grau): `OFFGRID v… · BLE:OK · n PEERS · AKKU: n%`.
2. **Seitenkopf** (`OgHeader`, 67 hoch), fünf Formen: Rahmen mit Titel
   (`┌── CHAT ───┐`), doppelt rot für Notfall, groß mit Pfeil (`> mesh & nodes`),
   mit Linie (`── LORA & MESHTASTIC ──`) und Rahmen mit Pfeil (`┌─ > teilen ohne netz ─┐`).
3. **Inhalt** mit Rand 16, Abschnitte im Abstand von rund 30.
4. **Navigation**: `[1:chats] [2:karte] [3:mesh] [4:ich] [!sos]`, aktiver
   Reiter im Akzent, SOS immer rot.

Unterseiten enden mit `[ zurück ]`; die Zurück-Taste von Android tut dasselbe
und führt immer auf die Seite, von der man kam (ich > einstellungen > karten).

**Die Reiter bleiben frei**, alles zum Einstellen steht in *einstellungen*:

- *karte*: nur Karte, Maßstab, `[*]`, `[suchen]` und `[-] [+]`. Der Hinweis „lange drücken“
  verschwindet nach dem ersten Mal.
- *mesh*: wer in der Nähe ist und ob weitergeleitet wird, dazu „verbindungen
  einstellen“.
- *ich*: Logo, Schutzmodus, Kontakt-Link, Name & Logo, Einstellungen und
  „alles löschen“.
- *einstellungen* (`lib/screens/settings.dart`): fünf Kästen (allgemein,
  sicherheit, verbindung, karten, mehr), je Zeile `> name` und rechts grau, was
  gerade gilt.

**Karte:** Flächen sind Punktraster und ASCII, alles zum Lesen ist scharf.

- **Flächen** (`lib/map/raster.dart`, `MapPattern`): Häuser als Schachbrett aus
  Punkten, Wald `*` und `^` auf grünen Punkten, Wiese `.` und `"`, Wasser und
  Meer `~` auf blauen Punkten. Ein Punkt oder Zeichen ist immer ganz oder gar
  nicht da, nie angeschnitten, und liegt auf ganzen Bildpunkten.
- **Straßen** sind durchgehende Linien, nie aus Rasterpunkten (unlesbar): je
  wichtiger, desto heller und breiter, Autobahn amber, nah dran mit Punktreihe
  in der Mitte. Wege gestrichelt grün, Bahn violett.
- **Namen und Stellen** liegen mit dunklem Saum darüber: Straßennamen entlang
  der Straße, Stadtteile in Großbuchstaben, Stellen als Zeichen im kleinen
  Kasten (H Krankenhaus, + Apotheke, P Polizei, $ Laden …).

**Kartensuche** (`lib/screens/find.dart`): Suchfeld, darunter ohne Eingabe der
Kasten „in der nähe“ (Zeichen im Kästchen, Art, rechts grau Entfernung und
Richtung), sonst je ein Kasten für die gesuchte Art, Orte, Straßen und Stellen.
Fehlt die genaue Umgebungskarte, sagt das ein hellerer Kasten mit Knopf. Der
Treffer steht grün auf der Karte, unten Name, Entfernung, `[ SENDEN ]` und `X`.

**Standort teilen:** Der Dialog „standort senden“ hat oben `[ nur einmal, jetzt ]`,
darunter vier Dauern in einer Reihe, einen grauen Satz, was passiert, und
`[ TEILEN ]`. Im Chat steht eine Karte `[*] STANDORT LÄUFT` (eigene mit rotem
`[beenden]`). Solange man teilt, liegt über der Karte ein Balken mit grüner Linie:
`[*] live an ben · 59 min   [beenden]`. Andere stehen als `[b] ben` mit dem
Alter der Position darunter.

Farben und Zeichen stehen in `lib/map/map_scene.dart` (`MapColors`,
`poiSigns`); die Seite *symbole & legende* liest Farben und Muster von dort.

## 5. Bausteine

- **Kasten** (`HatchPanel`): Linie `frame`, Titel weiß auf der Linie; mit
  `color` getönter Grund und farbige Linie (Peilung, Gefahr).
- **Knopf** (`OgButton`): 34 hoch, Tippfläche mindestens 48. Neutral mit
  grauem Rahmen; mit Farbe getönt; `selected` als `■ WAHL`; `filled` nur für
  die eine Hauptaktion einer Seite.
- **Halten** (`HoldArea`, `OgHoldButton`): 3 Sekunden für Notruf, Löschen und
  das Ende des Verschüttet-Modus.
- **Auswahl** (`OgTick`): `[x] text`, bei Listen mit einer Wahl `> [x] text`.
- **Balken** (`OgMeter`): `[■■■■■■■·]`; `big` ohne Klammern für die Peilung,
  `dither` für Downloads.
- **Zähler** (`OgStepper`): `[ - 4 + ]`.

Der Taschenrechner ist Tarnung und zeigt darum bewusst keinen Seitenkopf,
keine Navigation und keinen Hinweis auf OffGrid.

## 6. Prüfen

`flutter test` vergleicht jede Seite mit den Bildern in `app/test/goldens`.
Nach einer gewollten Änderung `flutter test --update-goldens` und die neuen
Bilder neben den Vorlagen ansehen.
