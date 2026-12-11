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

/// Rangordnung der Sektionsboxen.
enum OgBox {
  /// Standard: Rahmen borderPhosphor, Titel im Akzent.
  normal,

  /// Neutral/sekundaer: Rahmen borderNeutral, Titel textSecondary.
  neutral,

  /// Notfall/SOS: doppelte rote Linie auf dunkelrotem Grund.
  danger,
}

/// Sektionsbox: Rahmen mit eingelassenem Titel (`┌── TITEL ────┐`).
/// [variant] gibt die Rangordnung; [color] (z. B. Amber beim Peilen) toent
/// Rahmen, Titel und Grund in einer Funktionsfarbe.
class HatchPanel extends StatelessWidget {
  const HatchPanel({
    super.key,
    required this.child,
    this.title,
    this.color,
    this.padding,
    this.decode = true,
    this.variant = OgBox.normal,
    this.action,
  });
  final Widget child;
  final String? title;
  final Color? color;
  final EdgeInsets? padding;

  /// Titel einblenden (aus, wo nichts animiert werden soll: Verschuettet-Modus).
  final bool decode;
  final OgBox variant;

  /// Eingelassenes Aktions-Label oben rechts auf der Rahmenlinie.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final danger = variant == OgBox.danger || color == Og.red;
    final (Color border, Color head, Color fill) = danger
        ? (Og.red, Og.red, Og.redBg)
        : color != null
            ? (color!.o(.7), color!, Color.alphaBlend(color!.o(.08), Og.bg))
            : variant == OgBox.neutral
                ? (Og.line, Og.mid, Og.bg)
                : (Og.borderOf(a), a, Og.bg);
    Widget box = Container(
      width: double.infinity,
      decoration: BoxDecoration(color: fill == Og.bg ? null : fill, border: Border.all(color: border)),
      padding: padding ?? const EdgeInsets.fromLTRB(OgSp.md, OgSp.md + 2, OgSp.md, OgSp.md),
      child: child,
    );
    // Notfall: doppelte Linie (╔═══╗)
    if (danger) {
      box = Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: fill, border: Border.all(color: border)),
        child: box,
      );
    }
    Widget cut(Widget w) => Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Og.bg, Og.bg, fill, fill],
              stops: const [0, .5, .5, 1],
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: w,
        );
    final t = title == null ? null : ogUpper(title!);
    return Padding(
      // Abstand zwischen Sektionen: 12
      padding: const EdgeInsets.only(top: OgSp.md),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          box,
          if (t != null)
            Positioned(
              left: 10,
              top: -9,
              child: cut(decode ? DecodeText(t, style: ogTitle(head), speed: 2) : Text(t, style: ogTitle(head))),
            ),
          if (action != null) Positioned(right: 10, top: -9, child: cut(action!)),
        ],
      ),
    );
  }
}

/// Knopf in eckigen Klammern: `[ AKTION ]`, Grossbuchstaben.
/// Neutral (ohne [color]): Flaeche bgSurface, Rahmen borderNeutral.
/// [selected]: `[ ■ WAHL ]` auf bgSurfaceActive mit farbigem Rahmen;
/// [filled]: volle Flaeche (nur die Hauptaktion einer Seite).
/// Die Tippflaeche ist immer mindestens 48 hoch.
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

  /// "senden" -> "[ SENDEN ]"; schon geklammerte Texte bleiben.
  /// [tight]: ohne Innenabstand (`[■ PERSONEN]`) fuer schmale Knoepfe.
  static String bracket(String label, {bool selected = false, bool tight = false}) {
    final t = label.trim();
    if (t.isEmpty || t == '...' || t.length <= 2) return t;
    final inner = t.startsWith('[') && t.endsWith(']') ? t.substring(1, t.length - 1).trim() : t;
    final pad = tight ? '' : ' ';
    return '[$pad${selected ? '■ ' : ''}$inner$pad]';
  }

  @override
  Widget build(BuildContext context) {
    final accent = OgScope.of(context).accent;
    final neutral = color == null ? false : color == Og.text || color == Og.mid || color == Og.dim;
    final a = color ?? accent;
    final wide = ogUpper(bracket(label, selected: selected));
    final words = wide.trim().split(' ').where((w) => w.length > 1 && w != '■').length;
    // schmale Reiter (klein, ein Wort): "[■ PERSONEN]" statt "[ ■ PERSONEN ]"
    final text = words <= 1 && fontSize <= 11 ? ogUpper(bracket(label, selected: selected, tight: true)) : wide;
    final fg = filled
        ? Og.bg
        : neutral
            ? (selected ? Og.text : Og.text)
            : a;
    final size = fontSize >= 15 ? OgType.body : OgType.button;
    final style = ogButton(fg, size: size);
    final border = filled
        ? a
        : neutral
            ? (selected ? Og.mid : Og.line)
            : selected
                ? a
                : (a == accent ? Og.borderOf(a) : a.o(.55));
    final fill = filled
        ? a
        : selected
            ? (neutral ? Og.panelActive : Color.alphaBlend(a.o(.10), Og.panelActive))
            : a == Og.red
                ? Og.redBg
                : Og.panel;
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
            padding: const EdgeInsets.symmetric(horizontal: OgSp.sm, vertical: OgSp.xs),
            decoration: BoxDecoration(color: fill, border: Border.all(color: border)),
            // nie mitten im Wort umbrechen: lieber etwas kleiner
            child: words > 1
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

/// Balken aus Bloecken und Punkten: `[■■■■■■■■··]`. Gefuellt in [color],
/// leer in textMuted.
class OgMeter extends StatelessWidget {
  const OgMeter({super.key, required this.value, this.cells = 10, this.color, this.size = 12, this.brackets = true});

  /// 0..1
  final double value;
  final int cells;
  final Color? color;
  final double size;
  final bool brackets;

  /// Anzahl gefuellter Zellen (ein Rest ueber 0 zeigt mindestens eine).
  static int filledOf(double v, int cells) {
    final x = v.clamp(0.0, 1.0);
    if (x <= 0) return 0;
    return (x * cells).round().clamp(1, cells);
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? OgScope.of(context).accent;
    final n = filledOf(value, cells);
    final st = ogStyle(size, Og.mid);
    return Text.rich(
      TextSpan(children: [
        if (brackets) TextSpan(text: '[', style: st),
        TextSpan(text: '■' * n, style: st.copyWith(color: c)),
        TextSpan(text: '·' * (cells - n), style: st.copyWith(color: Og.faint)),
        if (brackets) TextSpan(text: ']', style: st),
      ]),
      maxLines: 1,
      softWrap: false,
    );
  }
}

/// Grossbuchstaben fuer Bedienelemente (Knoepfe, Blocktitel, Kopfzeilen,
/// Statuszeile); Tuerkisch mit punktiertem I. Namen mit Kennung
/// (`ich#5a21`) bleiben klein.
String ogUpper(String t) {
  String up(String x) => (tr.lang == Lang.tr ? x.replaceAll('i', 'İ') : x).toUpperCase();
  final out = StringBuffer();
  var at = 0;
  for (final m in _handle.allMatches(t)) {
    out
      ..write(up(t.substring(at, m.start)))
      ..write(m.group(0));
    at = m.end;
  }
  out.write(up(t.substring(at)));
  return out.toString();
}

final _handle = RegExp(r'[^\s#\[\]():·]+#[0-9a-fA-F]{4}\b');

/// Uhr-Stempel hh:mm.
String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
