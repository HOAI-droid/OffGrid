import 'package:material_ui/material_ui.dart';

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

/// Panel mit Rahmen, Titel im Rahmen und schraffiertem "/"-Schatten fuer Tiefe.
class HatchPanel extends StatelessWidget {
  const HatchPanel({
    super.key,
    required this.child,
    this.title,
    this.color,
    this.padding,
    this.shadowAlpha = .15,
  });
  final Widget child;
  final String? title;
  final Color? color;
  final EdgeInsets? padding;
  final double shadowAlpha;

  @override
  Widget build(BuildContext context) {
    final a = color ?? OgScope.of(context).accent;
    return Padding(
      padding: const EdgeInsets.only(right: 6, bottom: 6, top: 9),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 6,
            top: 6,
            right: -6,
            bottom: -6,
            child: ClipRect(child: Hatch(color: a.o(shadowAlpha))),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Og.bg,
              border: Border.all(color: a.o(.33)),
            ),
            padding: padding ?? const EdgeInsets.fromLTRB(10, 14, 10, 8),
            child: child,
          ),
          if (title != null)
            Positioned(
              left: 8,
              top: -9,
              child: Container(
                color: Og.bg,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: DecodeText(title!, style: ogStyle(11, a), speed: 2),
              ),
            ),
        ],
      ),
    );
  }
}

/// Flaeche voller "/" – der Schatten der Panels.
class Hatch extends StatelessWidget {
  const Hatch({super.key, required this.color});
  final Color color;
  static final _text = List.filled(60, '/' * 80).join('\n');

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: OverflowBox(
      alignment: Alignment.topLeft,
      maxWidth: double.infinity,
      maxHeight: double.infinity,
      child: Text(_text, softWrap: false, style: ogStyle(8, color, height: 1)),
    ),
  );
}

/// Knopf im Terminal-Stil: Rahmen, optional gefuellt.
class OgButton extends StatelessWidget {
  const OgButton(
    this.label, {
    super.key,
    required this.onTap,
    this.filled = false,
    this.color,
    this.minHeight = 44,
    this.fontSize = 12,
    this.semantic,
  });
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final Color? color;
  final double minHeight;
  final double fontSize;
  final String? semantic;

  @override
  Widget build(BuildContext context) {
    final a = color ?? OgScope.of(context).accent;
    return Semantics(
      button: true,
      label: semantic,
      child: InkWell(
        onTap: onTap,
        child: Container(
          // Tippflaeche mindestens 48 (Punkt 11)
          constraints: BoxConstraints(minHeight: minHeight < 48 ? 48 : minHeight),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: filled ? a : Colors.transparent,
            border: Border.all(color: filled ? a : a.o(.33)),
          ),
          // ein einzelnes Wort nie mitten im Wort umbrechen: lieber etwas kleiner
          child: label.trim().contains(' ')
              ? Text(label, style: ogStyle(fontSize, filled ? Og.bg : a, bold: filled))
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1, softWrap: false, style: ogStyle(fontSize, filled ? Og.bg : a, bold: filled)),
                ),
        ),
      ),
    );
  }
}

/// Uhr-Stempel hh:mm.
String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
