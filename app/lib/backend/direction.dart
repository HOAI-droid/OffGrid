import 'dart:math' as math;

/// Zustand des Peilers.
enum Peil {
  /// noch keine Richtung: einmal im Kreis drehen
  start,

  /// dreht sich gerade, sammelt Messungen je Richtung
  turning,

  /// gedreht, aber kein Unterschied zwischen den Richtungen: naeher ran, nochmal
  unclear,

  /// Richtung bekannt: dem Pfeil folgen
  guiding,

  /// beim Gehen deutlich schwaecher geworden: Richtung nochmal pruefen
  recheck,
}

/// Grober Richtungspfeil zu einem Bluetooth-Signal, nur aus Signalstaerke und Kompass.
///
/// Bluetooth kennt keine Richtung. Haelt man das Handy vor die Brust und dreht
/// sich einmal im Kreis, schirmt der eigene Koerper das Signal von hinten ab:
/// es ist dort am staerksten, wohin man schaut (wie bei der Fuchsjagd). Die
/// Messungen werden je 30°-Abschnitt gemittelt; ein Kosinus durch alle
/// Abschnitte ergibt die Richtung (robust gegen Rauschen und Ausreisser).
///
/// Beim Gehen wird nachgefuehrt: Faellt das Signal deutlich unter den besten
/// Wert seit dem Drehen, soll man die Richtung nochmal pruefen.
class DirectionFinder {
  DirectionFinder({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final DateTime Function() _clock;

  static const sectors = 12;
  static const width = 360 / sectors;

  /// So viel muss man sich gedreht haben (Grad) ...
  static const turnNeeded = 330.0;

  /// ... und in so vielen Abschnitten muss gemessen sein.
  static const sectorsNeeded = 10;

  /// Unter diesem Unterschied (dB) zwischen vorne und hinten gibt es keine
  /// verlaessliche Richtung (der Koerper schirmt meist 5–15 dB ab).
  static const minSpread = 3.0;

  /// So weit (dB) unter dem besten Wert seit dem Drehen, ...
  static const dropDb = 6.0;

  /// ... so lange, dann "nochmal pruefen".
  static const dropFor = Duration(seconds: 3);

  Peil state = Peil.start;

  /// Richtung zum Signal (Grad, 0 = Norden, im Uhrzeigersinn), sobald bekannt.
  double? bearing;

  /// Unterschied vorne/hinten beim letzten Drehen (dB).
  double spread = 0;

  /// Bester geglaetteter Wert seit dem Drehen (dBm).
  double? best;

  final _sum = List<double>.filled(sectors, 0);
  final _n = List<int>.filled(sectors, 0);
  double? _last;
  double _turned = 0;
  DateTime? _dropSince;

  /// Wie weit gedreht, 0..1.
  double get progress => math.min(1, _turned.abs() / turnNeeded);

  /// Abschnitte mit Messung.
  int get covered => _n.where((n) => n > 0).length;

  /// Drehen beginnen (auch: nochmal drehen).
  void startTurn() {
    state = Peil.turning;
    _sum.fillRange(0, sectors, 0);
    _n.fillRange(0, sectors, 0);
    _last = null;
    _turned = 0;
    _dropSince = null;
  }

  /// Neue Kompassrichtung (Grad).
  void heading(double h) {
    if (state != Peil.turning) return;
    final l = _last;
    if (l != null) _turned += wrap(h - l);
    _last = h;
  }

  /// Eine Messung der Signalstaerke (roh, dBm) bei Kompassrichtung [h].
  void sample(double h, int dbm) {
    if (state != Peil.turning) return;
    heading(h);
    final i = (norm(h) / width).floor() % sectors;
    _sum[i] += dbm;
    _n[i]++;
    if (_turned.abs() >= turnNeeded && covered >= sectorsNeeded) _finish();
  }

  void _finish() {
    final mean = [for (var i = 0; i < sectors; i++) _n[i] > 0 ? _sum[i] / _n[i] : null];
    // Luecken aus den Nachbarn fuellen
    final m = List<double>.generate(sectors, (i) {
      if (mean[i] != null) return mean[i]!;
      final a = mean[(i - 1) % sectors], b = mean[(i + 1) % sectors];
      return a != null && b != null ? (a + b) / 2 : (a ?? b ?? -100);
    });
    // Kosinus durch alle Richtungen legen (erste Harmonische): nutzt jede
    // Messung, einzelne Ausreisser durch Spiegelungen zaehlen wenig
    final avg = m.reduce((a, b) => a + b) / sectors;
    var x = 0.0, y = 0.0;
    for (var i = 0; i < sectors; i++) {
      final a = (i + .5) * width * math.pi / 180;
      x += (m[i] - avg) * math.cos(a);
      y += (m[i] - avg) * math.sin(a);
    }
    // Unterschied vorne/hinten des angepassten Kosinus (dB)
    spread = 4 * math.sqrt(x * x + y * y) / sectors;
    if (spread < minSpread) {
      state = Peil.unclear;
      bearing = null;
      return;
    }
    bearing = norm(math.atan2(y, x) * 180 / math.pi);
    state = Peil.guiding;
    best = null;
    _dropSince = null;
  }

  /// Geglaettete Signalstaerke beim Gehen (dBm): merkt sich den besten Wert
  /// und meldet [Peil.recheck], wenn es deutlich und anhaltend schwaecher wird.
  void level(double rssi) {
    if (state != Peil.guiding && state != Peil.recheck) return;
    final b = best;
    if (b == null || rssi > b) {
      best = rssi;
      _dropSince = null;
      if (state == Peil.recheck) state = Peil.guiding;
      return;
    }
    if (rssi < b - dropDb) {
      final now = _clock();
      _dropSince ??= now;
      if (now.difference(_dropSince!) >= dropFor) state = Peil.recheck;
    } else {
      _dropSince = null;
      if (state == Peil.recheck && rssi >= b - dropDb / 2) state = Peil.guiding;
    }
  }

  /// Pfeilwinkel relativ zur Blickrichtung (Grad, 0 = geradeaus), sobald bekannt.
  double? arrow(double heading) => bearing == null ? null : wrap(bearing! - heading);

  /// Grad auf 0..360.
  static double norm(double d) => (d % 360 + 360) % 360;

  /// Unterschied auf -180..180.
  static double wrap(double d) {
    final x = norm(d);
    return x > 180 ? x - 360 : x;
  }
}

/// Kompassrichtung (Grad, 0 = Norden) aus Schwerkraft [g] und Magnetfeld [m]
/// (beide in Geraete-Koordinaten). Gilt fuer die Richtung, in die man das Handy
/// haelt: flach (oberer Rand) wie aufrecht vor der Brust (Rueckseite).
double? compassHeading(List<double> g, List<double> m) {
  // Osten = Magnetfeld x Schwerkraft, Norden = Schwerkraft x Osten (wie Android)
  final hx = m[1] * g[2] - m[2] * g[1], hy = m[2] * g[0] - m[0] * g[2], hz = m[0] * g[1] - m[1] * g[0];
  final hn = math.sqrt(hx * hx + hy * hy + hz * hz);
  final gn = math.sqrt(g[0] * g[0] + g[1] * g[1] + g[2] * g[2]);
  if (hn < 1e-6 || gn < 1e-6) return null;
  final ex = hx / hn, ey = hy / hn, ez = hz / hn;
  final ax = g[0] / gn, ay = g[1] / gn, az = g[2] / gn;
  final ny = az * ex - ax * ez, nz = ax * ey - ay * ex;
  // Blickrichtung im Geraet: oberer Rand (y) plus Rueckseite (-z)
  final e = ey - ez, n = ny - nz;
  if (e.abs() < 1e-6 && n.abs() < 1e-6) return null;
  return DirectionFinder.norm(math.atan2(e, n) * 180 / math.pi);
}
