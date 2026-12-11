import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import '../map/basemap.dart';
import '../map/map_view.dart';
import '../map/maps.dart';
import '../map/pack.dart';
import '../backend/session.dart';
import 'maps.dart';
import 'attach_ui.dart';
import 'shell.dart';
import 'sos.dart';
import '../l10n/strings.dart';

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
          lat: a.lat, lon: a.lon, kind: MarkerKind.meet, label: '${a.text.isEmpty ? tr.meetDefault : a.text} ${hhmm(a.time)}', id: 'm${c.index}:${m.msgId}'));
    }
  }
  for (var i = 0; i < s.sos.length; i++) {
    final al = s.sos[i];
    if (al.mine || al.attach.accM >= sosNoFixAcc * .9) continue;
    out.add(MapMarker(lat: al.attach.lat, lon: al.attach.lon, kind: MarkerKind.sos, label: sosWho(al, s), id: 's$i'));
  }
  final nowS = now.millisecondsSinceEpoch ~/ 1000;
  for (final p in s.points) {
    out.add(MapMarker(
      lat: p.lat,
      lon: p.lon,
      kind: MarkerKind.point,
      label: ogUpper(tr.markKinds[p.kind.clamp(0, MarkKinds.count - 1)]),
      id: 'p${p.id}',
      sym: MarkKinds.symbols[p.kind.clamp(0, MarkKinds.count - 1)],
      color: pointColor(p.kind),
      fade: pointFade(p, nowS),
      areaM: MarkKinds.area(p.kind),
    ));
  }
  final h = s.here;
  if (h != null) out.add(MapMarker(lat: h.lat, lon: h.lon, kind: MarkerKind.me, label: tr.you, id: 'me'));
  return out;
}

/// Gefahren rot, Sammelpunkte gelb, Versorgung gruen.
Color pointColor(int kind) => MarkKinds.hazard(kind)
    ? Og.red
    : kind == MarkKinds.meeting
        ? Og.amber
        : safeGreen;

/// Verblassen: mit dem Alter seit der letzten Bestaetigung und wenn mehr
/// widersprechen als bestaetigen (0,3 .. 1).
double pointFade(MapPoint p, int nowS) {
  final life = MarkKinds.lifeH(p.kind) * 3600;
  final age = (nowS - p.lastYesS).clamp(0, life) / life;
  var f = 1 - .6 * age;
  if (p.no >= p.yes) f *= .5;
  return f.clamp(.3, 1.0);
}

final _none = Msg(out: false, text: '', at: DateTime(2000));

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.store, required this.device, this.session});
  final ChatStore store;
  final Device device;

  /// Fuer Offline-Karten (laden, weitergeben); ohne: nur Grundkarte.
  final Session? session;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final ctl = MapController();
  BaseMap? base;
  String? note;

  /// Lange gedrueckt: hier einen Punkt setzen (Auswahl der Art offen).
  ({double lat, double lon})? pick;

  ChatStore get s => widget.store;
  MapsService? get maps => widget.session?.maps;

  /// Geladene Kartenpakete; neue Liste nur bei Aenderung (sonst kein Neuzeichnen).
  List<MapPack> packs = const [];

  void _packsChanged() {
    final p = maps?.packs ?? const <MapPack>[];
    if (p.length == packs.length && Iterable.generate(p.length).every((i) => identical(p[i], packs[i]))) return;
    if (mounted) setState(() => packs = List.unmodifiable(p));
  }

  @override
  void initState() {
    super.initState();
    maps?.addListener(_packsChanged);
    packs = List.unmodifiable(maps?.packs ?? const <MapPack>[]);
    BaseMap.load().then((b) {
      if (mounted) setState(() => base = b);
    });
    ctl.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    maps?.removeListener(_packsChanged);
    ctl.dispose();
    super.dispose();
  }

  Size get _mapSize {
    final m = MediaQuery.sizeOf(context);
    return Size(m.width, m.height - 230);
  }

  /// Ort von aussen ("auf der Karte zeigen"): hinfahren und Marker waehlen.
  bool _focus() {
    final f = s.mapFocus;
    if (f == null) return false;
    s.mapFocus = null;
    ctl.moveTo(f.lat, f.lon, zoom: 13);
    ctl.select(markersOf(s).where((m) => (m.lat - f.lat).abs() < 1e-6 && (m.lon - f.lon).abs() < 1e-6).firstOrNull);
    return true;
  }

  void _start() {
    if (_focus()) return;
    final mk = markersOf(s);
    if (mk.isNotEmpty) {
      ctl.fit([for (final m in mk) (m.lat, m.lon)], _mapSize);
    }
    if (s.here == null) _locate(center: mk.isEmpty);
  }

  Future<void> _locate({bool center = true}) async {
    setState(() => note = tr.searchingGps);
    final f = await widget.device.locate();
    if (!mounted) return;
    if (f == null) {
      setState(() => note = tr.noGps);
      return;
    }
    s.here = (lat: f.lat, lon: f.lon, acc: f.accM);
    setState(() => note = null);
    if (center) ctl.moveTo(f.lat, f.lon, zoom: 12);
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    // neuer Ort von aussen, waehrend die Karte schon offen ist
    if (s.mapFocus != null) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _focus() : null);
    final markers = markersOf(s);
    final sel = ctl.selected;
    return Column(
      children: [
        OgHeader(tr.mapTitle,
            right: Text('z ${ctl.zoom.toStringAsFixed(0)}', style: ogStyle(12, a, bold: true)),
            sub: Text(
                '${ctl.lat.abs().toStringAsFixed(4)} ${ctl.lat >= 0 ? tr.compass[0] : tr.compass[4]}  '
                '${ctl.lon.abs().toStringAsFixed(4)} ${ctl.lon >= 0 ? tr.compass[2] : tr.compass[6]}')),
        Expanded(
          child: Stack(children: [
            Positioned.fill(
              child: MapView(
                base: base,
                packs: packs,
                markers: markers,
                controller: ctl,
                onLongPress: (lat, lon) => setState(() {
                  ctl.select(null);
                  pick = (lat: lat, lon: lon);
                }),
              ),
            ),
            if (base == null) Center(child: DecodeText(tr.loadingMap, style: ogStyle(12, a))),
            Positioned(
              right: 8,
              top: 8,
              child: Column(children: [
                for (final (l, sem, f) in [
                  ('+', tr.zoomIn, () => ctl.zoomBy(1)),
                  ('-', tr.zoomOut, () => ctl.zoomBy(-1)),
                  ('@', tr.toMe, () => s.here == null ? _locate() : ctl.moveTo(s.here!.lat, s.here!.lon, zoom: 12)),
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
            if (widget.session case final se?)
              Positioned(
                right: 8,
                bottom: 26,
                child: Container(
                  color: Og.bg,
                  child: OgButton(tr.mapsBtn,
                      minHeight: 36,
                      fontSize: 11,
                      onTap: () => MapsScreen.open(context, se.maps, widget.device,
                          onSend: (ctx, p) => sendMapDialog(ctx, se, p), hosts: se.mapHosts)),
                ),
              ),
          ]),
        ),
        if (pick case final p?)
          _AddPoint(
            onPick: (k) {
              final err = s.addPoint(k, p.lat, p.lon);
              setState(() {
                pick = null;
                note = err ?? tr.markSent(tr.markKinds[k]);
              });
            },
            onClose: () => setState(() => pick = null),
          )
        else if (sel != null)
          _Info(m: sel, store: s, onClose: () => ctl.select(null))
        else
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(10, 4, 10, 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Og.panel, border: Border.all(color: Og.frame)),
            child: Text(tr.markHint, textAlign: TextAlign.center, style: ogStyle(11, Og.text)),
          ),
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
    if (m.kind == MarkerKind.point) {
      final p = store.points.where((x) => 'p${x.id}' == m.id).firstOrNull;
      if (p != null) return _PointInfo(p: p, store: store, onClose: onClose);
    }
    final color = switch (m.kind) {
      MarkerKind.sos => Og.red,
      MarkerKind.meet => Og.amber,
      _ => a,
    };
    final title = switch (m.kind) {
      MarkerKind.me => tr.you,
      MarkerKind.contact => m.label,
      MarkerKind.meet => '>> ${m.label}',
      MarkerKind.sos => '!! sos ${m.label}',
      MarkerKind.point => '${m.symbol} ${m.label}',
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
                coordText(m.lat, m.lon),
                style: ogStyle(11, Og.text)),
            if (d.isNotEmpty) Text(d, style: ogStyle(11, Og.mid)),
          ]),
        ),
        if (peer != null) OgButton(tr.chat, onTap: () => store.openChat(peer), minHeight: 36),
        const SizedBox(width: 6),
        OgButton('x', onTap: onClose, minHeight: 36, semantic: tr.close),
      ]),
    );
  }
}

/// Punkt der Lagekarte: Art, Bestaetigungen, Alter, abstimmen.
class _PointInfo extends StatelessWidget {
  const _PointInfo({required this.p, required this.store, required this.onClose});
  final MapPoint p;
  final ChatStore store;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final color = pointColor(p.kind);
    final k = p.kind.clamp(0, MarkKinds.count - 1);
    final now = store.clock();
    final at = DateTime.fromMillisecondsSinceEpoch(p.lastYesS * 1000);
    final left = DateTime.fromMillisecondsSinceEpoch((p.timeS + MarkKinds.lifeH(k) * 3600) * 1000).difference(now);
    final d = distanceFrom(store, p.lat, p.lon);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: color.o(.5)))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('${MarkKinds.symbols[k]} ${tr.markKinds[k]}', style: ogStyle(13, color, bold: true))),
          OgButton('x', onTap: onClose, minHeight: 32, semantic: tr.close),
        ]),
        Text(tr.markInfo(p.yes, p.no, inMinutes(at, now)), style: ogStyle(11, Og.text)),
        Text(
            [
              if (d.isNotEmpty) d,
              tr.markLeft(tr.duration(left.inHours ~/ 24, left.inHours % 24)),
            ].join(' · '),
            style: ogStyle(10, Og.mid)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
              child: OgButton(tr.markYes,
                  color: safeGreen, filled: p.mine == 1, minHeight: 34, fontSize: 11, onTap: () => store.votePoint(p, true))),
          const SizedBox(width: 6),
          Expanded(
              child: OgButton(tr.markNo,
                  color: Og.red, filled: p.mine == 0, minHeight: 34, fontSize: 11, onTap: () => store.votePoint(p, false))),
        ]),
      ]),
    );
  }
}

/// Auswahl der Art fuer einen neuen Punkt.
class _AddPoint extends StatelessWidget {
  const _AddPoint({required this.onPick, required this.onClose});
  final ValueChanged<int> onPick;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final w = (MediaQuery.sizeOf(context).width - 24 - 12) / 3;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: a.o(.5)))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(tr.markAddTitle, style: ogStyle(12, a, bold: true))),
          OgButton('x', onTap: onClose, minHeight: 30, semantic: tr.close),
        ]),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var k = 0; k < MarkKinds.count; k++)
            SizedBox(
              width: w,
              child: OgButton('${MarkKinds.symbols[k]} ${tr.markKinds[k]}',
                  color: pointColor(k), minHeight: 32, fontSize: 10, onTap: () => onPick(k)),
            ),
        ]),
      ]),
    );
  }
}

/// Kartenpaket freigeben und erklaeren, wie das andere Handy es holt.
Future<void> sendMapDialog(BuildContext context, Session session, MapPack p) async {
  final urls = await session.offerMap(p, standOf(p));
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      final a = OgScope.of(context).accent;
      return Dialog(
        backgroundColor: Og.bg,
        shape: RoundedRectangleBorder(side: BorderSide(color: a)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr.mapsSendTitle, style: ogStyle(13, a, bold: true)),
            const SizedBox(height: 4),
            Text(packLabel(p), style: ogStyle(11, Og.text)),
            const SizedBox(height: 8),
            Text(tr.mapsSendInfo, style: ogStyle(11, Og.dim)),
            if (urls.isNotEmpty) ...[
              const SizedBox(height: 6),
              for (final u in urls.take(3)) Text(u, style: ogStyle(10, Og.mid)),
            ],
            const SizedBox(height: 10),
            OgButton(tr.mapsStop, minHeight: 36, onTap: () => Navigator.of(ctx).pop()),
          ]),
        ),
      );
    },
  );
}
