import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart' show tr, Lang;
import 'theme.dart';

const _glyphs = '#%&@*+=:;/<>01';

/// Entschluesselungs-Effekt: Zeichen erscheinen als Zufallszeichen und rasten ein.
String decode(
  String s,
  int frame,
  int start, {
  double speed = 1.6,
  bool animate = true,
}) {
  if (!animate) return s;
  final k = (frame - start) * speed;
  if (k > s.length + 3) return s;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == ' ' || c == '\n' || i < k - 3) {
      b.write(c);
    } else if (i < k) {
      // pseudo-zufaellig, aber reproduzierbar (gleiche Bilder in Tests)
      b.write(_glyphs[((frame * 31 + i * 17) ^ (i >> 1)) % _glyphs.length]);
    } else {
      b.write(' ');
    }
  }
  return b.toString();
}

/// Text, der sich beim Erscheinen aus Zufallszeichen zusammensetzt.
class DecodeText extends StatefulWidget {
  const DecodeText(
    this.text, {
    super.key,
    required this.style,
    this.speed = 1.6,
    this.delay = 0,
  });
  final String text;
  final TextStyle style;
  final double speed;
  final int delay;

  @override
  State<DecodeText> createState() => _DecodeTextState();
}

class _DecodeTextState extends State<DecodeText> {
  late int _start = OgClock.instance.frame.value + widget.delay;
  String? _last;

  @override
  Widget build(BuildContext context) {
    if (_last != null && _last != widget.text) {
      _start = OgClock.instance.frame.value;
    }
    _last = widget.text;
    final anim = OgScope.of(context).animate;
    return Frames(
      builder: (context, f) => Text(
        decode(widget.text, f, _start, speed: widget.speed, animate: anim),
        style: widget.style,
        softWrap: false,
        overflow: TextOverflow.clip,
      ),
    );
  }
}

/// Eine Text-Ebene: gleiches Raster, eine Farbe. Mehrere Ebenen uebereinander
/// ergeben mehrfarbige ASCII-Grafik (wie die `<pre class="lay">` im Prototyp).
class AsciiLayer {
  const AsciiLayer(this.text, this.color, {this.glow = false});
  final String text;
  final Color color;
  final bool glow;
}

class AsciiLayers extends StatelessWidget {
  const AsciiLayers({
    super.key,
    required this.layers,
    required this.fontSize,
    this.lineHeight,
    this.semanticLabel,
  });
  final List<AsciiLayer> layers;
  final double fontSize;
  final double? lineHeight;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final lh = lineHeight ?? fontSize;
    final stack = Stack(
      children: [
        for (final l in layers)
          Text(
            l.text,
            softWrap: false,
            style: ogStyle(fontSize, l.color, height: lh / fontSize).copyWith(
              shadows: l.glow ? [Shadow(color: l.color, blurRadius: 5)] : null,
            ),
          ),
      ],
    );
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      excludeSemantics: true,
      child: stack,
    );
  }
}

/// Zerlegt ein Zeichenraster mit Ebenen-Index in N Text-Ebenen.
/// `cells[i]` = (zeichen, ebene) oder ebene < 0 fuer leer.
List<String> splitLayers(
  int w,
  int h,
  int n,
  String Function(int x, int y) ch,
  int Function(int x, int y) layer,
) {
  final out = List.generate(n, (_) => StringBuffer());
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final k = layer(x, y);
      final c = k >= 0 ? ch(x, y) : ' ';
      for (var q = 0; q < n; q++) {
        out[q].write(q == k ? c : ' ');
      }
    }
    if (y < h - 1) {
      for (final b in out) {
        b.write('\n');
      }
    }
  }
  return out.map((b) => b.toString()).toList();
}

/// Block mit duennem Rahmen, Titel im Rahmen (wie `── TITEL ──`) und
/// gedaempft dunkelgrauer Flaeche. [color] faerbt Rahmen und Titel nach
/// Funktion (z. B. amber fuer Suche, rot fuer SOS); ohne: neutral grau.
class HatchPanel extends StatelessWidget {
  const HatchPanel({
    super.key,
    required this.child,
    this.title,
    this.color,
    this.padding,
    this.decode = true,
  });
  final Widget child;
  final String? title;
  final Color? color;
  final EdgeInsets? padding;

  /// Titel einblenden (aus, wo nichts animiert werden soll: Verschuettet-Modus).
  final bool decode;

  @override
  Widget build(BuildContext context) {
    final c = color;
    // wie in der Vorlage: kein graues Feld, nur der duenne Rahmen; farbige
    // Bloecke (Peilen, Hinweise) leicht getoent
    final fill = c == null ? Og.bg : Color.alphaBlend(c.o(.08), Og.bg);
    return Padding(
      padding: const EdgeInsets.only(top: 9, bottom: 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: c == null ? null : fill,
              border: Border.all(color: c?.o(.8) ?? Og.frame),
            ),
            padding: padding ?? const EdgeInsets.fromLTRB(12, 14, 12, 10),
            child: child,
          ),
          if (title != null)
            Positioned(
              left: 12,
              top: -8,
              child: Container(
                // oben Grund, unten Flaeche: der Rahmen laeuft "durch" den Titel
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Og.bg, Og.bg, fill, fill],
                    stops: const [0, .5, .5, 1],
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: decode
                    ? DecodeText(ogUpper(title!), style: ogStyle(12, c ?? Og.bright), speed: 2)
                    : Text(ogUpper(title!), style: ogStyle(12, c ?? Og.bright)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Knopf im Terminal-Stil: duenner Rahmen, Beschriftung in Grossbuchstaben.
/// [selected]: Rahmen und Schrift in der Farbe, leicht getoent (Reiter,
/// Auswahl); [filled]: volle Flaeche (Hauptaktion). Die Tippflaeche ist immer
/// mindestens 48 hoch, der sichtbare Kasten so hoch wie [minHeight].
class OgButton extends StatelessWidget {
  const OgButton(
    this.label, {
    super.key,
    required this.onTap,
    this.filled = false,
    this.selected = false,
    this.color,
    this.minHeight = 44,
    this.fontSize = 12,
    this.semantic,
  });
  final String label;
  final VoidCallback? onTap;
  final bool filled, selected;
  final Color? color;
  final double minHeight;
  final double fontSize;
  final String? semantic;

  @override
  Widget build(BuildContext context) {
    final a = color ?? OgScope.of(context).accent;
    final text = ogUpper(label);
    final fg = filled ? Og.bg : a;
    final style = ogStyle(fontSize, fg, bold: filled);
    return Semantics(
      button: true,
      label: semantic,
      child: InkWell(
        onTap: onTap,
        child: Container(
          // Tippflaeche mindestens 48 (Punkt 11), Kasten darin so hoch wie gewuenscht
          constraints: BoxConstraints(minHeight: minHeight < 48 ? 48 : minHeight),
          alignment: Alignment.center,
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight.clamp(30, 36).toDouble()),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: filled ? a : (selected ? a.o(.14) : Colors.transparent),
              border: Border.all(color: filled || selected ? a : a.o(.5)),
            ),
            // ein einzelnes Wort nie mitten im Wort umbrechen: lieber etwas kleiner
            child: text.trim().contains(' ')
                ? Text(text, textAlign: TextAlign.center, style: style)
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(text, maxLines: 1, softWrap: false, style: style),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Grossbuchstaben fuer Bedienelemente (Knoepfe, Blocktitel, Kopfzeilen,
/// Statuszeile); Tuerkisch mit punktiertem I.
String ogUpper(String t) => (tr.lang == Lang.tr ? t.replaceAll('i', 'İ') : t).toUpperCase();

/// Uhr-Stempel hh:mm.
String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
