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
import 'shell.dart';
import 'sos.dart' show safeGreen;

int _mb(int bytes) => (bytes / (1 << 20)).ceil().clamp(1, 1 << 20);

/// Haken-Zeile im Terminal-Stil.
class OgCheck extends StatelessWidget {
  const OgCheck(this.label, this.value, this.onChanged, {super.key, this.sub});
  final String label;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Semantics(
      toggled: value,
      label: label,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 6),
          alignment: Alignment.centerLeft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('[${value ? 'x' : ' '}] $label', style: ogStyle(12, value ? a : Og.text)),
            if (sub != null) Padding(padding: const EdgeInsets.only(left: 36), child: Text(sub!, style: ogStyle(10, Og.dim))),
          ]),
        ),
      ),
    );
  }
}

/// Auswahl der Stufen am eigenen Ort; startet die Downloads.
class MapChooser extends StatefulWidget {
  const MapChooser({super.key, required this.maps, required this.device, this.onStarted});
  final MapsService maps;
  final Device device;
  final VoidCallback? onStarted;

  @override
  State<MapChooser> createState() => _MapChooserState();
}

class _MapChooserState extends State<MapChooser> {
  BaseMap? base;
  Regions? regions;
  Place3? place;
  bool locating = false, noGps = false;
  Continent? cont;
  bool showCountries = false;

  /// Auswahl: 'area', 'state', 'country' oder 'c:N' (grob).
  final picked = <String>{};
  final req = <String, MapRequest>{};
  final est = <String, (int, int)>{};

  @override
  void initState() {
    super.initState();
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
    final b = base ?? await BaseMap.load(), r = regions ?? await Regions.load();
    if (f == null) {
      setState(() {
        locating = false;
        noGps = true;
      });
      return;
    }
    var p = placeAt(f.lat, f.lon, b, r);
    p = await widget.maps.refine(p);
    if (!mounted) return;
    setState(() {
      locating = false;
      place = p;
      cont = p.country?.continent;
      _add('area', areaRequest(p));
      if (p.state != null) _add('state', regionRequest(p.state!, PackStage.state));
      if (p.country != null) _add('country', regionRequest(p.country!, PackStage.country));
      picked.add('area');
    });
  }

  void _add(String id, MapRequest r) {
    req[id] = r;
    est[id] = estimate(r.stage, r.z, tilesFor(r.box, r.z, r.clip).length);
  }

  void _toggle(String id, bool on) => setState(() {
        if (on) {
          if (!req.containsKey(id) && id.startsWith('c:')) {
            final c = regions!.countries[int.parse(id.substring(2))];
            _add(id, regionRequest(c, noGps ? PackStage.country : PackStage.coarse));
          }
          picked.add(id);
        } else {
          picked.remove(id);
        }
      });

  Future<void> _start() async {
    for (final id in picked) {
      final r = req[id];
      if (r != null) await widget.maps.start(r);
    }
    setState(picked.clear);
    widget.onStarted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.maps;
    if (!m.available) return Text(tr.mapsNoWeb, style: ogStyle(11, Og.dim));
    final p = place;
    final total = picked.fold<int>(0, (s, id) => s + (est[id]?.$1 ?? 0));
    String size(String id) {
      final e = est[id];
      return e == null ? '' : tr.mapsSize(_mb(e.$1), _mb(e.$2));
    }

    final countries = cont == null || regions == null ? const <Country>[] : regions!.of(cont!);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (p == null && !noGps) ...[
        OgButton(locating ? tr.searchingGps : tr.mapsWhere, onTap: locating ? null : _locate),
      ],
      if (p != null) ...[
        Text('@ ${[p.town, p.state?.name, p.country?.name].whereType<String>().join(' · ')}', style: ogStyle(11, Og.mid)),
        const SizedBox(height: 4),
        OgCheck(tr.stageArea(p.town), picked.contains('area'), (v) => _toggle('area', v),
            sub: '${tr.stageInfo['area']} · ${size('area')}'),
        if (p.state != null)
          OgCheck(p.state!.name, picked.contains('state'), (v) => _toggle('state', v),
              sub: '${tr.stageInfo['state']} · ${size('state')}'),
        if (p.country != null)
          OgCheck(p.country!.name, picked.contains('country'), (v) => _toggle('country', v),
              sub: '${tr.stageInfo['country']} · ${size('country')}'),
      ],
      if (noGps) ...[
        Text(tr.mapsNoGps, style: ogStyle(11, Og.amber)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final k in Continent.values)
            if (k != Continent.antarctica && k != Continent.seas)
              _Chip(tr.continents[k.name.toLowerCase()] ?? k.name, k == cont, () => setState(() => cont = k)),
        ]),
      ],
      if (cont != null && (p != null || noGps)) ...[
        if (p != null)
          OgCheck(tr.stageCoarse(tr.continents[cont!.name.toLowerCase()] ?? ''), showCountries, (v) => setState(() => showCountries = v),
              sub: tr.stageInfo['coarse']),
        if (showCountries || noGps) ...[
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _Chip(tr.mapsAll, countries.isNotEmpty && countries.every((c) => picked.contains('c:${c.index}')), () {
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
        const SizedBox(height: 10),
        OgButton(tr.mapsLoadBtn(_mb(total)), filled: true, onTap: _start),
        if (m.link != NetLink.wifi && !(m.link == NetLink.mobile && m.mobile))
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(tr.mapsWaitWifi, style: ogStyle(10, Og.amber))),
      ],
      if (p != null || noGps)
        Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr.mapsPrivacy, style: ogStyle(9.5, Og.dim))),
    ]);
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.on, this.onTap);
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          decoration: BoxDecoration(color: on ? a.o(.14) : null, border: Border.all(color: on ? a : a.o(.25))),
          child: Text(on ? '> $label' : label, style: ogStyle(12, on ? Og.bright : Og.mid)),
        ),
      ),
    );
  }
}

String get _unit => normalCase ? 'MB' : 'mb';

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
  const MapsScreen({super.key, required this.maps, required this.device, this.onSend, this.hosts});
  final MapsService maps;
  final Device device;

  /// Adressen von Handys in der Naehe (WLAN-Nachbarn, Hotspot).
  final List<String> Function()? hosts;

  /// Paket an einen Kontakt in der Naehe schicken (null: nicht moeglich).
  final void Function(BuildContext, MapPack)? onSend;

  static Future<void> open(BuildContext context, MapsService maps, Device device,
          {void Function(BuildContext, MapPack)? onSend, List<String> Function()? hosts}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(backgroundColor: Og.bg, body: MapsScreen(maps: maps, device: device, onSend: onSend, hosts: hosts))));

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return ListenableBuilder(
      listenable: maps,
      builder: (context, _) => Column(children: [
        OgHeader(tr.mapsTitle,
            leading: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => Navigator.of(context).maybePop(),
                child: Semantics(button: true, label: tr.back, child: Text('<', style: ogStyle(16, a, bold: true))),
              ),
            )),
        Expanded(
          child: ListView(padding: OgSp.page, children: [
            Text(tr.mapsInfo, style: ogStyle(11, Og.dim)),
            const SizedBox(height: 10),
            if (maps.jobs.isNotEmpty)
              HatchPanel(
                title: tr.mapsLoadingHead,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final j in maps.jobs) _JobRow(j: j, maps: maps),
                ]),
              ),
            HatchPanel(
              title: tr.mapsLoadedHead,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (maps.packs.isEmpty) Text(tr.mapsNone, style: ogStyle(11, Og.dim)),
                for (final p in maps.packs) _PackRow(p: p, maps: maps, onSend: onSend),
              ]),
            ),
            HatchPanel(title: tr.mapsNewHead, child: MapChooser(maps: maps, device: device)),
            if (maps.available && hosts != null) HatchPanel(title: tr.mapsNearbyHead, child: _Nearby(maps: maps, hosts: hosts!)),
            if (maps.available) OgCheck(tr.mapsMobileToggle, maps.mobile, maps.setMobile),
          ]),
        ),
      ]),
    );
  }
}

class _JobRow extends StatelessWidget {
  const _JobRow({required this.j, required this.maps});
  final MapJob j;
  final MapsService maps;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final pct = (j.progress * 100).floor();
    final bar = (j.progress * 24).round();
    final color = switch (j.state) {
      JobState.running => a,
      JobState.failed => Og.red,
      _ => Og.amber,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(jobLabel(j), style: ogStyle(12, Og.text)),
        Row(children: [OgMeter(value: bar / 24, cells: 24, color: color, size: 11), Text(' $pct%', style: ogMeta(color))]),
        Text('${tr.jobStates[j.state.name.toLowerCase()]} · ${j.done.length}/${j.tiles.length} · ${(j.bytes / (1 << 20)).toStringAsFixed(1)} $_unit',
            style: ogStyle(10, Og.dim)),
        const SizedBox(height: 4),
        Row(children: [
          if (j.state == JobState.running)
            OgButton(tr.mapsPause, minHeight: 36, fontSize: 11, onTap: () => maps.pause(j))
          else
            OgButton(tr.mapsResume, minHeight: 36, fontSize: 11, onTap: () => maps.resume(j)),
          const SizedBox(width: 6),
          OgButton(tr.mapsCancel, minHeight: 36, fontSize: 11, color: Og.mid, onTap: () => maps.cancel(j)),
        ]),
      ]),
    );
  }
}

class _PackRow extends StatelessWidget {
  const _PackRow({required this.p, required this.maps, this.onSend});
  final MapPack p;
  final MapsService maps;
  final void Function(BuildContext, MapPack)? onSend;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(packLabel(p), style: ogStyle(12, Og.text)),
          Text('${(p.size / (1 << 20)).toStringAsFixed(1)} $_unit · ${tr.mapsStand(standOf(p))}', style: ogStyle(10, Og.dim)),
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (onSend != null) OgButton(tr.mapsSend, minHeight: 36, fontSize: 11, onTap: () => onSend!(context, p)),
            if (maps.available)
              OgButton(tr.mapsRefresh, minHeight: 36, fontSize: 11, onTap: () async => maps.refresh(p, regions: await Regions.load())),
            OgButton(tr.mapsDelete, minHeight: 36, fontSize: 11, color: Og.red, onTap: () => maps.remove(p)),
          ]),
        ]),
      );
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
      Text(tr.mapsNearbyInfo, style: ogStyle(10.5, Og.dim)),
      const SizedBox(height: 6),
      OgButton(searching ? tr.mapsSearching : tr.mapsSearch, onTap: searching ? null : _search),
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
                OgButton(loading.contains(x.url) ? '...' : tr.mapsGet, minHeight: 36, fontSize: 11, onTap: loading.contains(x.url) ? null : () => _load(x)),
            ]),
          ),
    ]);
  }
}

