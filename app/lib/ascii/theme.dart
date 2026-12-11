import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Farben und Schrift von OffGrid: Monospace-Text auf tiefschwarzem Grund,
/// Bloecke in gedaempftem Dunkelgrau, Akzent nach Funktion (gruen = aktiv/
/// sicher, amber = Suche/Hinweis, rot = SOS/Gefahr).
class Og {
  // --- Flaechen ---------------------------------------------------------
  /// bgCanvas: Grund aller Seiten.
  static const bg = Color(0xFF090B0A);

  /// bgSurface: neutrale Flaechen (eingehende Blasen, inaktive Knoepfe, Info).
  static const panel = Color(0xFF141816);

  /// bgSurfaceActive: hervorgehoben (eigene Blasen, aktive Auswahl, Fokus).
  static const panelActive = Color(0xFF1A231E);

  /// accentDangerBg: Grund von SOS-, Gefahren- und Loesch-Elementen.
  static const redBg = Color(0xFF240D10);

  // --- Rahmen -----------------------------------------------------------
  /// borderNeutral: neutrale Rahmen, Trennlinien, inaktive Knoepfe.
  static const line = Color(0xFF2C3430);
  static const frame = line;

  /// borderPhosphor zum gruenen Akzent; andere Farbschemata: [borderOf].
  static const borderPhosphor = Color(0xFF2D8A56);

  // --- Text -------------------------------------------------------------
  /// textPrimary: Lesetext, Werte, aktive Beschriftungen.
  static const text = Color(0xFFE6ECE9);
  static const bright = text;

  /// textSecondary: Metadaten, Koordinaten, Fingerabdruecke, Untertitel.
  static const mid = Color(0xFF8A9691);
  static const dim = mid;

  /// textMuted: Deaktiviertes, Platzhalter, leere Balkenpunkte (kein Lesetext).
  static const faint = Color(0xFF4E5A55);

  // --- Funktionsfarben (bleiben bei jedem Farbschema gleich) -------------
  /// accentDanger: SOS, verschuettet, Gefahr, Sperrung, Loeschen.
  static const red = Color(0xFFFF3B4E);

  /// accentAmber: wartet, Suche, Peilung, Sammelpunkt.
  static const amber = Color(0xFFFFB020);

  static const font = 'JetBrainsMono';

  /// Akzentfarben zum Umschalten (unter ich); ersetzen nur accentPhosphor und
  /// borderPhosphor, nie Rot und Amber der Funktionen.
  static const accents = <String, Color>{
    'phosphor': Color(0xFF39FF88),
    'amber': Color(0xFFFFB020),
    'cyan': Color(0xFF5FD7FF),
    'magenta': Color(0xFFFF6AD5),
    'eis': Color(0xFFE6E6E6),
  };

  /// Rahmenfarbe zu einem Akzent (phosphor: #2D8A56, sonst gleich abgedunkelt).
  static Color borderOf(Color accent) =>
      accent == accents['phosphor'] ? borderPhosphor : Color.lerp(bg, accent, .52)!;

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

/// Schriftskala des Design-Systems. [ogStyle] hebt jede Groesse auf die
/// naechste Stufe; Rollen mit eigenem Gewicht und Zeichenabstand haben eigene
/// Funktionen ([ogTitle], [ogButton], [ogMeta], [ogMicro], [ogHero]).
/// "grosse Schrift" (unter ich) hebt alles auf 125 %.
class OgType {
  static const micro = 10.0, meta = 11.0, button = 11.5, body = 13.5, title = 13.5, hero = 20.0;

  /// Frueherer Name der kleinsten Lesestufe.
  static const small = micro;
  static const big = hero;

  /// Alle Stufen (fuer Tests).
  static const all = [micro, meta, button, body, hero];

  /// Einzelgroessen auf die Stufen heben (ASCII-Grafik unter 8 bleibt).
  static double stage(double s) => s < 8
      ? s
      : s <= 10
          ? micro
          : s <= 11
              ? meta
              : s <= 12
                  ? button
                  : s <= 17
                      ? body
                      : hero;
}

const _features = [
  FontFeature.disable('liga'),
  FontFeature.disable('calt'),
  // Zahlen fluchten: Live-Werte verschieben weder Text noch Rahmen
  FontFeature.tabularFigures(),
];

TextStyle _style(double size, Color color, FontWeight w, double height, double spacing) => TextStyle(
      fontFamily: Og.font,
      fontFamilyFallback: const ['Fira Code', 'IBM Plex Mono', 'monospace'],
      fontSize: size,
      height: height,
      color: color == Og.faint ? Og.dim : color,
      fontWeight: w,
      letterSpacing: spacing,
      fontFeatures: _features,
    );

/// Text nach Groesse: Stufe aus [OgType.stage], Zeilenhoehe nach Rolle.
TextStyle ogStyle(
  double size,
  Color color, {
  bool bold = false,
  double? height,
}) {
  final s = OgType.stage(size);
  final role = s >= OgType.hero
      ? (1.15, 1.6)
      : s >= OgType.body
          ? (1.40, 0.0)
          : s >= OgType.button
              ? (1.20, 0.0)
              : s >= OgType.meta
                  ? (1.35, 0.3)
                  : s >= OgType.micro
                      ? (1.20, 0.4)
                      : (1.0, 0.0);
  return _style(s, color, bold ? FontWeight.w700 : FontWeight.w400, height ?? role.$1, role.$2);
}

/// textHero: `!! S O S !!`, grosse Titel, Peil-Distanz.
TextStyle ogHero(Color c) => _style(OgType.hero, c, FontWeight.w700, 1.15, 1.6);

/// textTitle: Titel auf Rahmenlinien und in Kopfzeilen.
TextStyle ogTitle(Color c) => _style(OgType.title, c, FontWeight.w700, 1.2, 0.8);

/// textButton: Knoepfe in eckigen Klammern.
TextStyle ogButton(Color c, {double size = OgType.button}) => _style(size, c, FontWeight.w600, 1.2, 0.6);

/// textMeta: `12:40 · 44b · >>> gelesen`, Koordinaten, Hops.
TextStyle ogMeta(Color c) => _style(OgType.meta, c, FontWeight.w400, 1.35, 0.3);

/// textMicro: Statuszeile oben, Navigation unten.
TextStyle ogMicro(Color c, {bool bold = false}) => _style(OgType.micro, c, bold ? FontWeight.w700 : FontWeight.w500, 1.2, 0.4);

/// Abstaende (4er-Raster).
class OgSp {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0;

  /// Rand jeder Seite.
  static const page = EdgeInsets.symmetric(horizontal: lg, vertical: sm);
}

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
