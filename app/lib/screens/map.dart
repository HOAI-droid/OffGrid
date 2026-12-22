import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import '../map/basemap.dart';
import '../map/map_view.dart';
import '../map/maps.dart';
import '../map/pack.dart';
import '../map/regions.dart';
import '../backend/session.dart';
import '../backend/storage.dart' show KeyValueStore;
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
  // geteilte Standorte: die neueste Position mit ihrem Alter
  final hide = {for (final c in s.backend.contacts) if (c.blocked) c.key};
  final live = <int>{};
  for (final (p, m) in s.live.running(mine: false)) {
    if (hide.contains(m.from)) continue;
    if (p > 0) live.add(p);
    final a = m.attach!;
    out.add(MapMarker(
        lat: a.lat,
        lon: a.lon,
        kind: MarkerKind.contact,
        label: p > 0 ? s.backend.contacts[p].name : s.memberName(p, m.from),
        sub: liveAge(a.liveAt, now),
        id: 'live${a.num}:${p > 0 ? p : m.from}'));
  }
  for (final c in s.backend.contacts.skip(1)) {
    final msgs = s.of(c.index);
    final pos = msgs.lastWhere((m) => !m.out && m.attach?.kind == AttachKind.position, orElse: () => _none);
    if (!identical(pos, _none) && !live.contains(c.index)) {
      final a = pos.attach!;
      out.add(MapMarker(lat: a.lat, lon: a.lon, kind: MarkerKind.contact, label: '${c.name} ${hhmm(pos.at)}', id: 'c${c.index}'));
    }
    for (final m in msgs) {
      final a = m.attach;
      if (a?.kind != AttachKind.meet || a!.time.isBefore(now.subtract(meetKeep))) continue;
      out.add(MapMarker(
          lat: a.lat, lon: a.lon, kind: MarkerKind.meet, label: ogUpper(tr.meetDefault), sub: '${a.text.isEmpty ? '' : '${a.text} '}${hhmm(a.time)}', id: 'm${c.index}:${m.msgId}'));
    }
  }
  for (var i = 0; i < s.sos.length; i++) {
    final al = s.sos[i];
    if (al.mine || al.attach.accM >= sosNoFixAcc * .9) continue;
    out.add(MapMarker(lat: al.attach.lat, lon: al.attach.lon, kind: MarkerKind.sos, label: 'SOS', sub: sosWho(al, s), id: 's$i'));
  }
  final nowS = now.millisecondsSinceEpoch ~/ 1000;
  for (final p in s.points) {
    final k = p.kind.clamp(0, MarkKinds.count - 1);
    // Feuer, Flut, Einsturz: `(!) GEFAHR` und darunter, was es ist
    final special = k > MarkKinds.blocked;
    out.add(MapMarker(
      lat: p.lat,
      lon: p.lon,
      kind: MarkerKind.point,
      label: ogUpper(tr.markKinds[special ? MarkKinds.danger : k]),
      sub: special ? tr.markKinds[k] : '',
      id: 'p${p.id}',
      sym: markSymbol(k),
      color: pointColor(p.kind),
      fade: pointFade(p, nowS),
      areaM: MarkKinds.area(p.kind),
    ));
  }
  if (s.found case final f?) {
    out.add(MapMarker(lat: f.lat, lon: f.lon, kind: MarkerKind.point, label: ogUpper(f.name), id: 'found', sym: '[${f.sign}]'));
  }
  final h = s.here;
  if (h != null) out.add(MapMarker(lat: h.lat, lon: h.lon, kind: MarkerKind.me, label: ogUpper(tr.youHere), id: 'me'));
  return out;
}

/// Zeichen auf der Karte: Gefahr `(!)`, Sperrung `[x]`, Sammelpunkt `(+)`,
/// Wasser `(~)`, alles andere `(zeichen)`.
String markSymbol(int k) => switch (k) {
      MarkKinds.blocked => '[x]',
      MarkKinds.meeting => '(+)',
      MarkKinds.doctor => '(H)',
      MarkKinds.network => '(i)',
      _ when MarkKinds.hazard(k) => '(!)',
      _ => '(${MarkKinds.symbols[k]})',
    };

/// Gefahren rot, Sammelpunkte gelb, Wasser blau, andere Versorgung gruen.
Color pointColor(int kind) => MarkKinds.hazard(kind)
    ? Og.red
    : kind == MarkKinds.meeting
        ? Og.amber
        : kind == MarkKinds.water
            ? Og.water
            : safeGreen;

/// Verblassen: mit dem Alter seit der letzten Bestaetigung und wenn mehr
/// widersprechen als bestaetigen (0,6 .. 1, damit es lesbar bleibt).
double pointFade(MapPoint p, int nowS) {
  final life = MarkKinds.lifeH(p.kind) * 3600;
  final age = (nowS - p.lastYesS).clamp(0, life) / life;
  var f = 1 - .6 * age;
  if (p.no >= p.yes) f *= .5;
  return f.clamp(.6, 1.0);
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
  Regions? regions;
  String? note;

  /// Hinweis "lange druecken": nur, bis man es einmal gemacht hat.
  bool hint = false;

  /// Hier fehlt die genaue Karte des Landes (oder sie ist veraltet).
  Country? lacking;
  bool lackingOld = false;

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
    unawaited(_checkCountry());
  }

  KeyValueStore? get _kv => widget.session?.kv;

  /// Ist das Land, in dem man gerade ist, genau geladen? Sonst einmal anbieten.
  Future<void> _checkCountry() async {
    final h = s.here, m = maps, r = regions;
    if (h == null || m == null || r == null || !m.available) return;
    final c = r.countryAt(h.lat, h.lon);
    final st = c == null ? CountryMap.ok : m.countryState(c);
    final skip = c != null && (await _kv?.read('mapSkip') ?? '').split(',').contains('${c.iso}${st.name}');
    if (!mounted) return;
    setState(() {
      lacking = st == CountryMap.ok || skip ? null : c;
      lackingOld = st == CountryMap.old;
    });
  }

  Future<void> _skipCountry() async {
    final c = lacking;
    if (c == null) return;
    final tag = '${c.iso}${(lackingOld ? CountryMap.old : CountryMap.missing).name}';
    setState(() => lacking = null);
    final had = await _kv?.read('mapSkip') ?? '';
    await _kv?.write('mapSkip', had.isEmpty ? tag : '$had,$tag');
  }

  void _longPress(double lat, double lon) {
    setState(() {
      ctl.select(null);
      pick = (lat: lat, lon: lon);
      hint = false;
    });
    unawaited(_kv?.write('mapHint', '1'));
  }

  @override
  void initState() {
    super.initState();
    maps?.addListener(_packsChanged);
    packs = List.unmodifiable(maps?.packs ?? const <MapPack>[]);
    BaseMap.load().then((b) {
      if (mounted) setState(() => base = b);
    });
    Regions.load().then((r) {
      if (!mounted) return;
      setState(() => regions = r);
      _checkCountry();
    });
    unawaited(() async {
      final seen = await _kv?.read('mapHint') == '1';
      if (mounted) setState(() => hint = !seen);
    }());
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
    final p = s.found, h = s.here;
    if (p == null || p.lat != f.lat || p.lon != f.lon) {
      ctl.moveTo(f.lat, f.lon, zoom: 13);
    } else if (h != null && !p.wide && distanceM(h.lat, h.lon, p.lat, p.lon) < 5000) {
      // nah: Treffer und mich zusammen zeigen
      ctl.fit([(h.lat, h.lon), (p.lat, p.lon)], _mapSize, maxZ: 15);
    } else {
      ctl.moveTo(p.lat, p.lon, zoom: p.wide ? 12 : 14.5);
    }
    ctl.select(markersOf(s).where((m) => (m.lat - f.lat).abs() < 1e-6 && (m.lon - f.lon).abs() < 1e-6).firstOrNull);
    return true;
  }

  void _start() {
    if (_focus()) return;
    final mk = markersOf(s);
    if (s.mapCam case final c?) {
      s.mapCam = null;
      ctl.moveTo(c.lat, c.lon, zoom: c.zoom);
    } else if (mk.isNotEmpty) {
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
    unawaited(_checkCountry());
    if (center) ctl.moveTo(f.lat, f.lon, zoom: 13);
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    // neuer Ort von aussen, waehrend die Karte schon offen ist
    if (s.mapFocus != null) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _focus() : null);
    final markers = markersOf(s);
    // ein geteilter Standort bewegt sich oder endet, waehrend er gewaehlt ist
    final was = ctl.selected;
    final sel = was == null || !was.id.startsWith('live') ? was : markers.where((m) => m.id == was.id).firstOrNull;
    final town = _town();
    Widget tap(String t, String sem, VoidCallback on, {double w = 34}) => Semantics(
          button: true,
          label: sem,
          child: InkWell(
            onTap: on,
            child: Container(width: w, height: 48, alignment: Alignment.center, child: Text(t, style: ogStyle(13, Og.text))),
          ),
        );
    final hintH = MediaQuery.textScalerOf(context).scale(OgType.body) * 1.27 * 2 + 18;
    final plain = hint && pick == null && sel == null;
    final findWord = '[${tr.mapSearch}]';
    final findW = (TextPainter(text: TextSpan(text: findWord, style: ogStyle(13, a)), textDirection: TextDirection.ltr, textScaler: MediaQuery.textScalerOf(context))..layout()).width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OgHeader(town == null ? tr.mapTitle.replaceFirst('> ', '') : '${tr.mapTitle.replaceFirst('> ', '')}: $town',
            actionWidth: 84 + findW,
            action: Row(mainAxisSize: MainAxisSize.min, children: [
              _HeadWord(findWord, a, () {
                s.mapCam = (lat: ctl.lat, lon: ctl.lon, zoom: ctl.zoom);
                Shell.open(context, SubPage.mapFind);
              }),
              tap('[-]', tr.zoomOut, () => ctl.zoomBy(-1)),
              tap('[+]', tr.zoomIn, () => ctl.zoomBy(1)),
            ]),
            sub: Text('${ctl.lat.abs().toStringAsFixed(4)} ${ogUpper(ctl.lat >= 0 ? tr.compass[0] : tr.compass[4])}  '
                '${ctl.lon.abs().toStringAsFixed(4)} ${ogUpper(ctl.lon >= 0 ? tr.compass[2] : tr.compass[6])}')),
        for (final (p, m) in s.live.running(mine: true)) _LiveBar(who: liveWho(s, p), m: m, store: s),
        Expanded(
          child: Stack(children: [
            Positioned.fill(
              child: MapView(
                base: base,
                regions: regions,
                packs: packs,
                markers: markers,
                controller: ctl,
                foot: plain ? hintH + 20 : 0,
                onLongPress: _longPress,
              ),
            ),
            if (base == null) Center(child: DecodeText(tr.loadingMap, style: ogStyle(13, a))),
            if (note != null)
              Positioned(
                left: 16,
                right: 16,
                top: 10,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Container(color: Og.bg.o(.8), padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(note!, style: ogStyle(13, Og.amber))),
                ),
              ),
            if (lacking case final c? when note == null)
              Positioned(
                left: 12,
                right: 12,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                  decoration: BoxDecoration(color: Og.panelActive, border: Border.all(color: Og.frame, width: 1.2)),
                  child: Row(children: [
                    Expanded(child: Text(lackingOld ? tr.mapOldCountry(c.name) : tr.mapNoCountry(c.name), style: ogStyle(13, Og.text))),
                    OgButton(tr.mapsGet, upper: false, color: a, onTap: () => Shell.open(context, SubPage.maps)),
                    _MapWord('x', tr.close, _skipCountry),
                  ]),
                ),
              ),
            // zu mir: klein, unten rechts auf Hoehe des Massstabs
            Positioned(
              right: 14,
              bottom: plain ? hintH + 14 : 0,
              child: _MapWord('[*]', tr.toMe, () => s.here == null ? _locate() : ctl.moveTo(s.here!.lat, s.here!.lon, zoom: 13)),
            ),
            if (plain)
              Positioned(
                left: 14,
                right: 14,
                bottom: 18,
                child: IgnorePointer(
                  child: Container(
                    alignment: Alignment.center,
                    height: hintH,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(color: Og.panelActive, border: Border.all(color: Og.frame, width: 1.4)),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(tr.markHint, textAlign: TextAlign.center, style: ogStyle(13, Og.text, height: 1.27)),
                    ),
                  ),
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
          sel.id == 'found' && s.found != null
              ? _FoundInfo(
                  p: s.found!,
                  store: s,
                  onSend: _sendFound,
                  onClose: () {
                    s.found = null;
                    ctl.select(null);
                  })
              : _Info(m: sel, store: s, onClose: () => ctl.select(null)),
      ],
    );
  }

  /// Treffer an einen Kontakt oder eine Gruppe schicken.
  Future<void> _sendFound() async {
    final p = s.found, to = await pickChat(context, s);
    if (p == null || to == null || !mounted) return;
    s.send(to.$1, PlaceNote([p.name, if (p.kind.isNotEmpty) p.kind].join(' · '), p.lat, p.lon).text);
    setState(() => note = tr.findSent(to.$2));
  }

  /// Naechster groesserer Ort zur Kartenmitte (erst ab Stadt-Massstab); aus den
  /// geladenen Karten, sonst aus der Grundkarte.
  String? _town() {
    if (ctl.zoom < 8) return null;
    for (final p in packs) {
      if (p.townNear(ctl.cx, ctl.cy) case final t?) return t;
    }
    final b = base;
    if (b == null || ctl.zoom < 8) return null;
    var best = double.infinity;
    String? name;
    for (final p in b.places) {
      final dx = p.x - ctl.cx, dy = p.y - ctl.cy, d = dx * dx + dy * dy;
      if (d < best) {
        best = d;
        name = p.name;
      }
    }
    // weiter weg als etwa ein halber Bildschirm bei Zoom 9: lieber kein Name
    return best < .0012 * .0012 ? name : null;
  }
}

/// Balken ueber der Karte, solange ich meinen Standort teile.
class _LiveBar extends StatelessWidget {
  const _LiveBar({required this.who, required this.m, required this.store});
  final String who;
  final Msg m;
  final ChatStore store;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(color: Og.panelActive, border: Border(bottom: BorderSide(color: a, width: 1.2))),
      child: Row(children: [
        Expanded(
          child: Text('[*] ${tr.liveTo(who)} · ${liveSpan(m.attach!.time.difference(store.clock()))}',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: ogStyle(13, a)),
        ),
        const SizedBox(width: 8),
        IntrinsicWidth(child: LiveStop(color: Og.text, onTap: () => store.live.end(m))),
      ]),
    );
  }
}

/// Wort in der Kopfzeile: `[suchen]`.
class _HeadWord extends StatelessWidget {
  const _HeadWord(this.text, this.color, this.onTap);
  final String text;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            child: Text(text, style: ogStyle(13, color)),
          ),
        ),
      );
}

/// Treffer der Suche: Name, Entfernung, `[ senden ]`.
class _FoundInfo extends StatelessWidget {
  const _FoundInfo({required this.p, required this.store, required this.onSend, required this.onClose});
  final FoundPlace p;
  final ChatStore store;
  final VoidCallback onSend, onClose;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final d = distanceFrom(store, p.lat, p.lon);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: a, width: 1.2))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p.sign} ${p.name}', style: ogTitle(a)),
            Text(d.isEmpty ? coordText(p.lat, p.lon) : d, style: ogStyle(13, Og.text)),
            Text([if (p.kind.isNotEmpty) p.kind, if (d.isNotEmpty) tr.beeline].join(' · '), style: ogMeta(Og.mid)),
          ]),
        ),
        const SizedBox(width: 8),
        OgButton(tr.send, onTap: onSend),
        const SizedBox(width: 6),
        OgButton('x', onTap: onClose, semantic: tr.close),
      ]),
    );
  }
}

class _MapWord extends StatelessWidget {
  const _MapWord(this.text, this.sem, this.onTap);
  final String text;
  final String? sem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: sem,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 44),
            height: 44,
            alignment: Alignment.center,
            child: Container(color: Og.bg.o(.8), padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(text, style: ogStyle(13, Og.text))),
          ),
        ),
      );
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
      MarkerKind.contact => m.sub.isEmpty ? m.label : '${m.label} · ${m.sub}',
      MarkerKind.meet => '(+) ${m.label} · ${m.sub}',
      MarkerKind.sos => '!! SOS ${m.sub}',
      MarkerKind.point => '${m.symbol} ${m.label}',
    };
    final peer = switch (m.kind) {
      // `live77:1`, bei Gruppen steht dort der Schluessel
      MarkerKind.contact when m.id.startsWith('live') => int.tryParse(m.id.split(':').last),
      MarkerKind.contact => int.tryParse(m.id.substring(1)),
      MarkerKind.meet => int.tryParse(m.id.substring(1).split(':').first),
      _ => null,
    };
    final d = m.kind == MarkerKind.me ? '' : distanceFrom(store, m.lat, m.lon);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: color, width: 1.2))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: ogTitle(color)),
            Text(
                coordText(m.lat, m.lon),
                style: ogStyle(13, Og.text)),
            if (d.isNotEmpty) Text(d, style: ogMeta(Og.mid)),
          ]),
        ),
        if (peer != null) OgButton(tr.chat, onTap: () => store.openChat(peer),),
        const SizedBox(width: 6),
        OgButton('x', onTap: onClose, semantic: tr.close),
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
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: color, width: 1.2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('${markSymbol(k)} ${tr.markKinds[k]}', style: ogTitle(color))),
          OgButton('x', onTap: onClose, semantic: tr.close),
        ]),
        Text(tr.markInfo(p.yes, p.no, inMinutes(at, now), p.yesKnown), style: ogStyle(13, Og.text)),
        Text(
            [
              if (d.isNotEmpty) d,
              tr.markLeft(tr.duration(left.inHours ~/ 24, left.inHours % 24)),
            ].join(' · '),
            style: ogMeta(Og.mid)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
              child: OgButton(tr.markYes,
                  color: safeGreen, selected: p.mine == 1, onTap: () => store.votePoint(p, true))),
          const SizedBox(width: 6),
          Expanded(
              child: OgButton(tr.markNo,
                  color: Og.red, selected: p.mine == 0, onTap: () => store.votePoint(p, false))),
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
    final w = (MediaQuery.sizeOf(context).width - 32 - 12) / 3;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: a, width: 1.2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(tr.markAddTitle, style: ogTitle(Og.text))),
          OgButton('x', onTap: onClose, semantic: tr.close),
        ]),
        const SizedBox(height: 4),
        Wrap(spacing: 6, children: [
          for (var k = 0; k < MarkKinds.count; k++)
            SizedBox(
              width: w,
              child: OgButton('${markSymbol(k)} ${tr.markKinds[k]}',
                  color: pointColor(k), onTap: () => onPick(k)),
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
  await ogDialog<void>(
    context,
    tr.mapsSendTitle,
    (context, set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(packLabel(p), style: ogStyle(13, Og.text)),
      const SizedBox(height: 8),
      Text(tr.mapsSendInfo, style: ogMeta(Og.mid)),
      const SizedBox(height: 6),
      for (final u in urls.take(3)) Text(u, style: ogStyle(13, Og.text)),
    ]),
    actions: (context) => [OgButton(tr.mapsStop, onTap: () => Navigator.of(context).pop())],
  );
}
