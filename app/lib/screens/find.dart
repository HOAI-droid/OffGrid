// Karte > suchen: Orte, Strassen und wichtige Stellen aus den geladenen Karten,
// ohne Eingabe das Naechste jeder Art. Aufbau: siehe docs/DESIGN.md.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../l10n/strings.dart';
import '../map/basemap.dart';
import '../map/find.dart';
import '../map/map_scene.dart' show PoiSign, poiSigns;
import '../map/maps.dart';
import '../map/pack.dart';
import 'pages.dart' show SubScreen;

/// Was "in der nähe" zeigt, das Dringendste zuerst.
const nearKinds = [
  PK.hospital, PK.pharmacy, PK.doctor, PK.police, PK.drinkingWater, PK.toilets, PK.shelter, PK.supermarket, PK.fuel, PK.station, PK.tram, PK.bus, //
];

/// Zeichen einer Stelle im Kaestchen, wie auf der Karte.
class PoiBox extends StatelessWidget {
  const PoiBox(this.sign, {super.key});
  final PoiSign sign;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(border: Border.all(color: Color.lerp(Og.bg, sign.color, .6)!)),
        child: Text(sign.sign, style: ogStyle(13, sign.color, bold: true, height: 1.2)),
      );
}

PoiSign? signOf(int kind) => poiSigns.where((s) => s.kind == kind).firstOrNull;

class MapFindPage extends StatefulWidget {
  const MapFindPage({super.key, required this.store, required this.maps, required this.onPick, required this.onLoad});
  final ChatStore store;
  final MapsService? maps;

  /// Treffer angetippt: auf der Karte zeigen.
  final ValueChanged<FoundPlace> onPick;

  /// Genaue Umgebungskarte fuer diesen Ort laden; null: am eigenen Standort.
  final void Function(({double lat, double lon})? at) onLoad;

  @override
  State<MapFindPage> createState() => _MapFindPageState();
}

class _MapFindPageState extends State<MapFindPage> {
  final _text = TextEditingController();
  MapFinder? finder;
  FindResult result = FindResult();
  Timer? _wait;

  /// "andere umgebung laden": der naechste angetippte Ort wird geladen.
  bool loadNext = false;

  ChatStore get s => widget.store;
  List<MapPack> _packs = const [];

  @override
  void initState() {
    super.initState();
    // noch ein Treffer auf der Karte: dieselbe Suche fortsetzen
    if (s.found != null) {
      _text.text = s.mapQuery;
      _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
    }
    widget.maps?.addListener(_mapsChanged);
    unawaited(_open());
  }

  @override
  void dispose() {
    widget.maps?.removeListener(_mapsChanged);
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _mapsChanged() {
    final p = widget.maps?.packs ?? const <MapPack>[];
    if (p.length != _packs.length || Iterable.generate(p.length).any((i) => !identical(p[i], _packs[i]))) unawaited(_open());
  }

  Future<void> _open() async {
    _packs = List.of(widget.maps?.packs ?? const <MapPack>[]);
    final base = await BaseMap.load();
    if (!mounted) return;
    final at = s.here != null ? (lat: s.here!.lat, lon: s.here!.lon) : (lat: s.mapCam?.lat ?? 51.0, lon: s.mapCam?.lon ?? 10.0);
    final f = finder = MapFinder(base: base, packs: _packs, lat: at.lat, lon: at.lon);
    await f.prepare(() {
      if (mounted && identical(finder, f)) setState(_search);
    });
  }

  void _search() => result = finder?.find(_text.text) ?? FindResult();

  void _typed(String _) {
    s.mapQuery = _text.text;
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(_search);
    });
  }

  void _pick(Hit h) {
    final p = h.spot;
    if (loadNext && p.place) return widget.onLoad((lat: p.lat, lon: p.lon));
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onPick(FoundPlace(lat: p.lat, lon: p.lon, name: p.label, kind: [p.kindLabel, ?h.town].join(' · '), sign: signOf(p.kind)?.sign ?? '>', wide: p.place && p.kind <= PK.village));
  }

  @override
  Widget build(BuildContext context) {
    final f = finder, r = result;
    final typed = foldName(_text.text).length >= 2;
    final near = f == null || typed || loadNext ? const <Hit>[] : f.nearest(nearKinds);
    Widget panel(String title, List<Hit> hits, {bool kinds = false}) => HatchPanel(
          title: title,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Column(children: [for (final h in hits) _HitRow(h, f!, byKind: kinds, onTap: () => _pick(h))]),
        );
    final cat = r.category;
    return SubScreen(
      title: tr.mapSearch,
      lined: true,
      trail: '> ${tr.tabs[1].substring(2)} > ${tr.mapSearch}',
      children: [
        const SizedBox(height: 8),
        OgInput(controller: _text, label: tr.mapSearchLabel, hint: tr.mapSearchHint, onChanged: _typed),
        if (loadNext) Padding(padding: const EdgeInsets.only(top: 10), child: Text(tr.findLoadAsk, style: ogStyle(13, Og.amber))),
        if (typed) ...[
          if (loadNext) ...[
            if (r.places.isNotEmpty) panel(tr.findPlaces, r.places),
          ] else ...[
            if (r.nearest.isNotEmpty) panel(signOf(cat!) == null ? '' : tr.legendPoi[poiSigns.indexWhere((s) => s.kind == cat)], r.nearest),
            if (r.places.isNotEmpty) panel(tr.findPlaces, r.places),
            if (r.streets.isNotEmpty) panel(tr.findStreets, r.streets),
            if (r.spots.isNotEmpty) panel(tr.findSpots, r.spots),
          ],
          if (f != null && f.ready && (loadNext ? r.places.isEmpty : r.isEmpty))
            Padding(padding: const EdgeInsets.only(top: 14), child: Text(tr.findNothing, style: ogStyle(13, Og.mid))),
        ] else if (near.isNotEmpty)
          panel(tr.findNear, near, kinds: true),
        if (f != null && !f.ready) Padding(padding: const EdgeInsets.only(top: 14), child: Text(tr.findWorking, style: ogStyle(13, Og.mid))),
        if (f != null && f.ready && !loadNext) ?_exact(f, typed ? r : null),
        const SizedBox(height: 12),
        Text(s.here == null ? tr.findFromCenter : tr.findNote, style: ogMeta(Og.mid)),
        if (widget.maps?.available != true) Text(tr.mapsNoWeb, style: ogMeta(Og.mid)),
      ],
    );
  }

  /// Kasten: Apotheken und Nebenstrassen gibt es nur mit der genauen
  /// Umgebungskarte; anbieten, was hier fehlt.
  Widget? _exact(MapFinder f, FindResult? r) {
    if (widget.maps?.available != true) return null;
    final town = r?.at;
    final here = exactPack(_packs, f.lat, f.lon);
    final townLacks = town != null && !f.exactAt(town.lat, town.lon);
    // alles da und nichts gesucht: kein Kasten
    if (r == null && here != null) return null;
    final have = [for (final p in _packs) if (p.stage == PackStage.area && !p.old) p.name];
    final (label, go) = townLacks
        ? (tr.findLoadAt(town.label), () => widget.onLoad((lat: town.lat, lon: town.lon)))
        : here == null
            ? (tr.findLoadHere, () => widget.onLoad(s.here == null ? (lat: f.lat, lon: f.lon) : null))
            : (
                tr.findLoadOther,
                () => setState(() {
                      loadNext = true;
                      _text.clear();
                      result = FindResult();
                    })
              );
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
      decoration: BoxDecoration(color: Og.panelActive, border: Border.all(color: Og.frame, width: 1.2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(have.isEmpty ? tr.findExactNone : tr.findExactHave(have.toSet().join(', ')), style: ogStyle(13, Og.text, height: 1.3)),
        const SizedBox(height: 8),
        OgButton(label, upper: false, color: OgScope.of(context).accent, onTap: go),
      ]),
    );
  }
}

/// `[+] engel-apotheke      100 m no`.
class _HitRow extends StatelessWidget {
  const _HitRow(this.h, this.f, {required this.byKind, required this.onTap});
  final Hit h;
  final MapFinder f;

  /// "in der nähe": Art statt Name.
  final bool byKind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = h.spot, sign = signOf(p.kind);
    final far = '${formatDistance(roundM(h.m))} ${compass(bearingDeg(f.lat, f.lon, p.lat, p.lon))}';
    final sub = byKind || sign != null && p.name.isEmpty
        ? null
        : sign != null
            ? (p.kind == PK.peak ? p.kindLabel : null)
            : [if (p.place) p.kindLabel, ?h.town].join(' · ');
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Row(children: [
            if (sign != null) SizedBox(width: 42, child: Align(alignment: Alignment.centerLeft, child: PoiBox(sign))),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(byKind ? p.kindLabel : p.label, style: ogStyle(13, Og.text), maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (sub != null && sub.isNotEmpty) Text(sub, style: ogMeta(Og.mid), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            Text(far, style: ogStyle(13, Og.mid)),
          ]),
        ),
      ),
    );
  }
}

/// Auf 10 m genau: die Karte weiss es nicht besser.
double roundM(double m) => m < 1000 ? (m / 10).round() * 10 : m;
