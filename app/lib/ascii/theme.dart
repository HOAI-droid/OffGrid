import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Farben und Schrift von OffGrid, gemessen an den Bildvorlagen: heller
/// Monospace-Text auf fast schwarzem Grund, graugruene Rahmen, weisse Titel;
/// Farbe nur nach Funktion (gruen = aktiv/sicher, amber = Suche/Hinweis,
/// rot = SOS/Gefahr, blau = Wasser).
class Og {
  // --- Flaechen ---------------------------------------------------------
  /// Grund aller Seiten.
  static const bg = Color(0xFF070C0A);

  /// Eingehende Blasen, Eingabefelder, kleine Tasten.
  static const panel = Color(0xFF1B221D);

  /// Eigene Blasen, Hinweis-Kasten.
  static const panelActive = Color(0xFF243128);

  /// Kleine Tasten in der Eingabezeile (`:)`, `+`).
  static const chip = Color(0xFF2B352F);

  /// Zustands-Kasten (`● MESH RELAY STATUS`).
  static const panelInfo = Color(0xFF17211D);

  /// Grund von SOS-, Gefahren- und Loesch-Elementen.
  static const redBg = Color(0xFF34110F);

  // --- Rahmen -----------------------------------------------------------
  /// Rahmen von Kaesten, Knoepfen und Blasen.
  static const frame = Color(0xFF5F6B66);

  /// Trennlinien ueber die ganze Breite (Statuszeile, Kopf, Navigation).
  static const line = Color(0xFF46504C);

  // --- Text -------------------------------------------------------------
  /// Lesetext, Titel, Beschriftungen.
  static const text = Color(0xFFF0F4F2);
  static const bright = text;

  /// Metadaten, Koordinaten, Untertitel, Statuszeile.
  static const mid = Color(0xFFA3ABA7);
  static const dim = mid;

  /// Leere Balkenpunkte und Linien (kein Lesetext).
  static const faint = Color(0xFF5A6561);

  /// Helle Flaeche der Hauptaktion (`[ FERTIG & STARTEN ]`).
  static const lamp = Color(0xFF3DFF88);
  static const onLamp = Color(0xFF07391C);

  // --- Funktionsfarben (bleiben bei jedem Farbschema gleich) -------------
  /// SOS, verschuettet, Gefahr, Sperrung, Loeschen.
  static const red = Color(0xFFF25549);

  /// Wartet, Suche, Peilung, Sammelpunkt.
  static const amber = Color(0xFFFFB02E);

  /// Wasser auf der Karte.
  static const water = Color(0xFF6FA8C8);

  /// JetBrains Mono, schmal gestellt (tools/build_font.py).
  static const font = 'JetBrainsMonoNarrow';

  /// Akzentfarben zum Umschalten (unter ich); ersetzen nur das Gruen, nie
  /// Rot, Amber und Blau der Funktionen.
  static const accents = <String, Color>{
    'phosphor': Color(0xFF52EE86),
    'amber': Color(0xFFFFB020),
    'cyan': Color(0xFF5FD7FF),
    'magenta': Color(0xFFFF6AD5),
    'eis': Color(0xFFE6E6E6),
  };

  /// Dunkle Flaeche in einer Funktionsfarbe (gewaehlt, aktive Aktion).
  static Color tint(Color c) => c == red ? redBg : Color.alphaBlend(c.o(.18), bg);

  /// Zweitfarben fuer Profil-Logos.
  static const hues = [
    Color(0xFF5F7DFF),
    Color(0xFFFF6A8A),
    Color(0xFFB48CFF),
    Color(0xFFFFCF5F),
    Color(0xFF4FD1C5),
    Color(0xFFFF8F4F),
  ];

  /// Breite eines Zeichens relativ zur Schriftgroesse (schmaler Schnitt).
  static const charWidth = .492;

  /// ASCII-Grafik (Logos, Fotos) rechnet mit 0,6 breiten Zeichen: so bleiben
  /// Kreise rund. [artSpacing] gleicht den schmalen Schnitt aus.
  static const artWidth = .6;
  static double artSpacing(double size) => size * (artWidth - charWidth);
}

/// Schriftskala, gemessen an den Bildvorlagen. [ogStyle] hebt jede Groesse auf
/// die naechste Stufe; Rollen haben eigene Funktionen ([ogTitle], [ogButton],
/// [ogMeta], [ogMicro], [ogHead], [ogHero]).
/// "grosse Schrift" (unter ich) hebt alles auf 125 %.
class OgType {
  static const meta = 14.5, status = 15.5, body = 16.5, title = 17.0, head = 19.0, hero = 27.0;

  /// Kleinste Lesestufe.
  static const micro = meta, small = meta;
  static const button = body;
  static const big = hero;

  /// Alle Stufen (fuer Tests).
  static const all = [meta, status, body, title, head, hero];

  /// Einzelgroessen auf die Stufen heben (ASCII-Grafik unter 8 bleibt).
  static double stage(double s) => s < 8
      ? s
      : s <= 11
          ? meta
          : s <= 16.5
              ? body
              : hero;
}

const _features = [
  FontFeature.disable('liga'),
  FontFeature.disable('calt'),
  // Zahlen fluchten: Live-Werte verschieben weder Text noch Rahmen
  FontFeature.tabularFigures(),
];

TextStyle _style(double size, Color color, FontWeight w, double height) => TextStyle(
      fontFamily: Og.font,
      fontFamilyFallback: const ['monospace'],
      fontSize: size,
      height: height,
      color: color == Og.faint ? Og.dim : color,
      fontWeight: w,
      letterSpacing: 0,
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
  return _style(s, color, bold ? FontWeight.w700 : FontWeight.w400, height ?? (s < 8 ? 1.0 : s >= OgType.hero ? 1.15 : 1.3));
}

/// `!! S O S !!`, grosse Seitentitel (`> mesh & nodes`), Peil-Distanz.
TextStyle ogHero(Color c) => _style(OgType.hero, c, FontWeight.w700, 1.15);

/// Titel im Seitenkopf (`┌── CHAT ───┐`).
TextStyle ogHead(Color c) => _style(OgType.head, c, FontWeight.w700, 1.15);

/// Titel auf Rahmenlinien.
TextStyle ogTitle(Color c) => _style(OgType.title, c, FontWeight.w700, 1.2);

/// Knoepfe in eckigen Klammern.
TextStyle ogButton(Color c, {double size = OgType.button}) => _style(size, c, FontWeight.w400, 1.2);

/// `12:40 · 44b · >>> gelesen`, Koordinaten, Hops.
TextStyle ogMeta(Color c) => _style(OgType.meta, c, FontWeight.w400, 1.3);

/// Statuszeile oben.
TextStyle ogMicro(Color c) => _style(OgType.status, c, FontWeight.w400, 1.2);

/// Abstaende (4er-Raster).
class OgSp {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0;

  /// Abstand zwischen Abschnitten.
  static const section = 24.0;

  /// Rand jeder Seite (Kaesten bringen ihren Abstand nach oben selbst mit).
  static const page = EdgeInsets.fromLTRB(lg, sm, lg, lg);
}

/// Vorgaben fuer neue Fotos: Breite in Zeichen, Kontrast, Punkte oder ASCII.
class PhotoLook {
  int cols = 64;
  double contrast = 1;
  bool dots = true;

  String save() => '$cols,$contrast,${dots ? 1 : 0}';

  void load(String? s) {
    final p = (s ?? '').split(',');
    if (p.length != 3) return;
    cols = int.tryParse(p[0]) ?? 64;
    contrast = (double.tryParse(p[1]) ?? 1).clamp(.5, 3.0);
    dots = p[2] == '1';
  }
}

final photoLook = PhotoLook();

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
