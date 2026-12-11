import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Farben und Schrift von OffGrid: Monospace-Text auf tiefschwarzem Grund,
/// Bloecke in gedaempftem Dunkelgrau, Akzent nach Funktion (gruen = aktiv/
/// sicher, amber = Suche/Hinweis, rot = SOS/Gefahr).
class Og {
  static const bg = Color(0xFF090B0A);

  /// Flaeche von Bloecken (Panels, Leisten).
  static const panel = Color(0xFF141816);

  /// Rahmen von Bloecken und Knoepfen ohne Funktion.
  static const frame = Color(0xFF59615C);
  static const text = Color(0xFFD8DCD6);
  static const bright = Color(0xFFEEF2EE);
  static const mid = Color(0xFF9AA59C);
  static const dim = Color(0xFF7D8A80);
  static const faint = Color(0xFF4F5A53);
  static const line = Color(0xFF3A423D);
  static const red = Color(0xFFFF5F56);
  static const amber = Color(0xFFFFB347);
  static const font = 'JetBrainsMonoNL';

  /// Akzentfarben zum Umschalten (wie im Prototyp).
  static const accents = <String, Color>{
    'phosphor': Color(0xFF39FF88),
    'amber': Color(0xFFFFB347),
    'cyan': Color(0xFF5FD7FF),
    'magenta': Color(0xFFFF6AD5),
    'eis': Color(0xFFE6E6E6),
  };

  /// Zweitfarben fuer Profil-Logos.
  static const hues = [
    Color(0xFF5F7DFF),
    Color(0xFFFF6A8A),
    Color(0xFFB48CFF),
    Color(0xFFFFCF5F),
    Color(0xFF4FD1C5),
    Color(0xFFFF8F4F),
  ];

  /// Breite eines Zeichens relativ zur Schriftgroesse (JetBrains Mono).
  static const charWidth = 0.6;
}

/// Schriftstufen: klein fuer Status, Zeiten und Technik, Text fuer alles zum
/// Lesen, Titel, gross fuer SOS. Dichtes Terminal-Raster wie in der
/// Stilvorlage; "grosse Schrift" (unter ich) hebt alles auf 125 %.
class OgType {
  static const small = 11.0, body = 13.0, title = 15.0, big = 22.0;

  /// Alte Einzelgroessen auf die Stufen heben (ASCII-Grafik unter 8 bleibt).
  static double stage(double s) => s < 8
      ? s
      : s <= 11
          ? small
          : s <= 14
              ? body
              : s <= 18
                  ? title
                  : s;
}

TextStyle ogStyle(
  double size,
  Color color, {
  bool bold = false,
  double? height,
}) => TextStyle(
  fontFamily: Og.font,
  fontSize: OgType.stage(size),
  height: height,
  // "faint" (2,8:1) ist nur fuer Linien; Text mindestens "dim" (5,6:1)
  color: color == Og.faint ? Og.dim : color,
  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
  letterSpacing: 0,
  fontFeatures: const [
    FontFeature.disable('liga'),
    FontFeature.disable('calt'),
  ],
);

/// Technische Angaben zeigen (Einstellung unter ich): dBm, Takt, Bytes je
/// Paket, Logo-Details, Technik-Block unter mesh aufgeklappt.
bool techInfo = false;

/// Bytes lesbar: "900 b", "48,3 kB".
String sizeText(int bytes) =>
    bytes < 1024 ? '$bytes b' : '${(bytes / 1024).toStringAsFixed(bytes < 10240 ? 1 : 0)} kB';

/// Einstellungen, die in der ganzen App gelten.
class OgSettings extends ChangeNotifier {
  Color _accent = Og.accents['phosphor']!;
  bool _animate = true;
  bool _scanlines = true;

  Color get accent => _accent;
  bool get animate => _animate;
  bool get scanlines => _scanlines;

  set accent(Color c) {
    _accent = c;
    notifyListeners();
  }

  set animate(bool v) {
    _animate = v;
    OgClock.instance.running = v;
    notifyListeners();
  }

  set scanlines(bool v) {
    _scanlines = v;
    notifyListeners();
  }
}

/// Stellt Einstellungen allen Widgets bereit: `OgScope.of(context).accent`.
class OgScope extends InheritedNotifier<OgSettings> {
  const OgScope({super.key, required OgSettings settings, required super.child})
    : super(notifier: settings);

  static OgSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OgScope>()!.notifier!;
}

extension AccentShades on Color {
  /// Akzent mit Deckkraft (0..1), wie `#39ff8855` im Prototyp.
  Color o(double v) => withValues(alpha: v);
}

/// Gemeinsamer Animationstakt: alle Text-Animationen laufen auf denselben "Frames"
/// (10 pro Sekunde). Spart Akku und sieht wie ein Terminal aus.
class OgClock {
  OgClock._();
  static final instance = OgClock._();

  final frame = ValueNotifier<int>(0);
  Timer? _timer;
  bool _started = false, _running = true, _paused = false;

  /// Frames pro Sekunde.
  static const fps = 10;

  /// Animationen an (Einstellung unter ich).
  bool get running => _running;
  set running(bool v) {
    _running = v;
    _update();
  }

  /// Angehalten, solange die App nicht sichtbar ist oder der Durchhalte-Modus laeuft:
  /// dann tickt kein Timer und nichts wird neu gezeichnet.
  bool get paused => _paused;
  set paused(bool v) {
    _paused = v;
    _update();
  }

  void start() {
    _started = true;
    _update();
  }

  void stop() {
    _started = false;
    _update();
  }

  void _update() {
    if (_started && _running && !_paused) {
      _timer ??= Timer.periodic(const Duration(milliseconds: 1000 ~/ fps), (_) => frame.value++);
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }
}

/// Baut neu bei jedem Frame des [OgClock].
class Frames extends StatelessWidget {
  const Frames({super.key, required this.builder});
  final Widget Function(BuildContext context, int frame) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: OgClock.instance.frame,
    builder: (context, f, _) => builder(context, f),
  );
}
