import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import '../map/basemap.dart';
import '../map/map_view.dart';
import 'attach_ui.dart';
import 'shell.dart';
import 'sos.dart';

/// Treffpunkte so lange nach ihrer Uhrzeit noch zeigen.
const meetKeep = Duration(hours: 3);

/// Alles, was auf die Karte gehoert: ich, letzte geteilte Position je Kontakt,
/// Treffpunkte, Notrufe.
List<MapMarker> markersOf(ChatStore s) {
  final out = <MapMarker>[];
  final now = s.clock();
  for (final c in s.backend.contacts.skip(1)) {
    final msgs = s.of(c.index);
    final pos = msgs.lastWhere((m) => !m.out && m.attach?.kind == AttachKind.position, orElse: () => _none);
    if (!identical(pos, _none)) {
      final a = pos.attach!;
      out.add(MapMarker(lat: a.lat, lon: a.lon, kind: MarkerKind.contact, label: '${c.name} ${hhmm(pos.at)}', id: 'c${c.index}'));
    }
    for (final m in msgs) {
      final a = m.attach;
      if (a?.kind != AttachKind.meet || a!.time.isBefore(now.subtract(meetKeep))) continue;
      out.add(MapMarker(
          lat: a.lat, lon: a.lon, kind: MarkerKind.meet, label: '${a.text.isEmpty ? 'treffpunkt' : a.text} ${hhmm(a.time)}', id: 'm${c.index}:${m.msgId}'));
    }
  }
  for (var i = 0; i < s.sos.length; i++) {
    final al = s.sos[i];
    if (al.mine || al.attach.accM >= sosNoFixAcc * .9) continue;
    out.add(MapMarker(lat: al.attach.lat, lon: al.attach.lon, kind: MarkerKind.sos, label: sosWho(al, s), id: 's$i'));
  }
  final h = s.here;
  if (h != null) out.add(MapMarker(lat: h.lat, lon: h.lon, kind: MarkerKind.me, label: 'du', id: 'me'));
  return out;
}

final _none = Msg(out: false, text: '', at: DateTime(2000));

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.store, required this.device});
  final ChatStore store;
  final Device device;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final ctl = MapController();
  BaseMap? base;
  String? note;

  ChatStore get s => widget.store;

  @override
  void initState() {
    super.initState();
    BaseMap.load().then((b) {
      if (mounted) setState(() => base = b);
    });
    ctl.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  Size get _mapSize {
    final m = MediaQuery.sizeOf(context);
    return Size(m.width, m.height - 230);
  }

  void _start() {
    final f = s.mapFocus;
    if (f != null) {
      s.mapFocus = null;
      ctl.moveTo(f.lat, f.lon, zoom: 13);
      ctl.select(markersOf(s).where((m) => (m.lat - f.lat).abs() < 1e-6 && (m.lon - f.lon).abs() < 1e-6).firstOrNull);
      return;
    }
    final mk = markersOf(s);
    if (mk.isNotEmpty) {
      ctl.fit([for (final m in mk) (m.lat, m.lon)], _mapSize);
    }
    if (s.here == null) _locate(center: mk.isEmpty);
  }

  Future<void> _locate({bool center = true}) async {
    setState(() => note = 'suche gps ...');
    final f = await widget.device.locate();
    if (!mounted) return;
    if (f == null) {
      setState(() => note = 'kein gps');
      return;
    }
    s.here = (lat: f.lat, lon: f.lon, acc: f.accM);
    setState(() => note = null);
    if (center) ctl.moveTo(f.lat, f.lon, zoom: 12);
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final markers = markersOf(s);
    final sel = ctl.selected;
    return Column(
      children: [
        OgHeader('> karte',
            right: Text(
                'z ${ctl.zoom.toStringAsFixed(0)} · ${ctl.lat.abs().toStringAsFixed(3)}${ctl.lat >= 0 ? 'n' : 's'} '
                '${ctl.lon.abs().toStringAsFixed(3)}${ctl.lon >= 0 ? 'o' : 'w'}',
                style: ogStyle(10, Og.dim))),
        Expanded(
          child: Stack(children: [
            Positioned.fill(child: MapView(base: base, markers: markers, controller: ctl)),
            if (base == null) Center(child: DecodeText('lade karte ...', style: ogStyle(12, a))),
            Positioned(
              right: 8,
              top: 8,
              child: Column(children: [
                for (final (l, sem, f) in [
                  ('+', 'hineinzoomen', () => ctl.zoomBy(1)),
                  ('-', 'herauszoomen', () => ctl.zoomBy(-1)),
                  ('@', 'zu mir', () => s.here == null ? _locate() : ctl.moveTo(s.here!.lat, s.here!.lon, zoom: 12)),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      color: Og.bg,
                      width: 44,
                      child: OgButton(l, onTap: f, minHeight: 40, fontSize: 15, semantic: sem),
                    ),
                  ),
              ]),
            ),
            if (note != null) Positioned(left: 8, top: 8, child: Text(note!, style: ogStyle(11, Og.amber))),
          ]),
        ),
        if (sel != null) _Info(m: sel, store: s, onClose: () => ctl.select(null)),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.m, required this.store, required this.onClose});
  final MapMarker m;
  final ChatStore store;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final color = switch (m.kind) {
      MarkerKind.sos => Og.red,
      MarkerKind.meet => Og.amber,
      _ => a,
    };
    final title = switch (m.kind) {
      MarkerKind.me => 'du',
      MarkerKind.contact => m.label,
      MarkerKind.meet => '>> ${m.label}',
      MarkerKind.sos => '!! sos ${m.label}',
    };
    final peer = switch (m.kind) {
      MarkerKind.contact => int.tryParse(m.id.substring(1)),
      MarkerKind.meet => int.tryParse(m.id.substring(1).split(':').first),
      _ => null,
    };
    final d = m.kind == MarkerKind.me ? '' : distanceFrom(store, m.lat, m.lon);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: color.o(.5)))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: ogStyle(13, color, bold: true)),
            Text(
                '${m.lat.abs().toStringAsFixed(5)} ${m.lat >= 0 ? 'n' : 's'}  ${m.lon.abs().toStringAsFixed(5)} ${m.lon >= 0 ? 'o' : 'w'}',
                style: ogStyle(11, Og.text)),
            if (d.isNotEmpty) Text(d, style: ogStyle(11, Og.mid)),
          ]),
        ),
        if (peer != null) OgButton('chat', onTap: () => store.openChat(peer), minHeight: 36),
        const SizedBox(width: 6),
        OgButton('x', onTap: onClose, minHeight: 36, semantic: 'schliessen'),
      ]),
    );
  }
}
