import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import '../backend/direction.dart';
import '../l10n/strings.dart';
import 'sos.dart';

/// Suchmodus fuer Retter: verschuettete Handys in der Naehe nach
/// Signalstaerke, mit Verlauf ("waermer – kaelter") und auf Wunsch einem Ton,
/// der schneller wird, je naeher man kommt (wie ein Lawinensuchgeraet).
///
/// Oben der Peiler: einmal im Kreis drehen, dann zeigt ein Pfeil grob die
/// Richtung ([DirectionFinder]); wird das Signal beim Gehen schwaecher, soll
/// man die Richtung nochmal pruefen. Darunter immer die Signalstaerke.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.store, required this.device});
  final ChatStore store;
  final Device device;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  Timer? _tick;
  bool sound = false;
  DateTime _lastBeep = DateTime(2000);

  /// Angepeiltes Signal (Werbe-Name) und sein Peiler.
  String? _target;
  DirectionFinder? _finder;
  int _seen = 0;

  /// Kompass: geglaettete Richtung; null, solange (noch) keiner meldet.
  double? _heading;
  StreamSubscription<double>? _compass;

  @override
  void initState() {
    super.initState();
    // Bluetooth sucht schnell, solange diese Seite offen ist (kostet Akku)
    widget.store.setSearching(true);
    _compass = widget.device.heading().listen(_onHeading, onError: (_) {});
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) => _onTick());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _compass?.cancel();
    widget.store.setSearching(false);
    super.dispose();
  }

  void _onHeading(double h) {
    final o = _heading;
    // glaetten, ueber 0/360 hinweg
    _heading = o == null ? h : DirectionFinder.norm(o + .35 * DirectionFinder.wrap(h - o));
    _finder?.heading(_heading!);
  }

  /// Ziel: das gewaehlte offene Signal, sonst das staerkste.
  BuriedSignal? _pick(List<BuriedSignal> open) {
    if (open.isEmpty) return null;
    final x = open.where((s) => s.adv == _target).firstOrNull ?? open.first;
    if (x.adv != _target || _finder == null) {
      _target = x.adv;
      _finder = DirectionFinder(clock: widget.store.clock);
      _seen = x.samples;
    }
    return x;
  }

  void _onTick() {
    if (!mounted) return;
    final open = _open(widget.store.backend.buriedNearby);
    final x = _pick(open);
    final f = _finder;
    if (x != null && f != null) {
      // jede neue Messung mit der Richtung, in die man gerade schaut
      if (x.samples != _seen && x.raw != null && _heading != null) f.sample(_heading!, x.raw!);
      _seen = x.samples;
      if (x.rssi != null) f.level(x.rssi!);
    }
    setState(() {});
    if (!sound || open.isEmpty) return;
    // staerkstes offenes Signal: 2 s bei sehr schwach bis 0,3 s ganz nah
    final period = Duration(milliseconds: 2000 - open.first.level * 170);
    final now = DateTime.now();
    if (now.difference(_lastBeep) >= period) {
      _lastBeep = now;
      widget.device.play(beepWav(700 + open.first.level * 80));
    }
  }

  List<BuriedSignal> _open(List<BuriedSignal> all) {
    final s = widget.store;
    return [
      for (final x in all)
        if (s.keyOf(x) == null || s.foundOf(s.keyOf(x)!) == null) x,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final all = s.backend.buriedNearby;
    final open = _open(all);
    final done = [
      for (final x in all)
        if (!open.contains(x)) x,
    ];
    final target = _pick(open);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HatchPanel(
          title: tr.searchTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr.searchInfo, style: ogStyle(11, Og.mid)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: Text(tr.searchCount(open.length), style: ogStyle(11, Og.dim))),
                  OgButton(
                    sound ? tr.searchSoundOn : tr.searchSoundOff,
                    color: Og.amber,
                    selected: sound,
                    minHeight: 30,
                    fontSize: 11,
                    onTap: () => setState(() => sound = !sound),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              if (all.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(tr.searchNone, style: ogStyle(12, Og.faint)),
                ),
              if (target != null)
                _Peiler(
                  signal: target,
                  who: _who(target, s),
                  finder: _finder!,
                  heading: _heading,
                  onTurn: () => setState(() => _finder!.startTurn()),
                ),
              for (final x in [...open, ...done])
                SignalTile(
                  signal: x,
                  store: s,
                  onPick: open.length > 1 && x != target && open.contains(x) ? () => setState(() => _target = x.adv) : null,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

String _who(BuriedSignal x, ChatStore s) {
  final al = s.sosFor(x);
  return x.name ?? (al != null ? sosWho(al, s) : x.adv);
}

/// Pfeil zum angepeilten Signal, darunter die Signalstaerke und was zu tun ist.
class _Peiler extends StatelessWidget {
  const _Peiler({required this.signal, required this.who, required this.finder, required this.heading, required this.onTurn});
  final BuriedSignal signal;
  final String who;
  final DirectionFinder finder;
  final double? heading;
  final VoidCallback onTurn;

  @override
  Widget build(BuildContext context) {
    final f = finder, x = signal;
    final compass = heading != null;
    final arrow = compass ? f.arrow(heading!) : null;
    final near = (x.rssi ?? -100) >= -55;
    final say = !compass
        ? tr.peilNoCompass
        : switch (f.state) {
            Peil.start => tr.peilStart,
            Peil.turning => tr.peilTurning((f.progress * 360).round()),
            Peil.unclear => tr.peilUnclear,
            Peil.guiding => tr.peilGo,
            Peil.recheck => tr.peilRecheck,
          };
    final trend = switch (x.trend) {
      1 => tr.searchWarmer,
      -1 => tr.searchColder,
      _ => tr.searchSteady,
    };
    final warn = f.state == Peil.recheck || f.state == Peil.unclear;
    return HatchPanel(
      title: tr.peilTarget(who),
      color: Og.amber,
      child: Column(
        children: [
          if (compass)
            Semantics(
              label: tr.peilSem,
              value: arrow == null ? '' : '${arrow.round()}°',
              child: SizedBox(
                width: 160,
                height: 160,
                child: CustomPaint(
                  painter: ArrowPainter(
                    angle: arrow,
                    progress: f.state == Peil.turning ? f.progress : null,
                    color: Og.amber,
                    dim: f.state == Peil.recheck,
                  ),
                ),
              ),
            ),
          // Signalstaerke immer direkt unter dem Pfeil
          SizedBox(width: 160, height: 14, child: CustomPaint(painter: _Bars(x.level, Og.amber))),
          const SizedBox(height: 4),
          Text(
            '${tr.signal(tr.strengthWords[x.strength])} · ${(x.rssi ?? -100).round()} dBm',
            textAlign: TextAlign.center,
            style: ogStyle(16, Og.bright, bold: true),
          ),
          Text('${tr.searchDist(formatDistance(x.meters))} · $trend', style: ogStyle(13, x.trend > 0 ? Og.bright : Og.mid)),
          const SizedBox(height: 6),
          Text(
            say,
            textAlign: TextAlign.center,
            style: ogStyle(12, warn ? Og.amber : Og.mid, bold: warn),
          ),
          if (near) Text(tr.peilNear, textAlign: TextAlign.center, style: ogStyle(12, Og.bright, bold: true)),
          if (compass && f.state != Peil.turning) ...[
            const SizedBox(height: 8),
            OgButton(
              f.state == Peil.start ? tr.peilStartBtn : tr.peilAgainBtn,
              color: Og.amber,
              selected: f.state != Peil.guiding,
              onTap: onTurn,
            ),
          ],
        ],
      ),
    );
  }
}

/// Kompassrose mit Pfeil: oben ist vorne (wohin man das Handy haelt).
/// Beim Drehen ein Bogen fuer den Fortschritt.
class ArrowPainter extends CustomPainter {
  ArrowPainter({required this.angle, required this.progress, required this.color, this.dim = false});
  final double? angle, progress;
  final Color color;
  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color.o(.3);
    canvas.drawCircle(c, r, ring);
    // Marke "vorne"
    canvas.drawLine(c + Offset(0, -r), c + Offset(0, -r + 10), ring..color = color.o(.7));
    if (progress != null) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * progress!,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = color,
      );
    }
    final a = angle;
    if (a == null) return;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(a * math.pi / 180);
    final p = Paint()..color = dim ? color.o(.35) : color;
    final len = r * .8;
    canvas.drawRect(Rect.fromLTWH(-5, -len + 26, 10, len * 1.6 - 26), p);
    canvas.drawPath(
      Path()
        ..moveTo(0, -len - 4)
        ..lineTo(-24, -len + 30)
        ..lineTo(24, -len + 30)
        ..close(),
      p,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(ArrowPainter o) => o.angle != angle || o.progress != progress || o.dim != dim || o.color != color;
}

/// Ein verschuettetes Handy: Balken, Verlauf, Trend, gefunden-Knopf.
class SignalTile extends StatelessWidget {
  const SignalTile({super.key, required this.signal, required this.store, this.onPick});
  final BuriedSignal signal;
  final ChatStore store;

  /// Dieses Signal anpeilen (nur, wenn es nicht schon angepeilt ist).
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final x = signal, s = store;
    final key = s.keyOf(x);
    final found = key == null ? null : s.foundOf(key);
    final al = s.sosFor(x);
    final who = _who(x, s);
    final color = found != null ? safeGreen : Og.red;
    final lv = x.level;
    final trend = switch (x.trend) {
      1 => tr.searchWarmer,
      -1 => tr.searchColder,
      _ => tr.searchSteady,
    };
    final ago = s.clock().difference(x.last!).inSeconds;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(border: Border.all(color: color.o(found != null ? .4 : .8))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${found != null ? 'ok' : '!!'} $who · ${tr.sosCodes[sosBuriedCode]}', style: ogStyle(13, color, bold: true)),
          const SizedBox(height: 4),
          Row(
            children: [
              SizedBox(width: 120, height: 14, child: CustomPaint(painter: _Bars(lv, color))),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  '${tr.signal(tr.strengthWords[x.strength])}${techInfo ? ' · ${x.rssi!.round()} dBm' : ''}'
                  '  ${tr.searchDist(formatDistance(x.meters))}',
                  style: ogStyle(13, found != null ? Og.mid : Og.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SizedBox(height: 18, child: CustomPaint(painter: _Spark(x.history, color.o(.8)))),
              ),
              const SizedBox(width: 10),
              Text(
                trend,
                style: ogStyle(
                  12,
                  x.trend > 0
                      ? Og.bright
                      : x.trend < 0
                      ? Og.dim
                      : Og.mid,
                  bold: x.trend > 0,
                ),
              ),
            ],
          ),
          Text(
            [tr.searchSeen(ago), if (techInfo) x.adv, if (al != null && al.count > 1) tr.sosRepeats(al.count)].join(' · '),
            style: ogStyle(10, Og.dim),
          ),
          const SizedBox(height: 6),
          if (found != null)
            Text(
              tr.searchFoundBy(s.whoKey(found.finder), hhmm(DateTime.fromMillisecondsSinceEpoch(found.timeS * 1000))),
              style: ogStyle(11, safeGreen),
            )
          else
            Row(
              children: [
                if (key != null)
                  Expanded(
                    child: OgButton(tr.searchFoundBtn, color: safeGreen, minHeight: 34, onTap: () => s.markFound(key)),
                  ),
                if (key != null && onPick != null) const SizedBox(width: 6),
                if (onPick != null)
                  Expanded(
                    child: OgButton(tr.peilPick, color: Og.amber, minHeight: 34, onTap: onPick),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Signalstaerke als 10 Kaestchen.
class _Bars extends CustomPainter {
  _Bars(this.level, this.color);
  final int level;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / 10;
    for (var i = 0; i < 10; i++) {
      final r = Rect.fromLTWH(i * w + 1, 1, w - 2, size.height - 2);
      canvas.drawRect(r, Paint()..color = i < level ? color : color.o(.15));
    }
  }

  @override
  bool shouldRepaint(_Bars o) => o.level != level || o.color != color;
}

/// Verlauf der geglaetteten Signalstaerke (-100 dBm .. -40 dBm), neueste rechts.
class _Spark extends CustomPainter {
  _Spark(this.v, this.color);
  final List<double> v;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const n = BuriedSignal.historyLen;
    final w = size.width / n;
    final p = Paint()..color = color;
    for (var i = 0; i < v.length; i++) {
      final f = ((v[i] + 100) / 60).clamp(.05, 1.0);
      final x = size.width - (v.length - i) * w;
      canvas.drawRect(Rect.fromLTWH(x + .5, size.height * (1 - f), w - 1, size.height * f), p);
    }
  }

  @override
  bool shouldRepaint(_Spark o) => true;
}

/// Kurzer Piepton als WAV (16 bit mono, 16 kHz, 70 ms).
Uint8List beepWav(int hz) {
  const rate = 16000, n = rate * 70 ~/ 1000;
  final b = ByteData(44 + n * 2);
  void s4(int o, String t) {
    for (var i = 0; i < 4; i++) {
      b.setUint8(o + i, t.codeUnitAt(i));
    }
  }

  s4(0, 'RIFF');
  b.setUint32(4, 36 + n * 2, Endian.little);
  s4(8, 'WAVE');
  s4(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, rate, Endian.little);
  b.setUint32(28, rate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  s4(36, 'data');
  b.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    // weiches Ein- und Ausblenden gegen Knacken
    final env = math.min(1.0, math.min(i, n - i) / 160);
    b.setInt16(44 + i * 2, (12000 * env * math.sin(2 * math.pi * hz * i / rate)).round(), Endian.little);
  }
  return b.buffer.asUint8List();
}
