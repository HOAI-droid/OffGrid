# OffGrid – Design-System (Phosphor-ASCII)

Verbindlich für alle bestehenden und neuen Seiten. Umsetzung im Code:
`app/lib/ascii/theme.dart` (Farben, Schrift, Abstände) und
`app/lib/ascii/widgets.dart` (Sektionsbox, Knopf, Balken, Großschreibung).

## 1. Grundcharakter

Dunkles Feld- und Funk-Terminal: Monospace-Raster, Rahmen mit eingelassenen
Titeln (`┌── TITEL ───┐`), eckige Klammern (`[ AKTION ]`), Farbe nur nach
Funktion. Keine abgerundeten Karten, keine Schatten, keine iOS-Schalter, keine
Verläufe, kein übertriebenes Leuchten. Technische Kennzahlen (Bytes, Hops,
Zeit, dBm, Koordinaten, Paketstatus) werden unaufdringlich gezeigt. Alle Zahlen
mit `FontFeature.tabularFigures()`.

## 2. Farben

| Token | Hex | Code | Rolle |
| :--- | :--- | :--- | :--- |
| bgCanvas | `#090B0A` | `Og.bg` | Grund aller Seiten |
| bgSurface | `#141816` | `Og.panel` | eingehende Blasen, inaktive Knöpfe, Info |
| bgSurfaceActive | `#1A231E` | `Og.panelActive` | eigene Blasen, aktive Auswahl |
| borderNeutral | `#2C3430` | `Og.line` / `Og.frame` | neutrale Rahmen, Trennlinien |
| borderPhosphor | `#2D8A56` | `Og.borderOf(akzent)` | Standard-Sektionen, eigene Blasen |
| accentPhosphor | `#39FF88` | `OgScope.of(context).accent` | aktiv, verbunden, bestätigt, gelesen |
| accentAmber | `#FFB020` | `Og.amber` | wartet, Suche, Peilung, Sammelpunkt |
| accentDanger | `#FF3B4E` | `Og.red` | SOS, verschüttet, Gefahr, Sperrung, Löschen |
| accentDangerBg | `#240D10` | `Og.redBg` | Grund von SOS-, Gefahren-, Lösch-Elementen |
| textPrimary | `#E6ECE9` | `Og.text` | Lesetext, Werte |
| textSecondary | `#8A9691` | `Og.mid` | Metadaten, Koordinaten, Untertitel |
| textMuted | `#4E5A55` | `Og.faint` | Deaktiviertes, leere Balkenpunkte (kein Lesetext) |

Regeln:
1. 85/15: mindestens 80–85 % einer Seite dunkel und neutral; Akzente punktuell.
2. Grün = planmäßig/aktiv/sicher/gelesen; Amber = wartet/sucht/Treffpunkt;
   Rot = Notruf, verschüttet, Gefahr, irreversibles Löschen.
3. Farbschemata unter `ich` ersetzen nur accentPhosphor und borderPhosphor.
   Rot und Amber bleiben immer gleich.

## 3. Schrift

Einzige Schrift: JetBrains Mono (Fallback Fira Code, IBM Plex Mono), Ligaturen aus.

| Token | Größe | Gewicht | Zeilenhöhe | Abstand | Code |
| :--- | :--- | :--- | :--- | :--- | :--- |
| textHero | 20 | 700 | 1.15 | 1.6 | `ogHero` |
| textTitle | 13.5 | 700 | 1.20 | 0.8 | `ogTitle` |
| textBody | 13.5 | 400 | 1.40 | 0 | `ogStyle(13…)` |
| textButton | 11.5 | 600 | 1.20 | 0.6 | `ogButton` |
| textMeta | 11 | 400 | 1.35 | 0.3 | `ogMeta` |
| textMicro | 10 | 500 | 1.20 | 0.4 | `ogMicro` |

`ogStyle(größe, farbe)` hebt jede Größe auf die nächste Stufe.

### Groß- und Kleinschreibung

GROSS (`ogUpper`): Statuszeile, Sektions- und Kopftitel, alle Knöpfe und
Modus-Schalter, Kartenkategorien (`(!) GEFAHR`, `(+) SAMMELPUNKT`), System-
Status, aktiver Reiter (`[2:KARTE]`). Namen mit Kennung bleiben klein, auch in
großen Titeln (`ICH: ich#5a21`).

klein: Nachrichten, Umfragen (`[a] ja`), Notfallbausteine, Namen und
Kennungen, Zusätze in Klammern, kurze Hinweise, inaktive Reiter (`[1:chats]`).

## 4. Raster und Bausteine

Abstände (`OgSp`): xs 4, sm 8, md 12 (Innenabstand und Abstand zwischen
Sektionen), lg 16 (Seitenrand links und rechts).

Jede Seite hat drei Ebenen:
1. Statuszeile oben, 32 hoch, textMicro, `BLE:OK` im Akzent, Fehler rot/amber.
2. Inhalt mit Rand 16 waagerecht / 8 senkrecht, Sektionen im Abstand 12.
3. Navigation unten, 46+ hoch (Tippfläche 48), Linie oben in borderNeutral,
   aktiver Reiter GROSS im Akzent (`[!SOS]` rot).

Sektionsbox (`HatchPanel`, `variant`):
- `OgBox.normal`: Linie borderPhosphor, Titel im Akzent.
- `OgBox.neutral`: Linie borderNeutral, Titel textSecondary.
- `OgBox.danger` (oder `color: Og.red`): doppelte rote Linie auf accentDangerBg.
- `action`: Label auf der Rahmenlinie oben rechts (z. B. `[SENDEN]`).

Knopf (`OgButton`): `[ AKTION ]` in textButton; neutral auf bgSurface mit
borderNeutral; gewählt `[ ■ WAHL ]` auf bgSurfaceActive; gefüllt nur die
Hauptaktion einer Seite. Tippfläche immer mindestens 48.

Balken (`OgMeter`): `[■■■■■■■■··]`, gefüllt in der Funktionsfarbe, leer in
textMuted.
