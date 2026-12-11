import 'package:material_ui/material_ui.dart';

/// Taschenrechner-Modus: ein gewoehnlicher, funktionierender Rechner ohne
/// jeden Hinweis auf OffGrid. Zurueck in die App nur mit dem Code: Ziffern
/// eintippen und "=" druecken.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, required this.onCode});

  /// Ziffern, die direkt vor "=" eingetippt wurden; true = Code stimmt.
  final Future<bool> Function(String typed) onCode;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final calc = Calculator();

  Future<void> _press(String k) async {
    final typed = calc.typed;
    if (k == '=' && await widget.onCode(typed)) return;
    if (!mounted) return;
    setState(() => calc.press(k));
  }

  @override
  Widget build(BuildContext context) {
    const keys = [
      ['C', '±', '%', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '−'],
      ['1', '2', '3', '+'],
      ['0', '.', '='],
    ];
    return ColoredBox(
      color: _Calc.bg,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            children: [
              // wie ein Tischrechner: Anzeige direkt ueber den Tasten, freier Platz oben
              const Spacer(),
              // Anzeige: 7-Segment-Ziffern, nicht leuchtende Segmente als blasse 8
              Container(
                height: 116,
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                decoration: BoxDecoration(
                  color: _Calc.lcd,
                  border: Border.all(color: _Calc.edge, width: 1.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SevenSegment(calc.display, key: const ValueKey('calc-display')),
              ),
              const SizedBox(height: 4),
              for (final row in keys)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      for (final k in row)
                        Expanded(
                          flex: k == '0' ? 2 : 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Semantics(
                              button: true,
                              label: k,
                              child: GestureDetector(onTap: () => _press(k), child: _key(k)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _key(String k) {
    final eq = k == '=', op = '÷×−+'.contains(k);
    return Container(
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: eq ? _Calc.amber : _Calc.keyFill,
        border: Border.all(color: eq ? _Calc.amber : _Calc.edge, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        k == '±' ? '+/-' : k,
        style: TextStyle(
          fontFamily: 'JetBrainsMono',
          fontSize: k == '±' ? 22 : 26,
          fontWeight: FontWeight.w600,
          color: eq ? _Calc.bg : (op ? _Calc.amber : _Calc.label),
        ),
      ),
    );
  }
}

/// Farben des Rechners (wie ein schlichter Tischrechner mit LCD).
class _Calc {
  static const bg = Color(0xFF0C0F0E);
  static const keyFill = Color(0xFF1E2421);
  static const edge = Color(0xFF353E39);
  static const label = Color(0xFFE6ECE9);
  static const amber = Color(0xFFFFB020);
  static const lcd = Color(0xFF111714);
  static const lit = Color(0xFFCFF5DC);
  static const ghost = Color(0xFF1F2A24);
}

/// Anzeige aus 7-Segment-Ziffern, rechtsbuendig; freie Stellen zeigen eine
/// blasse 8 wie ein echtes LCD. Kennt 0-9, "-", "." und "Error".
class SevenSegment extends StatelessWidget {
  const SevenSegment(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    liveRegion: true,
    child: CustomPaint(size: Size.infinite, painter: _SegPainter(text)),
  );
}

class _SegPainter extends CustomPainter {
  _SegPainter(this.text);
  final String text;

  // Segmente: a oben, b rechts oben, c rechts unten, d unten, e links unten, f links oben, g Mitte
  static const _map = {
    '0': 'abcdef',
    '1': 'bc',
    '2': 'abged',
    '3': 'abgcd',
    '4': 'fgbc',
    '5': 'afgcd',
    '6': 'afgedc',
    '7': 'abc',
    '8': 'abcdefg',
    '9': 'abcdfg',
    '-': 'g',
    'E': 'afged',
    'r': 'eg',
    'o': 'cdeg',
    ' ': '',
  };

  @override
  void paint(Canvas canvas, Size size) {
    // Zeichen in Stellen zerlegen; "." gehoert als Punkt zur Stelle davor
    final cells = <(String, bool)>[];
    for (final ch in text.split('')) {
      if (ch == '.') {
        if (cells.isEmpty) {
          cells.add(('0', true));
        } else {
          cells[cells.length - 1] = (cells.last.$1, true);
        }
      } else {
        cells.add((_map.containsKey(ch) ? ch : ' ', false));
      }
    }
    final n = cells.length < 8 ? 8 : cells.length;
    final all = [for (var i = 0; i < n - cells.length; i++) (' ', false), ...cells];
    final h = size.height;
    var w = h * .52;
    var gap = h * .14;
    if (n * (w + gap) > size.width) {
      final k = size.width / (n * (w + gap));
      w *= k;
      gap *= k;
    }
    final ch = w / .52;
    final top = (h - ch) / 2;
    final t = ch * .095; // Segmentstaerke
    final lit = Paint()..color = _Calc.lit;
    final off = Paint()..color = _Calc.ghost;
    var x = size.width - n * (w + gap) + gap;
    for (final (c, dot) in all) {
      final on = _map[c]!;
      for (final s in 'abcdefg'.split('')) {
        canvas.drawPath(_seg(s, x, top, w, ch, t), on.contains(s) ? lit : off);
      }
      // Dezimalpunkt
      canvas.drawRect(Rect.fromLTWH(x + w + gap * .2, top + ch - t, t, t), dot ? lit : off);
      x += w + gap;
    }
  }

  /// Ein Segment als Sechseck, leicht schraeg wie ein LCD.
  static Path _seg(String s, double x, double y, double w, double h, double t) {
    final m = h / 2, k = t / 2, sl = .08 * h, gp = t * .35; // gp: Fuge zwischen Segmenten
    double sx(double px, double py) => px + sl * (1 - (py - y) / h);
    Path hor(double cy) => Path()
      ..moveTo(sx(x + k + gp, cy), cy)
      ..lineTo(sx(x + t + gp, cy - k), cy - k)
      ..lineTo(sx(x + w - t - gp, cy - k), cy - k)
      ..lineTo(sx(x + w - k - gp, cy), cy)
      ..lineTo(sx(x + w - t - gp, cy + k), cy + k)
      ..lineTo(sx(x + t + gp, cy + k), cy + k)
      ..close();
    Path ver(double cx, double y0, double y1) => Path()
      ..moveTo(sx(cx, y0 + k + gp), y0 + k + gp)
      ..lineTo(sx(cx + k, y0 + t + gp), y0 + t + gp)
      ..lineTo(sx(cx + k, y1 - t - gp), y1 - t - gp)
      ..lineTo(sx(cx, y1 - k - gp), y1 - k - gp)
      ..lineTo(sx(cx - k, y1 - t - gp), y1 - t - gp)
      ..lineTo(sx(cx - k, y0 + t + gp), y0 + t + gp)
      ..close();
    return switch (s) {
      'a' => hor(y + k),
      'g' => hor(y + m),
      'd' => hor(y + h - k),
      'f' => ver(x + k, y, y + m),
      'b' => ver(x + w - k, y, y + m),
      'e' => ver(x + k, y + m, y + h),
      _ => ver(x + w - k, y + m, y + h),
    };
  }

  @override
  bool shouldRepaint(_SegPainter o) => o.text != text;
}

/// Rechenwerk wie ein normaler Taschenrechner: Punkt vor Strich
/// (5 + 2 × 3 = 11), Zwischenergebnisse erscheinen beim Druck auf einen Operator.
class Calculator {
  String display = '0';
  bool _fresh = true;

  /// Offene Rechnung: Zahl, Operator, Zahl, Operator, ...
  final _st = <Object>[];

  /// Zuletzt wurde ein Operator gedrueckt (ein weiterer ersetzt ihn).
  bool _opLast = false;

  /// Ziffern seit dem letzten Operator, "=" oder "C" (fuer den Code).
  String typed = '';

  static bool _high(String op) => op == '×' || op == '÷';

  /// Rechnet die offene Rechnung von hinten zusammen; mit [onlyHigh] nur
  /// Mal und Geteilt (Strichrechnungen bleiben offen).
  void _reduce({bool onlyHigh = false}) {
    while (_st.length >= 3) {
      final op = _st[_st.length - 2] as String;
      if (onlyHigh && !_high(op)) break;
      final b = _st.removeLast() as double;
      _st.removeLast();
      final a = _st.removeLast() as double;
      _st.add(_apply(a, b, op));
    }
  }

  void press(String k) {
    switch (k) {
      case 'C':
        display = '0';
        _st.clear();
        _opLast = false;
        _fresh = true;
        typed = '';
      case '±':
        if (display != '0') display = display.startsWith('-') ? display.substring(1) : '-$display';
        _opLast = false;
      case '%':
        display = _fmt(_val / 100);
        _opLast = false;
        _fresh = true;
      case '÷' || '×' || '−' || '+':
        if (_opLast && _st.isNotEmpty) {
          _st.removeLast();
        } else {
          _st.add(_val);
        }
        _reduce(onlyHigh: _high(k));
        display = _fmt(_st.last as double);
        _st.add(k);
        _opLast = true;
        _fresh = true;
        typed = '';
      case '=':
        if (_st.isNotEmpty) {
          if (_opLast) {
            _st.removeLast();
          } else {
            _st.add(_val);
          }
          _reduce();
          display = _fmt(_st.last as double);
          _st.clear();
        }
        _opLast = false;
        _fresh = true;
        typed = '';
      case '.':
        _opLast = false;
        if (_fresh) {
          display = '0.';
          _fresh = false;
        } else if (!display.contains('.')) {
          display = '$display.';
        }
      default:
        _opLast = false;
        typed = typed.length >= 16 ? typed : '$typed$k';
        if (_fresh || display == '0') {
          display = k;
          _fresh = false;
        } else if (display.replaceAll(RegExp(r'[-.]'), '').length < 12) {
          display = '$display$k';
        }
    }
  }

  double get _val => double.tryParse(display) ?? 0;

  static double _apply(double a, double b, String op) => switch (op) {
    '+' => a + b,
    '−' => a - b,
    '×' => a * b,
    _ => b == 0 ? double.nan : a / b,
  };

  static String _fmt(double v) {
    if (v.isNaN || v.isInfinite) return 'Error';
    if (v == v.roundToDouble() && v.abs() < 1e12) return v.toInt().toString();
    var s = v.toStringAsPrecision(10);
    if (s.contains('e')) return s;
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    return s;
  }
}
