import 'package:flutter/gestures.dart' show LongPressGestureRecognizer;
import 'package:flutter/services.dart' show HapticFeedback, TextInputFormatter;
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
    this.speed = 4,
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
              letterSpacing: Og.artSpacing(fontSize),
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

/// Kasten mit Titel auf der Rahmenlinie: `┌── TITEL ────┐`.
/// Rahmen graugruen, Titel weiss; [color] (Amber beim Peilen, Rot bei Gefahr)
/// toent Rahmen, Titel und Grund.
class HatchPanel extends StatelessWidget {
  const HatchPanel({
    super.key,
    required this.child,
    this.title,
    this.color,
    this.padding = const EdgeInsets.fromLTRB(OgSp.lg, OgSp.sm, OgSp.lg, OgSp.lg),
    this.decode = true,
    this.upper = true,
    this.upperTo,
    this.top = OgSp.section,
    this.fill,
  });
  final Widget child;
  final String? title;
  final Color? color, fill;
  final EdgeInsets padding;

  /// Titel einblenden (aus, wo nichts animiert werden soll: Verschuettet-Modus).
  final bool decode;

  /// Titel in Grossbuchstaben mit langem Anstrich; sonst wie geschrieben und
  /// kurz angesetzt (`┌─ hessen (bundesland) ───┐`).
  final bool upper;

  /// Gross nur bis zu diesem Zeichen: `SCHNELL-MELDUNG (1 Byte / multi-lang)`.
  final String? upperTo;

  /// Abstand nach oben.
  final double top;

  @override
  Widget build(BuildContext context) {
    final line = color ?? Og.frame;
    final bg = fill ?? (color == null ? null : Og.tint(color!));
    final side = BorderSide(color: line, width: 1.2);
    final cut = upperTo == null || title == null ? -1 : title!.indexOf(upperTo!);
    final t = title == null
        ? null
        : !upper
            ? title!
            : cut < 0
                ? ogUpper(title!)
                : ogUpper(title!.substring(0, cut)) + title!.substring(cut);
    if (t == null) {
      return Container(
        width: double.infinity,
        margin: EdgeInsets.only(top: top),
        padding: padding.copyWith(top: padding.bottom),
        decoration: BoxDecoration(color: bg, border: Border.fromBorderSide(side)),
        child: child,
      );
    }
    // Titelzeile und Kasten: die Linie laeuft durch die Mitte der Titelzeile
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: CustomPaint(
        painter: _BoxPainter(line, bg, MediaQuery.textScalerOf(context).scale(OgType.title) * .6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TitleLine(t, color: color ?? Og.text, line: line, lead: upper ? 24 : 8, decode: decode),
          Padding(padding: padding, child: child),
        ]),
      ),
    );
  }
}

/// Seiten und Boden eines Kastens; oben zeichnet [TitleLine] die Linie.
class _BoxPainter extends CustomPainter {
  _BoxPainter(this.line, this.fill, this.y);
  final Color line;
  final Color? fill;

  /// Hoehe der oberen Linie (Mitte der Titelzeile).
  final double y;

  @override
  void paint(Canvas c, Size s) {
    if (fill != null) c.drawRect(Rect.fromLTRB(0, y, s.width, s.height), Paint()..color = fill!);
    c.drawPath(
        Path()
          ..moveTo(.6, y)
          ..lineTo(.6, s.height - .6)
          ..lineTo(s.width - .6, s.height - .6)
          ..lineTo(s.width - .6, y),
        Paint()
          ..color = line
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_BoxPainter o) => o.line != line || o.fill != fill || o.y != y;
}

/// Ueberschrift auf einer Linie: `── TITEL ───────`.
class TitleLine extends StatelessWidget {
  const TitleLine(this.text, {super.key, this.color = Og.text, this.line = Og.frame, this.lead = 24, this.decode = true, this.head = false});
  final String text;
  final Color color, line;

  /// Laenge des Strichs vor dem Titel.
  final double lead;
  final bool decode;

  /// Groesse des Seitenkopfs statt des Kastentitels.
  final bool head;

  @override
  Widget build(BuildContext context) {
    final style = head ? ogHead(color) : ogTitle(color);
    final scaler = MediaQuery.textScalerOf(context);
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1)
      ..layout();
    final w = tp.width;
    tp.dispose();
    return CustomPaint(
      painter: _DashPainter(line, lead, w + 16),
      child: Container(
        height: scaler.scale(style.fontSize!) * 1.2,
        alignment: Alignment.centerLeft,
        padding: EdgeInsets.only(left: lead + 8, right: 16),
        child: decode ? DecodeText(text, style: style, speed: 4) : Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      ),
    );
  }
}

/// Linie in der Mitte mit einer Luecke fuer den Titel.
class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.lead, this.gap);
  final Color color;
  final double lead, gap;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    final y = s.height / 2;
    c.drawLine(Offset(0, y), Offset(lead, y), p);
    if (lead + gap < s.width) c.drawLine(Offset(lead + gap, y), Offset(s.width, y), p);
  }

  @override
  bool shouldRepaint(_DashPainter o) => o.color != color || o.lead != lead || o.gap != gap;
}

/// Knopf: `[ AKTION ]` in einem duennen Kasten.
/// * neutral (ohne [color]): durchsichtig, Rahmen grau, Text weiss
/// * [color]: Rahmen und Text in der Farbe auf getoentem Grund
/// * [selected]: `■ WAHL` auf getoentem Grund (Akzent oder [color])
/// * [filled]: volle Flaeche (nur die Hauptaktion einer Seite)
/// Die Tippflaeche ist immer mindestens 48 hoch, der Kasten 34.
class OgButton extends StatelessWidget {
  const OgButton(
    this.label, {
    super.key,
    required this.onTap,
    this.filled = false,
    this.selected = false,
    this.color,
    this.minHeight = 34,
    this.semantic,
    this.upper = true,
    this.plain = false,
    this.tab = false,
    this.outline = false,
    this.bare = false,
  });
  final String label;
  final VoidCallback? onTap;
  final bool filled, selected;
  final Color? color;
  final double minHeight;
  final String? semantic;

  /// Grossbuchstaben; aus fuer kleine Knoepfe wie `[ abbrechen ]`.
  final bool upper;

  /// Nur Text ohne Kasten (`[ beenden: lange druecken ]`).
  final bool plain;

  /// Reiter: ohne Klammern, inaktiv grau (`NOTRUF`).
  final bool tab;

  /// Farbiger Rahmen, aber weisser Text ohne Grund.
  final bool outline;

  /// Ohne eckige Klammern (`RETTER-SUCHMODUS`).
  final bool bare;

  /// "senden" -> "[ SENDEN ]"; schon geklammerte Texte bleiben.
  /// Gewaehlt: "■ LEISE".
  static String bracket(String label, {bool selected = false}) {
    final t = label.trim();
    if (t.isEmpty || t == '...' || t.length <= 2) return t;
    final inner = t.startsWith('[') && t.endsWith(']') ? t.substring(1, t.length - 1).trim() : t;
    return selected ? '■ $inner' : '[ $inner ]';
  }

  @override
  Widget build(BuildContext context) {
    final accent = OgScope.of(context).accent;
    final neutral = color == null || color == Og.text || color == Og.mid;
    final c = neutral ? accent : color!;
    final raw = tab
        ? label
        : bare
            ? (label.endsWith(']') ? label.replaceAll(RegExp(r'^\[\s*|\s*\]$'), '') : label)
            : bracket(label, selected: selected);
    // `(3s)` bleibt klein
    final text = upper ? ogUpper(raw).replaceAll('(3S)', '(3s)') : raw;
    final tinted = filled || selected || (!neutral && !outline);
    final fg = filled
        ? Og.onLamp
        : plain
            ? (neutral ? Og.mid : c)
            : tab
                ? (selected ? c : Og.mid)
                : outline
                    ? Og.text
                    : selected && neutral
                        ? Og.text
                        : neutral
                            ? (color == Og.mid ? Og.mid : Og.text)
                            : c;
    final border = tinted || outline ? c : Og.frame;
    return Semantics(
      button: true,
      selected: tab ? selected : null,
      label: semantic,
      child: InkWell(
        onTap: onTap,
        child: Container(
          // Tippflaeche mindestens 48 (Punkt 11), Kasten darin wie in der Vorlage
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: plain ? 0 : tab ? 6 : 10, vertical: OgSp.xs),
            decoration: plain
                ? null
                : BoxDecoration(
                    color: filled ? (c == Og.accents['phosphor'] ? Og.lamp : c) : tinted ? Og.tint(c) : null,
                    border: Border.all(color: border, width: tinted ? 1.4 : 1.2),
                  ),
            // nie umbrechen: lieber etwas kleiner
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(text, maxLines: 1, softWrap: false, style: ogButton(fg)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Knopf nur so breit wie sein Text, linksbuendig (`[ aktualisieren ]`).
class OgLeft extends StatelessWidget {
  const OgLeft(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: OgSp.md,
        children: [for (final c in children) IntrinsicWidth(child: c)],
      );
}

/// Haken-Zeile: `[x] text`. [on] gruen (oder [color]), sonst weiss.
class OgTick extends StatelessWidget {
  const OgTick(this.label, this.on, {super.key, this.onTap, this.sub, this.color, this.mark = 'x', this.arrow = false, this.trailing});
  final String label;
  final bool on;
  final VoidCallback? onTap;
  final String? sub;
  final Color? color;
  final String mark;

  /// Auswahl mit Pfeil davor (`> [x] deutsch`), die ganze Zeile farbig.
  final bool arrow;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = color ?? OgScope.of(context).accent;
    final box = '[${on ? mark : ' '}] ';
    return Semantics(
      toggled: onTap == null ? null : on,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: arrow ? 28 : onTap == null ? 28 : 30),
          child: Row(children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(children: [
                      if (arrow) TextSpan(text: on ? '> ' : '  '),
                      TextSpan(text: box, style: on ? TextStyle(color: c) : null),
                      TextSpan(text: label),
                    ]),
                    style: ogStyle(13, arrow && on ? c : Og.text),
                  ),
                  if (sub != null)
                    Padding(
                      padding: EdgeInsets.only(left: 4 * OgType.body * Og.charWidth),
                      child: Text(sub!, style: ogMeta(Og.mid)),
                    ),
                ],
              ),
            ),
            ?trailing,
          ]),
        ),
      ),
    );
  }
}

/// Punkt-Liste: `- text`, Folgezeilen eingerueckt.
class OgBullet extends StatelessWidget {
  const OgBullet(this.text, {super.key, this.color = Og.text, this.mark = '-'});
  final String text, mark;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$mark ', style: ogStyle(13, color)),
        Expanded(child: Text(text, style: ogStyle(13, color))),
      ]);
}

/// Eingabefeld im Kasten: `[ name ]`, davor auf Wunsch eine Beschriftung.
class OgInput extends StatelessWidget {
  const OgInput({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.maxLength,
    this.onSubmitted,
    this.onChanged,
    this.color,
    this.keyboardType,
    this.inputFormatters,
    this.autofocus = false,
    this.obscure = false,
  });
  final TextEditingController controller;

  /// Steht grau im Feld vor dem Text (`[ suche: anna ]`).
  final String? label, hint;
  final int? maxLength;
  final ValueChanged<String>? onSubmitted, onChanged;
  final Color? color;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;

  /// Passwort: Zeichen verdecken, nichts vorschlagen.
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    final a = color ?? OgScope.of(context).accent;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(color: Og.panel.o(.55), border: Border.all(color: Og.frame, width: 1.2)),
        child: Row(children: [
          Text('[ ${label == null ? '' : '$label '}', style: ogStyle(13, label == null ? Og.text : Og.mid)),
          Expanded(
            child: TextField(
              controller: controller,
              maxLength: maxLength,
              autofocus: autofocus,
              obscureText: obscure,
              autocorrect: !obscure,
              enableSuggestions: !obscure,
              onSubmitted: onSubmitted,
              onChanged: onChanged,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              style: ogStyle(13, Og.text),
              cursorColor: a,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                counterText: '',
                hintText: hint,
                hintStyle: ogStyle(13, Og.mid),
                hintMaxLines: 1,
                border: InputBorder.none,
              ),
            ),
          ),
          Text(' ]', style: ogStyle(13, label == null ? Og.text : Og.mid)),
        ]),
      ),
    );
  }
}

/// `[- 4 +]`: Zahl aendern. Die Tippflaechen reichen ueber die Zeichen hinaus.
class OgStepper extends StatelessWidget {
  const OgStepper({super.key, required this.value, required this.onChanged, this.label = '', this.min = 0, this.max = 255, this.plain = false});
  final int value, min, max;
  final ValueChanged<int> onChanged;
  final String label;

  /// Zahl und Plus weiss statt gruen.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final v = plain ? Og.text : a;
    // `[ - 4 +]`: eng wie in der Vorlage, die Tippflaechen reichen darueber hinaus
    Widget tap(String t, int d, List<Widget> row) => Semantics(
          button: true,
          label: '$label $t',
          child: InkWell(
            onTap: () => onChanged((value + d).clamp(min, max)),
            child: Container(
              constraints: const BoxConstraints(minWidth: 38, minHeight: 30),
              alignment: d < 0 ? Alignment.centerRight : Alignment.centerLeft,
              child: Row(mainAxisSize: MainAxisSize.min, children: row),
            ),
          ),
        );
    Text part(String t, [Color c = Og.text]) => Text(t, style: ogStyle(13, c));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      tap('-', -1, [part('[ '), part('-')]),
      tap('+', 1, [part(' $value ', v), part('+', v), part(' ]')]),
    ]);
  }
}

/// Balken aus Kaestchen und Punkten: `[■■■■■■■■··]`, genau eine Zeichenbreite
/// je Kaestchen. [big] ohne Klammern und so hoch wie eine Zeile (Peilung).
class OgMeter extends StatelessWidget {
  const OgMeter({super.key, required this.value, this.cells = 10, this.color, this.size = 13, this.brackets = true, this.dither = false, this.big = false});

  /// 0..1
  final double value;
  final int cells;
  final Color? color;
  final double size;
  final bool brackets, big;

  /// Gerastert statt voll (Download-Balken `▓▓▓░░░`).
  final bool dither;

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
    final fs = MediaQuery.textScalerOf(context).scale(OgType.stage(size));
    final w = fs * Og.charWidth;
    final st = ogStyle(size, dither ? c : Og.mid);
    final bar = SizedBox(
      width: big ? double.infinity : w * cells,
      height: big ? 18 : fs * .9,
      child: CustomPaint(painter: _MeterPainter(n, cells, c, dither, big)),
    );
    return Semantics(
      value: '${(value.clamp(0.0, 1.0) * 100).round()} %',
      child: brackets ? Row(mainAxisSize: MainAxisSize.min, children: [Text('[', style: st), bar, Text(']', style: st)]) : bar,
    );
  }
}

class _MeterPainter extends CustomPainter {
  _MeterPainter(this.n, this.cells, this.color, this.dither, this.big);
  final int n, cells;
  final Color color;
  final bool dither, big;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width / cells;
    final on = Paint()..color = color, off = Paint()..color = big ? color.o(.6) : Og.faint;
    if (dither) {
      // Schachbrett aus 2er-Punkten, links dicht, rechts blass
      final path = Path(), rest = Path();
      for (var y = 0, r = 0; y + 1.4 <= s.height; y += 2, r++) {
        for (var x = (r.isEven ? 0.0 : 2.0); x < s.width - 1; x += 4) {
          (x < n * w ? path : rest).addRect(Rect.fromLTWH(x, y.toDouble(), 1.7, 1.7));
        }
      }
      c.drawRect(Rect.fromLTWH(0, 0, n * w, s.height), Paint()..color = color.o(.45));
      c.drawPath(path, on);
      c.drawPath(rest, off);
      return;
    }
    final side = big ? w * .74 : w * .84, h = big ? s.height : side * 1.05;
    for (var i = 0; i < cells; i++) {
      final cx = (i + .5) * w, cy = s.height / 2;
      if (i < n) {
        c.drawRect(Rect.fromCenter(center: Offset(cx, cy), width: side, height: h), on);
      } else if (big && n > 0 && i < n + 2) {
        // Uebergang wie in der Vorlage: zwei gepunktete Kaestchen
        final r = Rect.fromCenter(center: Offset(cx, cy), width: side, height: h);
        for (var y = r.top + 1; y < r.bottom; y += 3) {
          c.drawRect(Rect.fromLTWH(r.left, y, 1.2, 1.6), on);
          c.drawRect(Rect.fromLTWH(r.right - 1.2, y, 1.2, 1.6), on);
        }
        for (var x = r.left + 1; x < r.right - 1; x += 3) {
          c.drawRect(Rect.fromLTWH(x, r.top, 1.6, 1.2), on);
          c.drawRect(Rect.fromLTWH(x, r.bottom - 1.2, 1.6, 1.2), on);
        }
      } else {
        c.drawCircle(Offset(cx, cy), 1, off);
      }
    }
  }

  @override
  bool shouldRepaint(_MeterPainter o) => o.n != n || o.cells != cells || o.color != color;
}

/// Kasten im Chat: runde Ecken, die Titelzeile liegt auf einer Linie quer
/// durch den Kasten: `─ [?] UMFRAGE: grillen? ───`.
class OgCard extends StatelessWidget {
  const OgCard({super.key, required this.mark, required this.title, required this.child});

  /// Zeichen in eckigen Klammern (gruen).
  final String mark, title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final head = TextSpan(children: [TextSpan(text: '[$mark] ', style: ogTitle(a)), TextSpan(text: title)], style: ogTitle(Og.text));
    final tp = TextPainter(text: head, textDirection: TextDirection.ltr, textScaler: MediaQuery.textScalerOf(context), maxLines: 1)..layout();
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Og.frame, width: 1.2), borderRadius: BorderRadius.circular(5)),
      padding: const EdgeInsets.only(top: 11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        CustomPaint(
          painter: _DashPainter(Og.frame, 17, tp.width + 16),
          child: Padding(
            padding: const EdgeInsets.only(left: 25, right: 14),
            child: Text.rich(head, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(14, 7, 14, 13), child: child),
      ]),
    );
  }
}

/// Zeile, die eine Unterseite oeffnet: `> sprache & audio`.
class OgLink extends StatelessWidget {
  const OgLink(this.label, {super.key, required this.onTap, this.trailing, this.color});
  final String label;
  final VoidCallback onTap;

  /// Kurzer Zustand rechts, grau.
  final String? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(children: [
              Text('> ', style: ogStyle(13, color ?? OgScope.of(context).accent)),
              Expanded(child: Text(label, style: ogStyle(13, Og.text))),
              if (trailing != null) Text(trailing!, style: ogMeta(Og.mid)),
            ]),
          ),
        ),
      );
}

/// Drei Sekunden gedrueckt halten: fuer alles, was nicht aus Versehen
/// passieren darf (Notruf, alles loeschen, Verschuettet-Modus beenden).
/// [builder] bekommt den Fortschritt 0..1.
class HoldArea extends StatefulWidget {
  const HoldArea({super.key, required this.onHold, required this.builder, required this.label});
  final VoidCallback onHold;
  final Widget Function(BuildContext context, double progress) builder;
  final String label;

  static const time = Duration(seconds: 3);

  @override
  State<HoldArea> createState() => _HoldAreaState();
}

class _HoldAreaState extends State<HoldArea> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: HoldArea.time);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.label,
        onLongPress: widget.onHold,
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          gestures: {
            LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(duration: HoldArea.time),
              (g) => g
                ..onLongPressDown = ((_) => _c.forward(from: 0))
                ..onLongPressCancel = _c.reset
                ..onLongPressUp = _c.reset
                ..onLongPress = () {
                  HapticFeedback.heavyImpact();
                  widget.onHold();
                },
            ),
          },
          child: AnimatedBuilder(animation: _c, builder: (context, _) => widget.builder(context, _c.value)),
        ),
      );
}

/// Knopf, der drei Sekunden gehalten werden muss; fuellt sich dabei.
class OgHoldButton extends StatelessWidget {
  const OgHoldButton(this.label, {super.key, required this.onHold, this.color = Og.red, this.plain = false});
  final String label;
  final VoidCallback onHold;
  final Color color;
  final bool plain;

  @override
  Widget build(BuildContext context) => HoldArea(
        label: label,
        onHold: onHold,
        builder: (context, p) => Stack(alignment: Alignment.center, children: [
          OgButton(label, color: plain ? null : color, plain: plain, upper: !plain, onTap: null),
          if (p > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 7,
              child: Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: p, child: Container(height: 3, color: color))),
            ),
        ]),
      );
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
