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
    const bg = Color(0xFF000000), num = Color(0xFF333333), fn = Color(0xFFA5A5A5), op = Color(0xFFFF9F0A);
    const font = TextStyle(fontFamily: 'Roboto', fontFamilyFallback: ['Helvetica', 'Arial', 'sans-serif']);
    return ColoredBox(
      color: bg,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(calc.display,
                        key: const ValueKey('calc-display'),
                        style: font.copyWith(color: Colors.white, fontSize: 72, fontWeight: FontWeight.w300)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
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
                              child: GestureDetector(
                                onTap: () => _press(k),
                                child: Container(
                                  height: 72,
                                  alignment: k == '0' ? Alignment.centerLeft : Alignment.center,
                                  padding: k == '0' ? const EdgeInsets.only(left: 28) : null,
                                  decoration: BoxDecoration(
                                    color: '÷×−+='.contains(k)
                                        ? op
                                        : 'C±%'.contains(k)
                                            ? fn
                                            : num,
                                    borderRadius: BorderRadius.circular(36),
                                  ),
                                  child: Text(k,
                                      style: font.copyWith(
                                          color: 'C±%'.contains(k) ? Colors.black : Colors.white, fontSize: 30)),
                                ),
                              ),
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
}

/// Rechenwerk wie ein einfacher Tischrechner (Eingabe -> Operator -> Eingabe -> =).
class Calculator {
  String display = '0';
  double? _acc;
  String? _op;
  bool _fresh = true;

  /// Ziffern seit dem letzten Operator, "=" oder "C" (fuer den Code).
  String typed = '';

  void press(String k) {
    switch (k) {
      case 'C':
        display = '0';
        _acc = null;
        _op = null;
        _fresh = true;
        typed = '';
      case '±':
        if (display != '0') display = display.startsWith('-') ? display.substring(1) : '-$display';
      case '%':
        display = _fmt(_val / 100);
        _fresh = true;
      case '÷' || '×' || '−' || '+':
        if (_op != null && !_fresh) {
          display = _fmt(_apply(_acc!, _val, _op!));
        }
        _acc = _val;
        _op = k;
        _fresh = true;
        typed = '';
      case '=':
        if (_op != null) {
          display = _fmt(_apply(_acc!, _val, _op!));
          _acc = null;
          _op = null;
        }
        _fresh = true;
        typed = '';
      case '.':
        if (_fresh) {
          display = '0.';
          _fresh = false;
        } else if (!display.contains('.')) {
          display = '$display.';
        }
      default:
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
