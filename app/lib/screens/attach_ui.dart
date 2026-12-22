// Anzeige und Erstellen von Inhalten im Chat: Position, Treffpunkt, Umfrage,
// Sensoren, ASCII-Foto, Sprachnachricht.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import '../l10n/strings.dart';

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
    final ramp = a.levels == 8 ? ramp8 : ramp16;
    // Punktbild als Buchstaben: 2x2 Pixel je Zeichen mitteln
    int shade(int x, int y) {
      if (!a.dots) {
        final i = y * a.width + x;
        return i < a.shades.length ? a.shades[i] : 0;
      }
      var s = 0, n = 0;
      for (var dy = 0; dy < 2; dy++) {
        for (var dx = 0; dx < 2; dx++) {
          final px = x * 2 + dx, py = y * 2 + dy;
          if (px < a.width && py < a.height && py * a.width + px < a.shades.length) {
            s += a.shades[py * a.width + px];
            n++;
          }
        }
      }
      return n == 0 ? 0 : (s / n / math.max(1, a.levels - 1) * (ramp.length - 1)).round();
    }

    final lines = <TextSpan>[];
    final rows = a.charRows, cols = a.charCols;
    for (var y = 0; y < rows; y++) {
      final spans = <TextSpan>[];
      var run = StringBuffer();
      var hue = -1;
      for (var x = 0; x < cols; x++) {
        final s = shade(x, y);
        final h = a.color ? a.hueAt(a.dots ? x * 2 : x, a.dots ? y * 2 : y) : 0;
        if (h != hue && run.isNotEmpty) {
          spans.add(TextSpan(text: run.toString(), style: TextStyle(color: hueColors[math.max(hue, 0)])));
          run = StringBuffer();
        }
        hue = h;
        run.write(ramp[s.clamp(0, ramp.length - 1)]);
      }
      if (run.isNotEmpty) spans.add(TextSpan(text: run.toString(), style: TextStyle(color: hueColors[math.max(hue, 0)])));
      if (y < rows - 1) spans.add(const TextSpan(text: '\n'));
      lines.add(TextSpan(children: spans));
    }
    return Semantics(
      label: tr.photoSem,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(TextSpan(children: lines), softWrap: false, style: ogStyle(fontSize, Og.text, height: 1.2).copyWith(letterSpacing: Og.artSpacing(fontSize))),
      ),
    );
  }
}

/// 4x4-Bayer-Matrix fuer geordnetes Dithering (Schwellen 0..15).
const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// Foto als Punkte: 2x4 Punkte je Zeichen, so gross wie die ASCII-Ansicht.
/// Funktioniert fuer Punktbilder und fuer ASCII-Bilder: die Stufen werden
/// weich auf das Punktraster hochgerechnet und mit festem Muster gerastert.
class DotPhoto extends StatelessWidget {
  const DotPhoto(this.a, {super.key, this.fontSize = 8});
  final Attach a;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final pitch = fontSize * Og.artWidth / 2;
    return Semantics(
      label: tr.photoSem,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: CustomPaint(
          // Zeichen: 0,6 x 1,2 Schriftgroesse → Punktabstand 0,3 in beide Richtungen
          size: Size(a.charCols * 2 * pitch, a.charRows * 4 * pitch),
          painter: _DotPainter(a, pitch),
        ),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.a, this.pitch);
  final Attach a;
  final double pitch;

  @override
  void paint(Canvas canvas, Size size) {
    final sw = a.width, sh = a.height;
    if (sw == 0 || sh == 0 || a.shades.length < sw * sh) return;
    final dw = a.charCols * 2, dh = a.charRows * 4;
    final px = size.width / dw, py = size.height / dh;
    final top = math.max(1, a.levels - 1);
    double v(int x, int y) => a.shades[y.clamp(0, sh - 1) * sw + x.clamp(0, sw - 1)] / top;
    final byHue = List.generate(hueColors.length, (_) => <Offset>[]);
    for (var y = 0; y < dh; y++) {
      final fy = (y + .5) * sh / dh - .5;
      final y0 = fy.floor(), ty = fy - y0;
      for (var x = 0; x < dw; x++) {
        final fx = (x + .5) * sw / dw - .5;
        final x0 = fx.floor(), tx = fx - x0;
        final val = (v(x0, y0) * (1 - tx) + v(x0 + 1, y0) * tx) * (1 - ty) + (v(x0, y0 + 1) * (1 - tx) + v(x0 + 1, y0 + 1) * tx) * ty;
        if (val * 16 <= _bayer[(y & 3) * 4 + (x & 3)] + .5) continue;
        final h = a.color ? a.hueAt(((x + .5) * sw / dw).floor(), ((y + .5) * sh / dh).floor()) : 0;
        byHue[h].add(Offset((x + .5) * px, (y + .5) * py));
      }
    }
    for (var h = 0; h < byHue.length; h++) {
      if (byHue[h].isEmpty) continue;
      canvas.drawPoints(
          PointMode.points,
          byHue[h],
          Paint()
            ..color = hueColors[h]
            ..strokeWidth = math.min(px, py) * .78
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.a != a || old.pitch != pitch;
}

/// Foto als Punkte oder Buchstaben.
class PhotoView extends StatelessWidget {
  const PhotoView(this.a, {super.key, required this.dots, this.fontSize = 8});
  final Attach a;
  final bool dots;
  final double fontSize;

  @override
  Widget build(BuildContext context) => dots ? DotPhoto(a, fontSize: fontSize) : AsciiPhoto(a, fontSize: fontSize);
}

/// "50.1109° N  8.6821° O" (Himmelsrichtungen in der eingestellten Sprache).
String coordText(double lat, double lon) =>
    '${lat.abs().toStringAsFixed(4)}° ${ogUpper(tr.compass[lat >= 0 ? 0 : 4])}  ${lon.abs().toStringAsFixed(4)}° ${ogUpper(tr.compass[lon >= 0 ? 2 : 6])}';

/// Titel einer Karte im Chat ohne sein Zeichen: "[*] Position" -> "Position".
String _bare(String t) => t.replaceFirst(RegExp(r'^\s*(\[.\]|\S{1,2})\s+'), '');

/// "1,2 km no" von meiner letzten Position aus, sonst leer.
String distanceFrom(ChatStore s, double lat, double lon) {
  final h = s.here;
  if (h == null) return '';
  final d = distanceM(h.lat, h.lon, lat, lon);
  if (d < math.max(10, h.acc)) return tr.nearYou;
  return tr.fromYou(formatDistance(d), compass(bearingDeg(h.lat, h.lon, lat, lon)));
}

String inMinutes(DateTime t, DateTime now) {
  final m = t.difference(now).inMinutes;
  if (m.abs() < 1) return tr.now;
  if (m > 0) return m < 120 ? tr.inMin(m) : tr.inHours((m / 60).round());
  return -m < 120 ? tr.agoMin(-m) : tr.agoHours((-m / 60).round());
}

/// Inhalte mit eigenem Rahmen ([OgCard]) statt einer Blase.
bool hasCard(Attach? a) => a != null && !const {AttachKind.phrases, AttachKind.vote, AttachKind.sos, AttachKind.safe, AttachKind.seek, AttachKind.other}.contains(a.kind);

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
    Widget lines(List<(String, Color)> l) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final (t, c) in l) if (t.isNotEmpty) Text(t, style: ogStyle(13, c, height: 1.27))],
        );
    final far = m.out ? '' : distanceFrom(store, x.lat, x.lon);
    switch (x.kind) {
      case AttachKind.position:
        return _onMap(OgCard(
          mark: '*',
          title: ogUpper(_bare(tr.position)),
          child: lines([
            ('${coordText(x.lat, x.lon)} (±${formatDistance(x.accM)})', Og.text),
            (far, Og.text),
            (tr.onMap, a),
          ]),
        ));
      case AttachKind.meet:
        return _onMap(OgCard(
          mark: '+',
          title: ogUpper(_bare(tr.meetTitle)),
          child: lines([
            (x.text.isEmpty ? tr.noName : x.text, Og.text),
            ('${hhmm(x.time)} · ${inMinutes(x.time, store.clock())}', a),
            (coordText(x.lat, x.lon), Og.text),
            (far, Og.text),
            (tr.onMap, a),
          ]),
        ));
      case AttachKind.live:
        return LiveCard(m: m, store: store, peer: peer);
      case AttachKind.phrases:
        return PhrasesView(x);
      case AttachKind.poll:
        return _PollView(m: m, store: store, peer: peer);
      case AttachKind.sensor:
        return OgCard(
          mark: '~',
          title: ogUpper(_bare(tr.sensors)),
          child: lines([
            (
              [
                if (x.battery != null) '${tr.battery} ${x.battery}%',
                if (x.pressureHpa != null) '${tr.pressure} ${x.pressureHpa!.round()} hPa',
              ].join(' · '),
              Og.text
            ),
            (
              [
                if (x.altitudeM != null) '${tr.altitude} ~${x.altitudeM} m',
                if (x.tempC != null) '${tr.temperature} ${x.tempC!.toStringAsFixed(1)} °C',
                if (x.humidity != null) '${tr.humidity} ${x.humidity}%',
              ].join(' · '),
              Og.text
            ),
          ]),
        );
      case AttachKind.image:
        return OgCard(mark: '#', title: ogUpper(tr.photo), child: _PhotoBubble(x));
      case AttachKind.voice:
        return OgCard(mark: ')', title: ogUpper(tr.voiceTitle), child: VoiceView(a: x, store: store, device: device));
      case AttachKind.invite:
        return OgCard(mark: '&', title: ogUpper(tr.groupTag), child: _InviteView(m: m, store: store));
      case AttachKind.vote || AttachKind.sos || AttachKind.safe || AttachKind.seek || AttachKind.other:
        return Text(tr.unknownContent, style: ogStyle(13, Og.mid));
    }
  }

  Widget _onMap(Widget child) => Semantics(
        button: true,
        label: tr.onMapSem,
        child: InkWell(onTap: () => store.showOnMap(m.attach!.lat, m.attach!.lon), child: child),
      );
}

/// `59 min`, `1 h 20 min`.
String liveSpan(Duration d) {
  final m = (d.inSeconds / 60).ceil();
  return m <= 60 ? '$m min' : m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} min';
}

/// Alter einer geteilten Position: `jetzt`, `vor 3 min`.
String liveAge(DateTime at, DateTime now) => at.isAfter(now) ? tr.now : inMinutes(at, now);

/// Mit wem in diesem Chat geteilt wird.
String liveWho(ChatStore s, int peer) => ChatStore.isGroup(peer) ? s.groupName(peer) : s.backend.contacts[peer].name;

/// Standort, der eine Weile geteilt wird: eine Karte, die sich selbst aktuell haelt.
class LiveCard extends StatelessWidget {
  const LiveCard({super.key, required this.m, required this.store, required this.peer});
  final Msg m;
  final ChatStore store;
  final int peer;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent, x = m.attach!, now = store.clock();
    Text line(String t, [Color c = Og.text]) => Text(t, style: ogStyle(13, c, height: 1.27));
    if (x.choice != 0 || !x.time.isAfter(now)) {
      return OgCard(mark: '*', title: ogUpper(tr.liveOver), child: line(tr.liveEnded(hhmm(x.time)), Og.mid));
    }
    final left = liveSpan(x.time.difference(now)), age = liveAge(x.liveAt, now);
    if (m.out) {
      return OgCard(
        mark: '*',
        title: ogUpper(tr.liveTitle),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          line('${tr.liveLeft(left)} · ${tr.liveUntil(hhmm(x.time))}'),
          line(tr.liveLast(age)),
          if (store.live.unanswered(peer, m)) line(tr.liveSilent(liveWho(store, peer)), Og.amber),
          LiveStop(color: Og.red, align: Alignment.topLeft, onTap: () => store.live.end(m)),
        ]),
      );
    }
    final far = distanceFrom(store, x.lat, x.lon);
    return Semantics(
      button: true,
      label: tr.onMapSem,
      child: InkWell(
        onTap: () => store.showOnMap(x.lat, x.lon),
        child: OgCard(
          mark: '*',
          title: ogUpper(tr.liveTitle),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            line([if (far.isNotEmpty) far, age].join(' · ')),
            line(tr.liveLeft(left)),
            line(tr.onMap, a),
          ]),
        ),
      ),
    );
  }
}

/// `[beenden]`
class LiveStop extends StatelessWidget {
  const LiveStop({super.key, required this.color, required this.onTap, this.align = Alignment.centerLeft});
  final Alignment align;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            alignment: align,
            child: Text('[${tr.liveStop}]', style: ogStyle(13, color)),
          ),
        ),
      );
}

/// Standort senden: einmal (0) oder laufend fuer so viele Minuten; null: abgebrochen.
Future<int?> askLocation(BuildContext context, ChatStore s, int peer) {
  var mins = 60;
  final who = liveWho(s, peer), hidden = s.protect >= Protect.hidden;
  return ogDialog<int>(
    context,
    tr.liveSend,
    (context, set) {
      final end = hhmm(s.clock().add(Duration(minutes: mins)));
      return SizedBox(
        width: 326,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          OgButton(tr.liveOnce, upper: false, onTap: () => Navigator.pop(context, 0)),
          const SizedBox(height: 14),
          if (hidden)
            Text(tr.liveHidden, style: ogStyle(13, Og.mid))
          else ...[
            Text(tr.liveFor, style: ogStyle(13, Og.text)),
            const SizedBox(height: 4),
            Row(children: [
              for (final (i, m) in liveChoices.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: OgButton(m < 60 ? '$m min' : tr.liveHours(m ~/ 60), upper: false, selected: mins == m, onTap: () => set(() => mins = m)),
                ),
              ],
            ]),
            const SizedBox(height: 10),
            Text(ChatStore.isGroup(peer) ? tr.liveAboutGroup(who, end) : tr.liveAbout(who, end), style: ogStyle(12, Og.mid, height: 1.4)),
            const SizedBox(height: 14),
            OgButton(tr.liveShare, filled: true, onTap: () => Navigator.pop(context, mins)),
          ],
        ]),
      );
    },
  );
}

/// Ein geschickter Ort aus der Kartensuche; antippen zeigt ihn auf der Karte.
class PlaceCard extends StatelessWidget {
  const PlaceCard(this.place, {super.key, required this.store});
  final PlaceNote place;
  final ChatStore store;

  @override
  Widget build(BuildContext context) {
    final far = distanceFrom(store, place.lat, place.lon);
    return Semantics(
      button: true,
      label: tr.onMapSem,
      child: InkWell(
        onTap: () {
          store.found = FoundPlace(lat: place.lat, lon: place.lon, name: place.title, kind: place.kind, sign: '>');
          store.showOnMap(place.lat, place.lon);
        },
        child: OgCard(
          mark: '>',
          title: ogUpper(place.title),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (place.kind.isNotEmpty) Text(place.kind, style: ogStyle(13, Og.text, height: 1.27)),
            Text(coordText(place.lat, place.lon), style: ogStyle(13, Og.text, height: 1.27)),
            if (far.isNotEmpty) Text(far, style: ogStyle(13, Og.text, height: 1.27)),
            Text(tr.onMap, style: ogStyle(13, OgScope.of(context).accent, height: 1.27)),
          ]),
        ),
      ),
    );
  }
}

/// "[punkte] ascii": Ansicht eines Fotos waehlen.
class ViewSwitch extends StatelessWidget {
  const ViewSwitch({super.key, required this.dots, required this.onChange});
  final bool dots;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    Widget opt(bool d, String label) => Semantics(
          button: true,
          selected: d == dots,
          child: InkWell(
            onTap: () => onChange(d),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Text('[$label]', style: ogStyle(13, d == dots ? a : Og.text)),
            ),
          ),
        );
    return Wrap(children: [opt(true, tr.viewDots), opt(false, tr.viewAscii)]);
  }
}

/// Foto in der Blase: so, wie es geschickt wurde; umschaltbar.
class _PhotoBubble extends StatefulWidget {
  const _PhotoBubble(this.a);
  final Attach a;

  @override
  State<_PhotoBubble> createState() => _PhotoBubbleState();
}

class _PhotoBubbleState extends State<_PhotoBubble> {
  late bool dots = widget.a.dots;

  @override
  Widget build(BuildContext context) {
    final x = widget.a;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PhotoView(x, dots: dots),
      const SizedBox(height: 3),
      Text(tr.photoInfo(x.charCols, x.charRows, x.levels, x.color), style: ogStyle(10, Og.dim)),
      ViewSwitch(dots: dots, onChange: (d) => setState(() => dots = d)),
    ]);
  }
}

/// Einladung in eine Gruppe: "beitreten" (bzw. "oeffnen", wenn schon dabei).
class _InviteView extends StatelessWidget {
  const _InviteView({required this.m, required this.store});
  final Msg m;
  final ChatStore store;

  @override
  Widget build(BuildContext context) {
    final x = m.attach!;
    final joined = store.joinedGroup(x);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tr.groupInvite, style: ogMeta(Og.mid)),
      Text(x.text, style: ogStyle(14, m.out ? Og.bright : Og.text, bold: true)),
      Text(tr.members(x.num), style: ogStyle(11, Og.mid)),
      if (!m.out) ...[
        const SizedBox(height: 6),
        SizedBox(
          width: 160,
          child: joined != null
              ? OgButton(tr.groupOpen, onTap: () => store.openChat(joined))
              : OgButton(tr.groupJoin, filled: true, onTap: () {
                  final p = store.joinGroup(x);
                  if (p != null) store.openChat(p);
                }),
        ),
      ],
    ]);
  }
}

/// `[a] ja  [■■■■■■■■···] 5 stimmen`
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
    // lange Fragen passen nicht in die Titelzeile: dann als Text darunter
    final long = x.text.length > 22;
    final head = ogUpper(_bare(tr.poll));
    return OgCard(
      mark: '?',
      title: long ? head : '$head: ${x.text}',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (long) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(x.text, style: ogStyle(13, Og.text, bold: true))),
        for (var i = 0; i < x.options.length; i++)
          Builder(builder: (context) {
            final n = m.votes.values.where((v) => v == i).length;
            final mine = m.votes[0] == i;
            final many = x.options.any((o) => o.length > 8);
            return Semantics(
              button: true,
              selected: mine,
              label: tr.answerSem(x.options[i]),
              child: InkWell(
                onTap: () => store.vote(peer, m, i),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 30),
                  child: Row(children: [
                    Expanded(
                      child: Text('[${String.fromCharCode(97 + i)}] ${x.options[i]}',
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: ogStyle(13, mine ? a : Og.text, height: 1.15)),
                    ),
                    OgMeter(value: n / total, cells: many ? 6 : 11, color: a),
                    SizedBox(
                      width: MediaQuery.textScalerOf(context).scale(OgType.body) * Og.charWidth * (many ? 4 : 10),
                      child: Text(' ${many ? '$n' : tr.votes(n)}', maxLines: 1, softWrap: false, style: ogStyle(13, Og.text)),
                    ),
                  ]),
                ),
              ),
            );
          }),
        if (m.votes.isEmpty) Text(tr.tapToVote, style: ogMeta(Og.mid)),
      ]),
    );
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
      OgButton(playing ? tr.stop : '[ > ]', onTap: _toggle, semantic: tr.playSem),
      const SizedBox(width: 8),
      Flexible(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(wave.toString(), style: ogStyle(13, a), maxLines: 1, overflow: TextOverflow.clip),
          Text(tr.voiceInfo((x.num / 1000).toStringAsFixed(1)), style: ogStyle(10, Og.dim)),
        ]),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ menue

enum AttachAction { phrases, position, meet, poll, photo, voice, sensors }

class AttachMenu extends StatelessWidget {
  const AttachMenu({super.key, required this.onPick});
  final ValueChanged<AttachAction> onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Og.line, width: 1.2))),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Wrap(
        spacing: 8,
        children: [
          for (final e in AttachAction.values)
            SizedBox(
              width: (MediaQuery.sizeOf(context).width - 49) / 3,
              child: OgButton(tr.attachMenu[e.index], onTap: () => onPick(e),),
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
        insetPadding: const EdgeInsets.all(16),
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        shape: const RoundedRectangleBorder(side: BorderSide(color: Og.frame, width: 1.2)),
        title: Text('> $title', style: ogHead(a)),
        content: SingleChildScrollView(child: body(context, set)),
        actions: actions?.call(context),
      ),
    ),
  );
}

/// Farbe je Gruppe: Gefahr und Gesundheit rot, Bedarf bernstein.
Color phraseColor(PhraseCat? cat, Color normal) => switch (cat) {
      PhraseCat.danger || PhraseCat.health => Og.red,
      PhraseCat.need => Og.amber,
      _ => normal,
    };

/// Notfallbausteine in einer Blase, jeder in der eigenen Sprache des Lesers.
class PhrasesView extends StatelessWidget {
  const PhrasesView(this.a, {super.key, this.color = Og.text});
  final Attach a;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (code, n) in a.phrases)
        Builder(builder: (context) {
          final d = phraseDef(code);
          final col = phraseColor(d?.cat, color);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Text('${phraseMark[d?.cat] ?? '?'} ${phraseText(code, n)}',
                style: ogStyle(13, col, bold: d?.cat == PhraseCat.danger || d?.cat == PhraseCat.health)),
          );
        }),
    ]);
  }
}

/// Notfallbausteine waehlen: Gruppe → Baustein antippen, Zahlen mit - / +.
Future<Attach?> composePhrases(BuildContext context) {
  final a = OgScope.of(context).accent;
  var cat = PhraseCat.situation;
  final picked = <(int, int?)>[];
  return ogDialog<Attach>(
    context,
    tr.phrasesTitle,
    (context, set) {
      void toggle(PhraseDef d) => set(() {
            final i = picked.indexWhere((p) => p.$1 == d.code);
            if (i >= 0) {
              picked.removeAt(i);
            } else if (picked.length < maxPhrases) {
              picked.add((d.code, d.def));
            }
          });
      void step(int i, int by) => set(() {
            final (c, n) = picked[i];
            picked[i] = (c, ((n ?? 0) + by).clamp(0, 9999));
          });
      final shown = phraseCatalog.where((d) => d.cat == cat);
      return SizedBox(
        width: 326,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr.phraseHint, style: ogMeta(Og.mid)),
          // gewaehlt, aus anderen Gruppen
          for (final (code, n) in picked.where((p) => phraseDef(p.$1)!.cat != cat))
            OgTick(phraseText(code, n), true, onTap: () => toggle(phraseDef(code)!)),
          // gruppen
          Wrap(spacing: 12, children: [
            for (final c in PhraseCat.values)
              Semantics(
                button: true,
                selected: c == cat,
                child: InkWell(
                  onTap: () => set(() => cat = c),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text('${c == cat ? '> ' : ''}${tr.phraseCats[c.index]}', style: ogStyle(13, c == cat ? a : Og.mid)),
                    ),
                  ),
                ),
              ),
          ]),
          const Divider(height: 8, color: Og.line),
          for (final d in shown)
            Builder(builder: (context) {
              final i = picked.indexWhere((p) => p.$1 == d.code);
              final n = i < 0 ? d.def : picked[i].$2;
              final big = (d.def ?? 0) >= 15 ? 5 : 1;
              return OgTick(
                phraseText(d.code, n),
                i >= 0,
                onTap: () => toggle(d),
                trailing: d.hasNum && i >= 0
                    ? OgStepper(value: n ?? 0, max: 9999, onChanged: (v) => step(i, (v - (n ?? 0)) * big))
                    : null,
              );
            }),
          if (picked.isNotEmpty) Text(tr.phrasePicked(picked.length, 29 + phraseBytes(picked)), style: ogMeta(Og.mid)),
        ]),
      );
    },
    actions: (context) => [
      OgButton(tr.send, filled: true, onTap: () {
        if (picked.isEmpty) return;
        Navigator.pop(context, Attach.phrases(picked));
      }),
    ],
  );
}

/// Umfrage erstellen: Frage + 2 bis 8 Antworten.
Future<Attach?> composePoll(BuildContext context) {
  final q = TextEditingController();
  final opts = [TextEditingController(), TextEditingController()];
  return ogDialog<Attach>(
    context,
    tr.pollTitle,
    (context, set) => SizedBox(
      width: 326,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        OgInput(controller: q, autofocus: true, maxLength: 60, hint: tr.question),
        for (var i = 0; i < opts.length; i++)
          OgInput(controller: opts[i], maxLength: 24, hint: tr.answer(String.fromCharCode(97 + i))),
        if (opts.length < 8) OgButton(tr.addAnswer, onTap: () => set(() => opts.add(TextEditingController())),),
      ]),
    ),
    actions: (context) => [
      OgButton(tr.send, filled: true, onTap: () {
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
    tr.meetHere,
    (context, set) => SizedBox(
      width: 326,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(coordText(here.lat, here.lon), style: ogStyle(11, Og.mid)),
        OgInput(controller: label, autofocus: true, maxLength: 24, hint: tr.meetHint),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [
          for (final m in [15, 30, 60, 120])
            OgButton(m < 60 ? '$m min' : '${m ~/ 60} h', selected: mins == m, onTap: () => set(() => mins = m)),
        ]),
        const SizedBox(height: 4),
        Text(tr.at(hhmm(now.add(Duration(minutes: mins)))), style: ogStyle(12, a)),
      ]),
    ),
    actions: (context) => [
      OgButton(tr.send, filled: true, onTap: () {
        final t = now.add(Duration(minutes: mins));
        Navigator.pop(context, Attach.meet(here.lat, here.lon, DateTime(t.year, t.month, t.day, t.hour, t.minute), label.text.trim()));
      }),
    ],
  );
}

/// Foto als ASCII: Breite und Farbe waehlen, Groesse sehen.
Future<Attach?> composePhoto(BuildContext context, Backend b, Rgba img) {
  var cols = photoLook.cols;
  var color = true;
  var contrast = photoLook.contrast, bright = 0.0;
  var dots = photoLook.dots;
  Attach make() => b.photo(img.pixels, img.width, img.height,
      cols: cols, levels: 16, color: color, contrast: contrast, brightness: bright, dots: dots);
  var cur = make();
  return ogDialog<Attach>(
    context,
    tr.photoAscii,
    (context, set) => SizedBox(
      width: 326,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        PhotoView(cur, dots: dots, fontSize: 6),
        const SizedBox(height: 8),
        ViewSwitch(
          dots: dots,
          onChange: (d) => set(() {
            dots = d;
            cur = make();
          }),
        ),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final w in [48, 64, 80, 96])
            OgButton('$w', selected: cols == w, onTap: () => set(() {
                  cols = w;
                  cur = make();
                })),
          OgButton(color ? tr.colorOn : tr.colorOff, selected: color, onTap: () => set(() {
                color = !color;
                cur = make();
              })),
        ]),
        const SizedBox(height: 6),
        // Kontrast 0,5..3 in Schritten von 0,25; Helligkeit -0,5..0,5 in 0,1
        AsciiStepper(
          label: tr.contrast,
          value: (contrast - .5) / 2.5,
          onStep: (d) => set(() {
            contrast = (contrast + d * .25).clamp(.5, 3.0);
            cur = make();
          }),
          onReset: () => set(() {
            contrast = 1;
            cur = make();
          }),
        ),
        AsciiStepper(
          label: tr.brightness,
          value: (bright + .5),
          onStep: (d) => set(() {
            bright = ((bright + d * .1) * 10).round().clamp(-5, 5) / 10;
            cur = make();
          }),
          onReset: () => set(() {
            bright = 0;
            cur = make();
          }),
        ),
        const SizedBox(height: 6),
        Text(tr.photoSize(cur.charCols, cur.charRows, cur.data.length + 33), style: ogStyle(11, Og.mid)),
        if (cur.data.length > 1500) Text(tr.photoBig, style: ogStyle(10, Og.amber)),
      ]),
    ),
    actions: (context) => [OgButton(tr.send, filled: true, onTap: () => Navigator.pop(context, cur))],
  );
}

/// Regler im Terminal-Stil: "kontrast  [-] ######.... [+]". Antippen des
/// Balkens setzt zurueck.
class AsciiStepper extends StatelessWidget {
  const AsciiStepper({super.key, required this.label, required this.value, required this.onStep, this.onReset});
  final String label;

  /// 0..1
  final double value;
  final ValueChanged<int> onStep;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final n = (value.clamp(0, 1) * 12).round();
    Widget btn(String t, int d) => Semantics(
          button: true,
          label: '$label $t',
          child: InkWell(
            onTap: () => onStep(d),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              child: Text('[$t]', style: ogStyle(13, a)),
            ),
          ),
        );
    return Row(children: [
      SizedBox(width: 92, child: Text(label, style: ogStyle(13, Og.text), overflow: TextOverflow.ellipsis)),
      btn('-', -1),
      Expanded(
        child: InkWell(
          onTap: onReset,
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: OgMeter(value: n / 12, cells: 12, color: a))),
        ),
      ),
      btn('+', 1),
    ]);
  }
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
    tr.voiceTitle,
    (context, set) => SizedBox(
      width: 326,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(switch (state) {
          0 => tr.voiceIntro,
          1 => tr.recording(secs),
          _ => err ?? tr.voiceSize(((cur?.num ?? 0) / 1000).toStringAsFixed(1), (cur?.data.length ?? 0) + 30),
        }, style: ogStyle(12, state == 1 ? Og.red : Og.mid)),
        const SizedBox(height: 10),
        if (state == 0)
          OgButton(tr.recStart, onTap: () async {
            if (!await d.startRecording()) {
              set(() => err = tr.noMic);
              set(() => state = 2);
              return;
            }
            set(() => state = 1);
            t = Timer.periodic(const Duration(seconds: 1), (_) {
              set(() => secs++);
              if (secs >= 30) stop(set);
            });
          }),
        if (state == 1) OgButton(tr.stop, color: Og.red, onTap: () => stop(set)),
        if (state == 2 && cur != null)
          OgButton(tr.listen, onTap: () async {
            try {
              await d.play(b.voiceWav(cur!));
            } catch (_) {}
          }),
      ]),
    ),
    actions: (context) => [
      OgButton(tr.send, filled: true, onTap: () {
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
      tr.photo,
      (context, set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OgButton(tr.camera, onTap: () => Navigator.pop(context, true)),
        const SizedBox(height: 8),
        OgButton(tr.gallery, onTap: () => Navigator.pop(context, false)),
      ]),
    );
