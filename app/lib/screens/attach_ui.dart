// Anzeige und Erstellen von Inhalten im Chat: Position, Treffpunkt, Umfrage,
// Sensoren, ASCII-Foto, Sprachnachricht.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';

/// Zeichen-Rampen von dunkel nach hell (Hintergrund ist schwarz).
const ramp16 = " .'`-:;=+*ox%#&@";
const ramp8 = ' .:-=+#@';

/// Farbtoene fuer Fotos (Index = Farbton aus dem Kern, 0 = neutral).
const hueColors = [
  Og.text,
  Color(0xFFFF5F56),
  Color(0xFFFF9F43),
  Color(0xFFFFE066),
  Color(0xFF5FE36A),
  Color(0xFF5FD7FF),
  Color(0xFF6A8BFF),
  Color(0xFFFF6AD5),
];

/// ASCII-Foto. Zeilenhoehe 1,2 → Zeichen sind halb so breit wie hoch,
/// passend zur Umrechnung im Kern.
class AsciiPhoto extends StatelessWidget {
  const AsciiPhoto(this.a, {super.key, this.fontSize = 8});
  final Attach a;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final ramp = a.levels == 16 ? ramp16 : ramp8;
    final lines = <TextSpan>[];
    for (var y = 0; y < a.height; y++) {
      final spans = <TextSpan>[];
      var run = StringBuffer();
      var hue = -1;
      for (var x = 0; x < a.width; x++) {
        final i = y * a.width + x;
        final s = i < a.shades.length ? a.shades[i] : 0;
        final h = a.color ? a.hueAt(x, y) : 0;
        if (h != hue && run.isNotEmpty) {
          spans.add(TextSpan(text: run.toString(), style: TextStyle(color: hueColors[math.max(hue, 0)])));
          run = StringBuffer();
        }
        hue = h;
        run.write(ramp[s.clamp(0, ramp.length - 1)]);
      }
      if (run.isNotEmpty) spans.add(TextSpan(text: run.toString(), style: TextStyle(color: hueColors[math.max(hue, 0)])));
      if (y < a.height - 1) spans.add(const TextSpan(text: '\n'));
      lines.add(TextSpan(children: spans));
    }
    return Semantics(
      label: 'ASCII-Foto',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(TextSpan(children: lines), softWrap: false, style: ogStyle(fontSize, Og.text, height: 1.2)),
      ),
    );
  }
}

String _coord(double lat, double lon) =>
    '${lat.abs().toStringAsFixed(5)} ${lat >= 0 ? 'n' : 's'}  ${lon.abs().toStringAsFixed(5)} ${lon >= 0 ? 'o' : 'w'}';

/// "1,2 km no" von meiner letzten Position aus, sonst leer.
String distanceFrom(ChatStore s, double lat, double lon) {
  final h = s.here;
  if (h == null) return '';
  final d = distanceM(h.lat, h.lon, lat, lon);
  if (d < math.max(10, h.acc)) return 'bei dir';
  return '${formatDistance(d)} ${compass(bearingDeg(h.lat, h.lon, lat, lon))} von dir';
}

String inMinutes(DateTime t, DateTime now) {
  final m = t.difference(now).inMinutes;
  if (m.abs() < 1) return 'jetzt';
  if (m > 0) return m < 120 ? 'in $m min' : 'in ${(m / 60).round()} h';
  return -m < 120 ? 'vor ${-m} min' : 'vor ${(-m / 60).round()} h';
}

/// Inhalt einer Chat-Blase (ausser Text/Sticker).
class AttachBody extends StatelessWidget {
  const AttachBody({super.key, required this.m, required this.store, required this.peer, required this.device});
  final Msg m;
  final ChatStore store;
  final int peer;
  final Device device;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final x = m.attach!;
    final c = m.out ? Og.bright : Og.text;
    final small = ogStyle(11, Og.mid);
    Widget lines(List<(String, TextStyle)> l) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final (t, st) in l) if (t.isNotEmpty) Text(t, style: st)],
        );
    switch (x.kind) {
      case AttachKind.position:
        return _onMap(lines([
          ('[*] position  ±${formatDistance(x.accM)}', ogStyle(13, a, bold: true)),
          (_coord(x.lat, x.lon), ogStyle(12, c)),
          (m.out ? '' : distanceFrom(store, x.lat, x.lon), small),
          ('> auf der karte', ogStyle(10, a)),
        ]));
      case AttachKind.meet:
        return _onMap(lines([
          ('>> treffpunkt', ogStyle(11, a)),
          (x.text.isEmpty ? '(ohne namen)' : x.text, ogStyle(14, c, bold: true)),
          ('${hhmm(x.time)} · ${inMinutes(x.time, store.clock())}', ogStyle(12, a)),
          (_coord(x.lat, x.lon), small),
          (m.out ? '' : distanceFrom(store, x.lat, x.lon), small),
          ('> auf der karte', ogStyle(10, a)),
        ]));
      case AttachKind.poll:
        return _PollView(m: m, store: store, peer: peer);
      case AttachKind.sensor:
        return lines([
          ('[~] sensoren', ogStyle(13, a, bold: true)),
          if (x.battery != null) ('akku       ${x.battery} %', ogStyle(12, c)),
          if (x.pressureHpa != null) ('luftdruck  ${x.pressureHpa!.toStringAsFixed(1)} hpa', ogStyle(12, c)),
          if (x.altitudeM != null) ('hoehe      ~${x.altitudeM} m', ogStyle(12, c)),
          if (x.tempC != null) ('temperatur ${x.tempC!.toStringAsFixed(1)} °c', ogStyle(12, c)),
          if (x.humidity != null) ('feuchte    ${x.humidity} %', ogStyle(12, c)),
        ]);
      case AttachKind.image:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AsciiPhoto(x),
          const SizedBox(height: 3),
          Text('foto ${x.width}x${x.height} · ${x.levels} stufen${x.color ? ' · farbe' : ''}', style: ogStyle(10, Og.dim)),
        ]);
      case AttachKind.voice:
        return VoiceView(a: x, store: store, device: device);
      case AttachKind.vote || AttachKind.sos || AttachKind.other:
        return Text('[inhalt, den diese version nicht kennt]', style: small);
    }
  }

  Widget _onMap(Widget child) => Semantics(
        button: true,
        label: 'auf der Karte zeigen',
        child: InkWell(onTap: () => store.showOnMap(m.attach!.lat, m.attach!.lon), child: child),
      );
}

class _PollView extends StatelessWidget {
  const _PollView({required this.m, required this.store, required this.peer});
  final Msg m;
  final ChatStore store;
  final int peer;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final x = m.attach!;
    final total = math.max(1, m.votes.length);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('? umfrage', style: ogStyle(11, a)),
      Text(x.text, style: ogStyle(14, m.out ? Og.bright : Og.text, bold: true)),
      const SizedBox(height: 4),
      for (var i = 0; i < x.options.length; i++)
        Builder(builder: (context) {
          final n = m.votes.values.where((v) => v == i).length;
          final mine = m.votes[0] == i;
          final bar = '#' * (n * 8 ~/ total) + '.' * (8 - n * 8 ~/ total);
          return Semantics(
            button: true,
            selected: mine,
            label: 'Antwort ${x.options[i]}',
            child: InkWell(
              onTap: () => store.vote(peer, m, i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text('${mine ? '>' : ' '} ${String.fromCharCode(97 + i)}) ${x.options[i].padRight(12)} [$bar] $n',
                    style: ogStyle(12, mine ? a : Og.text, bold: mine)),
              ),
            ),
          );
        }),
      Text(m.votes.isEmpty ? 'antippen zum abstimmen' : '${m.votes.length} stimme${m.votes.length == 1 ? '' : 'n'}',
          style: ogStyle(10, Og.dim)),
    ]);
  }
}

/// Sprachnachricht: abspielen, Laenge, "Wellenform" aus den Codec2-Bytes.
class VoiceView extends StatefulWidget {
  const VoiceView({super.key, required this.a, required this.store, required this.device});
  final Attach a;
  final ChatStore store;
  final Device device;

  @override
  State<VoiceView> createState() => _VoiceViewState();
}

class _VoiceViewState extends State<VoiceView> {
  bool playing = false;

  Future<void> _toggle() async {
    if (playing) {
      await widget.device.stopPlaying();
      setState(() => playing = false);
      return;
    }
    setState(() => playing = true);
    try {
      await widget.device.play(widget.store.backend.voiceWav(widget.a));
    } catch (e) {
      debugPrint('abspielen: $e');
    }
    if (mounted) setState(() => playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final x = widget.a;
    // pro Rahmen ein Strich, Hoehe aus dem Energie-Teil der Codec2-Bits (grob)
    const bars = ' .:|';
    final step = math.max(1, x.data.length ~/ 24);
    final wave = StringBuffer();
    for (var i = 0; i < x.data.length && wave.length < 24; i += step) {
      wave.write(bars[(x.data[i] >> 6) & 3]);
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      OgButton(playing ? '[ stopp ]' : '[ > ]', onTap: _toggle, minHeight: 36, semantic: 'Sprachnachricht abspielen'),
      const SizedBox(width: 8),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(wave.toString(), style: ogStyle(13, a)),
        Text('sprache ${(x.num / 1000).toStringAsFixed(1)} s · codec2', style: ogStyle(10, Og.dim)),
      ]),
    ]);
  }
}

// ------------------------------------------------------------------ menue

enum AttachAction { position, meet, poll, photo, voice, sensors }

class AttachMenu extends StatelessWidget {
  const AttachMenu({super.key, required this.onPick});
  final ValueChanged<AttachAction> onPick;

  static const labels = {
    AttachAction.position: '[*] position',
    AttachAction.meet: '>> treffpunkt',
    AttachAction.poll: '?  umfrage',
    AttachAction.photo: '#  foto',
    AttachAction.voice: ')) sprache',
    AttachAction.sensors: '~  sensoren',
  };

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: a.o(.2)))),
      padding: const EdgeInsets.all(6),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final e in labels.entries)
            SizedBox(
              width: (MediaQuery.sizeOf(context).width - 24) / 3,
              child: OgButton(e.value, onTap: () => onPick(e.key), minHeight: 40, fontSize: 11),
            ),
        ],
      ),
    );
  }
}

/// Dialog-Rahmen im Terminal-Stil.
Future<T?> ogDialog<T>(BuildContext context, String title, Widget Function(BuildContext, StateSetter) body,
    {List<Widget> Function(BuildContext)? actions}) {
  final a = OgScope.of(context).accent;
  return showDialog<T>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        backgroundColor: Og.bg,
        shape: RoundedRectangleBorder(side: BorderSide(color: a.o(.5))),
        title: Text('> $title', style: ogStyle(14, a, bold: true)),
        content: SingleChildScrollView(child: body(context, set)),
        actions: actions?.call(context),
      ),
    ),
  );
}

InputDecoration _field(String hint, Color a) => InputDecoration(
      isDense: true,
      hintText: hint,
      hintStyle: ogStyle(13, Og.faint),
      prefixText: '> ',
      prefixStyle: ogStyle(13, a),
      border: InputBorder.none,
      counterText: '',
    );

/// Umfrage erstellen: Frage + 2 bis 8 Antworten.
Future<Attach?> composePoll(BuildContext context) {
  final a = OgScope.of(context).accent;
  final q = TextEditingController();
  final opts = [TextEditingController(), TextEditingController()];
  return ogDialog<Attach>(
    context,
    'umfrage',
    (context, set) => SizedBox(
      width: 300,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(controller: q, autofocus: true, maxLength: 60, style: ogStyle(13, Og.bright), cursorColor: a, decoration: _field('frage', a)),
        for (var i = 0; i < opts.length; i++)
          TextField(
            controller: opts[i],
            maxLength: 24,
            style: ogStyle(13, Og.text),
            cursorColor: a,
            decoration: _field('antwort ${String.fromCharCode(97 + i)}', a),
          ),
        if (opts.length < 8) OgButton('+ antwort', onTap: () => set(() => opts.add(TextEditingController())), minHeight: 36),
      ]),
    ),
    actions: (context) => [
      OgButton('senden', filled: true, minHeight: 40, onTap: () {
        final o = [for (final c in opts) c.text.trim()]..removeWhere((t) => t.isEmpty);
        if (q.text.trim().isEmpty || o.length < 2) return;
        Navigator.pop(context, Attach.poll(math.Random().nextInt(65535) + 1, q.text.trim(), o));
      }),
    ],
  );
}

/// Treffpunkt an meiner Position: Name + Uhrzeit.
Future<Attach?> composeMeet(BuildContext context, Fix here, DateTime now) {
  final a = OgScope.of(context).accent;
  final label = TextEditingController();
  var mins = 30;
  return ogDialog<Attach>(
    context,
    'treffpunkt hier',
    (context, set) => SizedBox(
      width: 300,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_coord(here.lat, here.lon), style: ogStyle(11, Og.mid)),
        TextField(controller: label, autofocus: true, maxLength: 24, style: ogStyle(13, Og.bright), cursorColor: a, decoration: _field('name, z. b. nordtor', a)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [
          for (final m in [15, 30, 60, 120])
            OgButton(m < 60 ? '$m min' : '${m ~/ 60} h', filled: mins == m, minHeight: 34, onTap: () => set(() => mins = m)),
        ]),
        const SizedBox(height: 4),
        Text('um ${hhmm(now.add(Duration(minutes: mins)))}', style: ogStyle(12, a)),
      ]),
    ),
    actions: (context) => [
      OgButton('senden', filled: true, minHeight: 40, onTap: () {
        final t = now.add(Duration(minutes: mins));
        Navigator.pop(context, Attach.meet(here.lat, here.lon, DateTime(t.year, t.month, t.day, t.hour, t.minute), label.text.trim()));
      }),
    ],
  );
}

/// Foto als ASCII: Breite und Farbe waehlen, Groesse sehen.
Future<Attach?> composePhoto(BuildContext context, Backend b, Rgba img) {
  var cols = 64;
  var color = true;
  Attach make() => b.photo(img.pixels, img.width, img.height, cols: cols, levels: 16, color: color);
  var cur = make();
  return ogDialog<Attach>(
    context,
    'foto als ascii',
    (context, set) => SizedBox(
      width: 320,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        AsciiPhoto(cur, fontSize: 6),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final w in [48, 64, 80, 96])
            OgButton('$w', filled: cols == w, minHeight: 34, onTap: () => set(() {
                  cols = w;
                  cur = make();
                })),
          OgButton(color ? 'farbe an' : 'farbe aus', filled: color, minHeight: 34, onTap: () => set(() {
                color = !color;
                cur = make();
              })),
        ]),
        const SizedBox(height: 6),
        Text('${cur.width}x${cur.height} zeichen · ${cur.data.length + 33} b auf dem funk', style: ogStyle(11, Og.mid)),
        if (cur.data.length > 1500) Text('gross: besser ueber bluetooth/wlan', style: ogStyle(10, Og.amber)),
      ]),
    ),
    actions: (context) => [OgButton('senden', filled: true, minHeight: 40, onTap: () => Navigator.pop(context, cur))],
  );
}

/// Sprachnachricht aufnehmen (max. 30 s), anhoeren, senden.
Future<Attach?> composeVoice(BuildContext context, Backend b, Device d) {
  var state = 0; // 0 bereit, 1 nimmt auf, 2 fertig
  var secs = 0;
  Timer? t;
  Attach? cur;
  String? err;
  Future<void> stop(StateSetter set) async {
    t?.cancel();
    final pcm = await d.stopRecording();
    try {
      cur = b.voice(pcm, d.sampleRate);
    } catch (e) {
      err = '$e';
    }
    set(() => state = 2);
  }

  final r = ogDialog<Attach>(
    context,
    'sprachnachricht',
    (context, set) => SizedBox(
      width: 300,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(switch (state) {
          0 => 'max. 30 s · codec2 1200 bit/s (150 b pro sekunde)',
          1 => '● aufnahme  $secs s',
          _ => err ?? '${((cur?.num ?? 0) / 1000).toStringAsFixed(1)} s · ${(cur?.data.length ?? 0) + 30} b auf dem funk',
        }, style: ogStyle(12, state == 1 ? Og.red : Og.mid)),
        const SizedBox(height: 10),
        if (state == 0)
          OgButton('[ aufnahme starten ]', minHeight: 44, onTap: () async {
            if (!await d.startRecording()) {
              set(() => err = 'kein mikrofon-zugriff');
              set(() => state = 2);
              return;
            }
            set(() => state = 1);
            t = Timer.periodic(const Duration(seconds: 1), (_) {
              set(() => secs++);
              if (secs >= 30) stop(set);
            });
          }),
        if (state == 1) OgButton('[ stopp ]', minHeight: 44, color: Og.red, onTap: () => stop(set)),
        if (state == 2 && cur != null)
          OgButton('[ > anhoeren ]', minHeight: 40, onTap: () async {
            try {
              await d.play(b.voiceWav(cur!));
            } catch (_) {}
          }),
      ]),
    ),
    actions: (context) => [
      OgButton('senden', filled: true, minHeight: 40, onTap: () {
        if (cur != null) Navigator.pop(context, cur);
      }),
    ],
  );
  return r.whenComplete(() {
    t?.cancel();
    if (state == 1) d.stopRecording();
  });
}

/// Kamera oder Galerie?
Future<bool?> askCamera(BuildContext context) => ogDialog<bool>(
      context,
      'foto',
      (context, set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OgButton('[ kamera ]', onTap: () => Navigator.pop(context, true)),
        const SizedBox(height: 8),
        OgButton('[ galerie ]', onTap: () => Navigator.pop(context, false)),
      ]),
    );
