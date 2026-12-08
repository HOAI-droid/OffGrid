import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import '../l10n/strings.dart';
import 'sos.dart';

/// Suchmodus fuer Retter: verschuettete Handys in der Naehe nach
/// Signalstaerke, mit Verlauf ("waermer – kaelter") und auf Wunsch einem Ton,
/// der schneller wird, je naeher man kommt (wie ein Lawinensuchgeraet).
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

  @override
  void initState() {
    super.initState();
    // Bluetooth sucht schnell, solange diese Seite offen ist (kostet Akku)
    widget.store.setSearching(true);
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) => _onTick());
  }

  @override
  void dispose() {
    _tick?.cancel();
    widget.store.setSearching(false);
    super.dispose();
  }

  void _onTick() {
    if (!mounted) return;
    setState(() {});
    if (!sound) return;
    final open = _open(widget.store.backend.buriedNearby);
    if (open.isEmpty) return;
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
    final done = [for (final x in all) if (!open.contains(x)) x];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecodeText(tr.searchTitle, style: ogStyle(18, Og.amber, bold: true)),
        const SizedBox(height: 6),
        Text(tr.searchInfo, style: ogStyle(11, Og.mid)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: Text(tr.searchCount(open.length), style: ogStyle(11, Og.dim))),
            OgButton(sound ? tr.searchSoundOn : tr.searchSoundOff,
                color: Og.amber, filled: sound, minHeight: 30, fontSize: 11, onTap: () => setState(() => sound = !sound)),
          ],
        ),
        Expanded(
          child: ListView(
            children: [
              if (all.isEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(tr.searchNone, style: ogStyle(12, Og.faint))),
              for (final x in [...open, ...done]) SignalTile(signal: x, store: s),
            ],
          ),
        ),
      ],
    );
  }
}

/// Ein verschuettetes Handy: Balken, Verlauf, Trend, gefunden-Knopf.
class SignalTile extends StatelessWidget {
  const SignalTile({super.key, required this.signal, required this.store});
  final BuriedSignal signal;
  final ChatStore store;

  @override
  Widget build(BuildContext context) {
    final x = signal, s = store;
    final key = s.keyOf(x);
    final found = key == null ? null : s.foundOf(key);
    final al = s.sosFor(x);
    final who = x.name ?? (al != null ? sosWho(al, s) : x.adv);
    final color = found != null ? safeGreen : Og.red;
    final lv = x.level;
    final trend = switch (x.trend) { 1 => tr.searchWarmer, -1 => tr.searchColder, _ => tr.searchSteady };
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
              Text('${x.rssi!.round()} dBm  ${tr.searchDist(formatDistance(x.meters))}',
                  style: ogStyle(13, found != null ? Og.mid : Og.text)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 18,
                  child: CustomPaint(painter: _Spark(x.history, color.o(.8))),
                ),
              ),
              const SizedBox(width: 10),
              Text(trend, style: ogStyle(12, x.trend > 0 ? Og.bright : x.trend < 0 ? Og.dim : Og.mid, bold: x.trend > 0)),
            ],
          ),
          Text(
            [
              tr.searchSeen(ago),
              x.adv,
              if (al != null && al.count > 1) tr.sosRepeats(al.count),
            ].join(' · '),
            style: ogStyle(10, Og.dim),
          ),
          const SizedBox(height: 6),
          if (found != null)
            Text(tr.searchFoundBy(s.whoKey(found.finder), hhmm(DateTime.fromMillisecondsSinceEpoch(found.timeS * 1000))),
                style: ogStyle(11, safeGreen))
          else if (key != null)
            OgButton(tr.searchFoundBtn, color: safeGreen, minHeight: 34, onTap: () => s.markFound(key)),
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
