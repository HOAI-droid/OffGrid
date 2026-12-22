// Offline-Karten: auswaehlen (Umgebung, Bundesland, Land, Laender eines
// Kontinents), laden und verwalten. Auch bei der Einrichtung.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/device.dart';
import '../l10n/strings.dart';
import '../map/basemap.dart';
import '../map/maps.dart';
import '../map/pack.dart';
import '../map/regions.dart';
import '../net/relays.dart' show NetLink;
import 'pages.dart' show SubScreen;
import 'sos.dart' show safeGreen;

int _mb(int bytes) => (bytes / (1 << 20)).ceil().clamp(1, 1 << 20);

/// Auswahl der Stufen am eigenen Ort; startet die Downloads.
class MapChooser extends StatefulWidget {
  const MapChooser({super.key, required this.maps, required this.device, this.embedded = false, this.at, this.areaOnly = false});

  /// Nur die Umgebung vorschlagen, nicht gleich das ganze Land (aus der Suche).
  final bool areaOnly;
  final MapsService maps;
  final Device device;

  /// Schon bekannter Ort (vom Hinweis auf der Karte): gleich Vorschlaege zeigen.
  final ({double lat, double lon})? at;

  /// In der Einrichtung: ohne eigenen Lade-Knopf, [MapChooserState.start] ruft
  /// die Seite selbst auf.
  final bool embedded;

  @override
  State<MapChooser> createState() => MapChooserState();
}

class MapChooserState extends State<MapChooser> {
  BaseMap? base;
  Regions? regions;
  Place3? place;
  bool locating = false, noGps = false;
  Continent? cont;
  bool showCountries = false;

  /// Andere Laender mit allen Strassen statt grob.
  bool exact = false;

  /// Auswahl: 'area', 'state', 'country' oder 'c:N' (grob).
  final picked = <String>{};
  final req = <String, MapRequest>{};
  final est = <String, (int, int)>{};

  @override
  void initState() {
    super.initState();
    if (widget.at case final at?) {
      locating = true;
      unawaited(_suggest(at.lat, at.lon));
    }
    unawaited(() async {
      final b = await BaseMap.load(), r = await Regions.load();
      if (mounted) {
        setState(() {
          base = b;
          regions = r;
        });
      }
    }());
  }

  Future<void> _locate() async {
    setState(() => locating = true);
    final f = await widget.device.locate();
    if (!mounted) return;
    if (f != null) return _suggest(f.lat, f.lon);
    setState(() {
      locating = false;
      noGps = true;
    });
  }

  Future<void> _suggest(double lat, double lon) async {
    final b = base ?? await BaseMap.load(), r = regions ?? await Regions.load();
    if (!mounted) return;
    var p = placeAt(lat, lon, b, r);
    p = await widget.maps.refine(p);
    if (!mounted) return;
    setState(() {
      locating = false;
      place = p;
      cont = p.country?.continent;
      _add('area', areaRequest(p));
      if (p.state != null) _add('state', regionRequest(p.state!, PackStage.state));
      if (p.country != null) _add('country', regionRequest(p.country!, PackStage.country));
      // Umgebung und das eigene Land genau, soweit sie noch fehlen
      final near = widget.maps.packs.any((m) =>
          m.stage == PackStage.area && !m.old && lat > m.box.$1 && lat < m.box.$3 && lon > m.box.$2 && lon < m.box.$4);
      if (!near) picked.add('area');
      if (p.country case final c? when !widget.areaOnly && widget.maps.countryState(c) != CountryMap.ok) picked.add('country');
    });
  }

  void _setExact(bool on) => setState(() {
        exact = on;
        // Groessen gelten nicht mehr
        picked.removeWhere((id) => id.startsWith('c:'));
        req.removeWhere((id, _) => id.startsWith('c:'));
        est.removeWhere((id, _) => id.startsWith('c:'));
      });

  void _add(String id, MapRequest r) {
    req[id] = r;
    est[id] = estimate(r.tiles());
  }

  void _toggle(String id, bool on) => setState(() {
        if (on) {
          if (!req.containsKey(id) && id.startsWith('c:')) {
            final c = regions!.countries[int.parse(id.substring(2))];
            _add(id, regionRequest(c, exact ? PackStage.country : PackStage.coarse));
          }
          picked.add(id);
        } else {
          picked.remove(id);
        }
      });

  /// Laedt, was angehakt ist.
  Future<void> start() async {
    for (final id in picked.toList()) {
      final r = req[id];
      if (r != null) await widget.maps.start(r);
    }
    if (mounted) setState(picked.clear);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.maps;
    if (!m.available) return Text(tr.mapsNoWeb, style: ogMeta(Og.mid));
    final p = place;
    final total = picked.fold<int>(0, (s, id) => s + (est[id]?.$1 ?? 0));
    String size(String id) {
      final e = est[id];
      return e == null ? '' : tr.mapsSize(_mb(e.$1), _mb(e.$2));
    }

    final countries = cont == null || regions == null ? const <Country>[] : regions!.of(cont!);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (p == null && !noGps) ...[
        OgLeft([OgButton(locating ? tr.searchingGps : tr.mapsWhere, upper: false, onTap: locating ? null : _locate)]),
      ],
      if (p != null) ...[
        Text('@ ${[p.town, p.state?.name, p.country?.name].whereType<String>().join(' · ')}', style: ogStyle(11, Og.mid)),
        const SizedBox(height: 4),
        OgTick(tr.stageArea(p.town), picked.contains('area'), mark: widget.embedded ? 'X' : 'x', onTap: () => _toggle('area', !picked.contains('area')),
            sub: '${tr.stageInfo['area']} · ${size('area')}'),
        if (p.state != null)
          OgTick(p.state!.name, picked.contains('state'), onTap: () => _toggle('state', !picked.contains('state')),
              sub: '${tr.stageInfo['state']} · ${size('state')}'),
        if (p.country != null)
          OgTick(p.country!.name, picked.contains('country'), onTap: () => _toggle('country', !picked.contains('country')),
              sub: '${tr.stageInfo['country']} · ${size('country')}'),
      ],
      if (noGps) ...[
        Text(tr.mapsNoGps, style: ogStyle(11, Og.amber)),
        const SizedBox(height: 6),
        Wrap(spacing: 14, children: [
          for (final k in Continent.values)
            if (k != Continent.antarctica && k != Continent.seas)
              _Chip(tr.continents[k.name.toLowerCase()] ?? k.name, k == cont, () => setState(() => cont = k)),
        ]),
      ],
      if (cont != null && (p != null || noGps)) ...[
        if (p != null)
          OgTick(tr.stageCoarse(tr.continents[cont!.name.toLowerCase()] ?? ''), showCountries, onTap: () => setState(() => showCountries = !showCountries),
              sub: tr.stageInfo['coarse']),
        if (showCountries || noGps) ...[
          OgTick(tr.mapsExact, exact, onTap: () => _setExact(!exact)),
          Wrap(spacing: 14, children: [
            // alle Laender eines Kontinents genau: waeren viele Gigabyte
            if (!exact) _Chip(tr.mapsAll, countries.isNotEmpty && countries.every((c) => picked.contains('c:${c.index}')), () {
              final all = countries.every((c) => picked.contains('c:${c.index}'));
              for (final c in countries) {
                _toggle('c:${c.index}', !all);
              }
            }),
            for (final c in countries) _Chip(c.name, picked.contains('c:${c.index}'), () => _toggle('c:${c.index}', !picked.contains('c:${c.index}'))),
          ]),
        ],
      ],
      if (picked.isNotEmpty) ...[
        if (!widget.embedded) OgLeft([OgButton(tr.mapsLoadBtn(_mb(total)), color: Og.amber, upper: false, onTap: start)]),
        if (m.link != NetLink.wifi && !(m.link == NetLink.mobile && m.mobile))
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(tr.mapsWaitWifi, style: ogStyle(10, Og.amber))),
      ],
      if (p != null || noGps)
        Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr.mapsPrivacy, style: ogMeta(Og.mid))),
    ]);
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.on, this.onTap);
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: on,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: Text('[${on ? 'x' : ' '}] $label', style: ogStyle(13, on ? OgScope.of(context).accent : Og.text)),
            ),
          ),
        ),
      );
}

String get _unit => 'MB';

String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

/// Kartenstand aus der Quelle ("openfreemap 20261122_..."), sonst Ladedatum.
String standOf(MapPack p) {
  final m = RegExp(r'(\d{4})(\d{2})(\d{2})').firstMatch(p.source);
  return m == null ? _date(p.created) : '${m.group(3)}.${m.group(2)}.${m.group(1)}';
}

String packLabel(MapPack p) => p.stage == PackStage.area ? tr.stageArea(p.name) : '${p.name} · ${tr.stageNames[p.stage.name]}';

String jobLabel(MapJob j) {
  final n = j.req.names[tr.lang.index];
  final name = normalCase ? n : n.toLowerCase();
  return j.req.stage == PackStage.area ? tr.stageArea(name) : '$name · ${tr.stageNames[j.req.stage.name]}';
}

/// Seite "Karten": laufende Downloads, geladene Pakete, neue laden.
class MapsScreen extends StatelessWidget {
  const MapsScreen({super.key, required this.maps, required this.device, this.onSend, this.hosts, this.at, this.areaOnly = false});
  final bool areaOnly;
  final MapsService maps;
  final Device device;
  final ({double lat, double lon})? at;

  /// Adressen von Handys in der Naehe (WLAN-Nachbarn, Hotspot).
  final List<String> Function()? hosts;

  /// Paket an einen Kontakt in der Naehe schicken (null: nicht moeglich).
  final void Function(BuildContext, MapPack)? onSend;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: maps,
      builder: (context, _) => SubScreen(title: tr.pageMaps, children: [
            Text(tr.mapsSource, style: ogStyle(13, Og.text)),
            for (final j in maps.jobs) _JobRow(j: j, maps: maps),
            for (final p in maps.packs) _PackRow(p: p, maps: maps, onSend: onSend),
            if (maps.packs.isEmpty && maps.jobs.isEmpty) ...[
              const SizedBox(height: 8),
              Text(tr.mapsNone, style: ogStyle(13, Og.mid)),
            ],
            HatchPanel(
              title: tr.mapsNewHead,
              upper: false,
              padding: const EdgeInsets.fromLTRB(14, 5, 14, 9),
              child: MapChooser(maps: maps, device: device, at: at, areaOnly: areaOnly),
            ),
            if (maps.available)
              HatchPanel(
                title: tr.mapTransfer,
                upper: false,
                padding: const EdgeInsets.fromLTRB(14, 5, 14, 9),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  OgTick(tr.wifiOnly, !maps.mobile, onTap: () => maps.setMobile(!maps.mobile)),
                  if (hosts != null) _Nearby(maps: maps, hosts: hosts!),
                ]),
              ),
            const SizedBox(height: 8),
            Text(tr.mapsInfo, style: ogMeta(Og.mid)),
          ]));
}

/// Kasten einer Karte: `groesse: 2.1 MB · status: installiert [ok]`.
class _MapBox extends StatelessWidget {
  const _MapBox({required this.title, required this.size, required this.state, required this.color, required this.children});
  final String title, size, state;
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => HatchPanel(
        title: title,
        upper: false,
        padding: const EdgeInsets.fromLTRB(14, 6, 12, 7),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(text: '${tr.sizeLabel} $size · ${tr.statusLabel} '),
              TextSpan(text: state, style: TextStyle(color: color)),
            ]),
            style: ogStyle(13, Og.text),
          ),
          ...children,
        ]),
      );
}

class _JobRow extends StatelessWidget {
  const _JobRow({required this.j, required this.maps});
  final MapJob j;
  final MapsService maps;

  @override
  Widget build(BuildContext context) {
    final color = j.state == JobState.failed ? Og.red : Og.amber;
    return _MapBox(
      title: jobLabel(j),
      size: '${(j.bytes / (1 << 20)).toStringAsFixed(1)} $_unit',
      state: tr.jobStates[j.state.name.toLowerCase()] ?? '',
      color: color,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            OgMeter(value: j.progress, cells: 21, color: color, dither: true),
            Text(' ${(j.progress * 100).floor()}% · ${j.done.length}/${j.tiles.length}', style: ogStyle(13, color)),
          ]),
        ),
        OgLeft([
          if (j.state == JobState.running)
            OgButton(tr.mapsPause, upper: false, onTap: () => maps.pause(j))
          else
            OgButton(tr.mapsResume, upper: false, color: Og.amber, onTap: () => maps.resume(j)),
          OgButton(tr.mapsCancel, upper: false, onTap: () => maps.cancel(j)),
        ]),
      ],
    );
  }
}

class _PackRow extends StatelessWidget {
  const _PackRow({required this.p, required this.maps, this.onSend});
  final MapPack p;
  final MapsService maps;
  final void Function(BuildContext, MapPack)? onSend;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return _MapBox(
      title: packLabel(p),
      size: '${(p.size / (1 << 20)).toStringAsFixed(1)} $_unit',
      state: tr.installed,
      color: a,
      children: [
        Text(tr.mapsStand(standOf(p)), style: ogMeta(Og.mid)),
        if (p.old) Text(tr.mapsOldHint, style: ogMeta(Og.amber)),
        OgLeft([
          if (maps.available)
            OgButton(tr.mapsRefresh, upper: false, color: a, onTap: () async => maps.refresh(p, regions: await Regions.load())),
          if (onSend != null) OgButton(tr.mapsSend, upper: false, onTap: () => onSend!(context, p)),
          OgButton(tr.mapsDelete, upper: false, color: Og.red, onTap: () => maps.remove(p)),
        ]),
      ],
    );
  }
}

/// Karten von Handys in der Naehe (selbes WLAN oder deren Hotspot).
class _Nearby extends StatefulWidget {
  const _Nearby({required this.maps, required this.hosts});
  final MapsService maps;
  final List<String> Function() hosts;

  @override
  State<_Nearby> createState() => _NearbyState();
}

class _NearbyState extends State<_Nearby> {
  List<MapOffer>? offers;
  bool searching = false;
  final loading = <String>{};
  final got = <String>{};

  Future<void> _search() async {
    setState(() => searching = true);
    final o = await widget.maps.nearbyOffers(widget.hosts());
    if (mounted) {
      setState(() {
        offers = o;
        searching = false;
      });
    }
  }

  Future<void> _load(MapOffer o) async {
    setState(() => loading.add(o.url));
    final p = await widget.maps.fetchOffer(o);
    if (mounted) {
      setState(() {
        loading.remove(o.url);
        if (p != null) got.add(o.url);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = offers;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr.mapsNearbyInfo, style: ogMeta(Og.mid)),
      const SizedBox(height: 6),
      OgLeft([OgButton(searching ? tr.mapsSearching : tr.mapsSearch, upper: false, onTap: searching ? null : _search)]),
      if (o != null && o.isEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr.mapsNoneNearby, style: ogStyle(11, Og.amber))),
      if (o != null)
        for (final x in o)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              Expanded(
                child: Text(
                    '${x.stage == PackStage.area ? tr.stageArea(x.name) : '${x.name} · ${tr.stageNames[x.stage.name]}'}\n'
                    '${(x.size / (1 << 20)).toStringAsFixed(1)} $_unit · ${tr.mapsStand(x.stand)}',
                    style: ogStyle(11, Og.text)),
              ),
              if (got.contains(x.url))
                Text(tr.mapsGot, style: ogStyle(11, safeGreen))
              else
                OgButton(loading.contains(x.url) ? '...' : tr.mapsGet, onTap: loading.contains(x.url) ? null : () => _load(x)),
            ]),
          ),
    ]);
  }
}

