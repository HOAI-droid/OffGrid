// Offline-Karten laden, umwandeln, speichern und verwalten.
// Quelle: OpenFreeMap (Vektorkacheln, Daten (c) OpenStreetMap-Mitwirkende).
// Laden standardmaessig nur im WLAN; Abbrueche werden spaeter fortgesetzt.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../backend/storage.dart';
import '../l10n/strings.dart';
import '../net/relays.dart' show NetLink;
import 'basemap.dart';
import 'maps_stub.dart' if (dart.library.io) 'maps_io.dart' as platform;
import 'pack.dart';
import 'regions.dart';

/// Woher die Kacheln kommen.
abstract class TileSource {
  /// Aktueller Kartenstand, z. B. "20261122" (bestimmt die Adressen).
  Future<String> version();

  /// Rohe Vektorkachel; leere Liste: Kachel ohne Inhalt (Meer).
  Future<Uint8List> fetch(String version, int z, int x, int y);
}

/// Wo Pakete und angefangene Downloads liegen.
abstract class PackStore {
  Future<List<String>> list();
  Future<Uint8List?> read(String id);
  Future<void> write(String id, Uint8List bytes);
  Future<void> delete(String id);

  /// Angefangene Downloads: umgewandelte Kacheln anhaengen und lesen.
  Future<void> appendPart(String id, Uint8List record);
  Future<Uint8List?> readPart(String id);
  Future<void> deletePart(String id);
}

class MemPackStore implements PackStore {
  final packs = <String, Uint8List>{};
  final parts = <String, BytesBuilder>{};

  @override
  Future<List<String>> list() async => packs.keys.toList();
  @override
  Future<Uint8List?> read(String id) async => packs[id];
  @override
  Future<void> write(String id, Uint8List bytes) async => packs[id] = bytes;
  @override
  Future<void> delete(String id) async => packs.remove(id);
  @override
  Future<void> appendPart(String id, Uint8List record) async => (parts[id] ??= BytesBuilder()).add(record);
  @override
  Future<Uint8List?> readPart(String id) async => parts[id]?.toBytes();
  @override
  Future<void> deletePart(String id) async => parts.remove(id);
}

/// Dateien im App-Verzeichnis und OpenFreeMap; im Browser beides null.
PackStore? defaultPackStore() => platform.packStore();
TileSource? defaultTileSource() => platform.tileSource();

/// Was geladen werden soll.
class MapRequest {
  MapRequest({required this.stage, required this.key, required this.names, required this.box, this.zoom, this.clip});

  final PackStage stage;

  /// "a:lat,lon" (Umgebung), "s:N" (Bundesland N), "c:N" (Land N).
  final String key;
  final List<String> names;

  /// Grad: sued, west, nord, ost.
  final (double, double, double, double) box;

  /// Kachel-Zoom (Standard: der Stufe; bei sehr grossen Gebieten kleiner).
  final int? zoom;

  /// Nur Kacheln, die diesen Umriss beruehren.
  final Region? clip;

  int get z => zoom ?? stage.zoom;
  String get id => '${stage.name}-${key.replaceAll(RegExp(r'[^a-zA-Z0-9.,-]'), '_')}';

  Map<String, Object> toJson() => {
        'stage': stage.index,
        'key': key,
        'names': names,
        'box': [box.$1, box.$2, box.$3, box.$4],
        'zoom': z,
      };
}

/// Hoechstens so viele Kacheln je Paket; groessere Gebiete werden groeber.
const maxTiles = 3000;

/// Mittlere Groesse einer Kachel (komprimiert uebertragen), gemessen bei
/// OpenFreeMap im Dezember 2026 (Mitteleuropa), je Zoom in kB.
const _kbPerTile = {5: 200, 6: 120, 7: 100, 8: 80, 9: 150, 10: 75, 11: 40, 12: 24, 13: 20, 14: 22};

/// Umgewandelt bleibt etwa so viel (Anteil).
const _kept = {PackStage.area: .1, PackStage.state: .13, PackStage.country: .14, PackStage.coarse: .14};

/// Kacheln eines Gebiets beim Zoom z (nur die, die den Umriss beruehren).
List<(int, int)> tilesFor((double, double, double, double) box, int z, [Region? clip]) {
  final n = 1 << z;
  int tx(double lon) => ((lon + 180) / 360 * n).floor().clamp(0, n - 1);
  int ty(double lat) => (mercY(lat) * n).floor().clamp(0, n - 1);
  final (s, w, nn, e) = box;
  final out = <(int, int)>[];
  for (var x = tx(w); x <= tx(e); x++) {
    for (var y = ty(nn); y <= ty(s); y++) {
      if (clip != null) {
        final lw = lonOf(x / n), le = lonOf((x + 1) / n), ln = latOf(y / n), ls = latOf((y + 1) / n);
        if (!clip.touches(ls, lw, ln, le)) continue;
      }
      out.add((x, y));
    }
  }
  return out;
}

/// Zoom fuer ein Gebiet: der Stufe, aber hoechstens [maxTiles] Kacheln.
int zoomFor((double, double, double, double) box, PackStage stage, [Region? clip]) {
  var z = stage.zoom;
  while (z > 5 && _roughCount(box, z) > maxTiles * 3) {
    z--;
  }
  while (z > 5 && tilesFor(box, z, clip).length > maxTiles) {
    z--;
  }
  return z;
}

int _roughCount((double, double, double, double) box, int z) {
  final n = 1 << z;
  final w = ((box.$4 - box.$2) / 360 * n).ceil() + 1;
  final h = ((mercY(box.$1) - mercY(box.$3)) * n).ceil() + 1;
  return w * h;
}

/// Geschaetzte Groessen in Byte: (Download, auf dem Handy).
(int, int) estimate(PackStage stage, int z, int tiles) {
  final dl = tiles * (_kbPerTile[z] ?? 60) * 1024;
  return (dl, (dl * _kept[stage]!).round());
}

/// Gegend um einen Ort: Name des naechsten Orts, Bundesland, Land.
class Place3 {
  Place3(this.lat, this.lon, this.town, this.state, this.country);
  final double lat, lon;
  final String town;
  final Region? state;
  final Country? country;
}

Place3 placeAt(double lat, double lon, BaseMap base, Regions regions) {
  final c = regions.countryAt(lat, lon);
  final s = regions.stateAt(lat, lon, c);
  final x = mercX(lon), y = mercY(lat);
  var best = '', bd = double.infinity;
  for (final p in base.places) {
    final d = (p.x - x) * (p.x - x) + (p.y - y) * (p.y - y);
    if (d < bd) {
      bd = d;
      best = p.name;
    }
  }
  // weiter als ~30 km: kein Ortsname, nur Koordinaten
  if (math.sqrt(bd) * 40075 * math.cos(lat * math.pi / 180) > 30) best = '${lat.toStringAsFixed(2)}, ${lon.toStringAsFixed(2)}';
  return Place3(lat, lon, best, s, c);
}

/// Anfragen fuer die Stufen am Ort.
MapRequest areaRequest(Place3 p, {double km = 20}) {
  final dlat = km / 111.0, dlon = km / (111.0 * math.cos(p.lat * math.pi / 180));
  return MapRequest(
    stage: PackStage.area,
    key: 'a:${p.lat.toStringAsFixed(3)},${p.lon.toStringAsFixed(3)}',
    names: List.filled(6, p.town),
    box: (p.lat - dlat, p.lon - dlon, p.lat + dlat, p.lon + dlon),
  );
}

MapRequest regionRequest(Region r, PackStage stage) {
  final key = r is Country ? 'c:${r.index}' : 's:${r.index}';
  final z = zoomFor(r.box, stage, r);
  return MapRequest(stage: stage, key: key, names: r.names, box: r.box, zoom: z, clip: r);
}

enum JobState { running, waitWifi, waitNet, paused, failed }

/// Karte, die ein Handy in der Naehe anbietet.
class MapOffer {
  MapOffer({required this.url, required this.names, required this.stage, required this.size, required this.stand});
  final String url;
  final List<String> names;
  final PackStage stage;
  final int size;
  final String stand;

  String get name {
    final n = names[tr.lang.index];
    return normalCase ? n : n.toLowerCase();
  }
}

/// Ein laufender oder angehaltener Download.
class MapJob {
  MapJob(this.req, this.tiles);
  final MapRequest req;
  final List<(int, int)> tiles;
  final done = <int>{};
  JobState state = JobState.running;
  String version = '';
  int bytes = 0;

  double get progress => tiles.isEmpty ? 1 : done.length / tiles.length;
}

/// Verwaltet Pakete und Downloads.
class MapsService extends ChangeNotifier {
  MapsService({required this.store, required this.source, required this.kv, this.clock = DateTime.now, this.parallel = 4});

  final PackStore? store;
  final TileSource? source;
  final KeyValueStore kv;
  final DateTime Function() clock;
  final int parallel;

  final packs = <MapPack>[];
  final jobs = <MapJob>[];

  /// Auch ueber Mobilfunk laden (Standard: nur WLAN).
  bool mobile = false;
  NetLink link = NetLink.wifi;
  StreamSubscription<NetLink>? _linkSub;

  bool get available => store != null && source != null && !_noStore;

  /// Speicher nicht erreichbar (z. B. kein Dateisystem): Karten aus.
  bool _noStore = false;

  Future<void> init({Stream<NetLink>? links}) async {
    mobile = await kv.read('mapMobile') == '1';
    _linkSub = links?.listen((l) {
      final was = link;
      link = l;
      if (was != l) _kickAll();
    });
    final st = store;
    if (st == null) return;
    final List<String> ids;
    try {
      ids = await st.list();
    } catch (_) {
      _noStore = true;
      return;
    }
    for (final id in ids) {
      final b = await st.read(id);
      if (b == null) continue;
      try {
        packs.add(MapPack.parse(b));
      } catch (_) {
        // kaputtes Paket: liegen lassen, nicht abstuerzen
      }
    }
    _sortPacks();
    final saved = await kv.read('mapJobs');
    if (saved != null) {
      for (final j in (jsonDecode(saved) as List).cast<Map<String, dynamic>>()) {
        final req = MapRequest(
          stage: PackStage.values[j['stage'] as int],
          key: j['key'] as String,
          names: (j['names'] as List).cast<String>(),
          box: () {
            final b = (j['box'] as List).cast<num>();
            return (b[0].toDouble(), b[1].toDouble(), b[2].toDouble(), b[3].toDouble());
          }(),
          zoom: j['zoom'] as int?,
        );
        final tiles = [for (final t in (j['tiles'] as List).cast<List>()) (t[0] as int, t[1] as int)];
        final job = MapJob(req, tiles)
          ..version = j['version'] as String? ?? ''
          ..state = JobState.paused;
        await _readDone(job);
        jobs.add(job);
      }
    }
    notifyListeners();
    _kickAll();
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    _disposed = true;
    super.dispose();
  }

  bool _disposed = false;

  void _sortPacks() => packs.sort((a, b) => a.stage.index != b.stage.index ? a.stage.index.compareTo(b.stage.index) : a.name.compareTo(b.name));

  Future<void> setMobile(bool on) async {
    mobile = on;
    await kv.write('mapMobile', on ? '1' : '0');
    notifyListeners();
    _kickAll();
  }

  /// Darf jetzt geladen werden?
  bool get _netOk => link == NetLink.wifi || (link == NetLink.mobile && mobile);

  MapJob? jobFor(String id) => jobs.where((j) => j.req.id == id).firstOrNull;

  /// Download beginnen (oder ein angehaltenes fortsetzen).
  Future<void> start(MapRequest req) async {
    if (!available) return;
    final had = jobFor(req.id);
    if (had != null) return resume(had);
    final job = MapJob(req, tilesFor(req.box, req.z, req.clip));
    jobs.add(job);
    await _saveJobs();
    notifyListeners();
    unawaited(_run(job));
  }

  Future<void> resume(MapJob j) async {
    if (j.state == JobState.running) return;
    j.state = JobState.running;
    notifyListeners();
    unawaited(_run(j));
  }

  void pause(MapJob j) {
    j.state = JobState.paused;
    _autoResume.remove(j);
    notifyListeners();
  }

  Future<void> cancel(MapJob j) async {
    j.state = JobState.paused;
    jobs.remove(j);
    await store?.deletePart(j.req.id);
    await _saveJobs();
    notifyListeners();
  }

  Future<void> remove(MapPack p) async {
    packs.remove(p);
    await store?.delete(packId(p));
    notifyListeners();
  }

  /// Neu laden (neuerer Kartenstand).
  Future<void> refresh(MapPack p, {Regions? regions}) async {
    Region? clip;
    final k = p.key;
    if (regions != null && k.length > 2) {
      final i = int.tryParse(k.substring(2));
      if (i != null && k.startsWith('c:') && i < regions.countries.length) clip = regions.countries[i];
      if (i != null && k.startsWith('s:') && i < regions.states.length) clip = regions.states[i];
    }
    await start(MapRequest(stage: p.stage, key: k, names: p.names, box: p.box, zoom: p.zoom, clip: clip));
  }

  /// Genauerer Ortsname aus der Kachel am Ort (Natural Earth kennt nur
  /// groessere Orte). Ohne Netz bleibt es beim Namen aus der Grundkarte.
  Future<Place3> refine(Place3 p) async {
    final src = source;
    if (src == null || link == NetLink.none) return p;
    try {
      const z = 11;
      final n = 1 << z;
      final tx = ((p.lon + 180) / 360 * n).floor(), ty = (mercY(p.lat) * n).floor();
      final raw = await src.fetch(await src.version(), z, tx, ty).timeout(const Duration(seconds: 20));
      final x = mercX(p.lon), y = mercY(p.lat);
      String? best;
      var bd = double.infinity;
      for (final t in [decodeChunk(convertTile(raw, PackStage.state), z, tx, ty)]) {
        for (final q in t.points) {
          if (q.kind > PK.village) continue;
          final d = (q.x - x) * (q.x - x) + (q.y - y) * (q.y - y);
          if (d < bd) {
            bd = d;
            best = q.name;
          }
        }
      }
      if (best == null) return p;
      return Place3(p.lat, p.lon, best.toLowerCase(), p.state, p.country);
    } catch (_) {
      return p;
    }
  }

  /// Angebotene Karten bei Handys in der Naehe (deren Webserver, Port 8080).
  Future<List<MapOffer>> nearbyOffers(List<String> hosts, {int port = 8080}) async {
    final out = <MapOffer>[];
    await Future.wait([
      for (final h in {...hosts})
        () async {
          try {
            final base = 'http://${h.contains(':') ? '[$h]' : h}:$port';
            final j = jsonDecode(utf8.decode(await _get('$base/maps.json'))) as List;
            for (final m in j.cast<Map<String, dynamic>>()) {
              out.add(MapOffer(
                url: '$base/maps/${m['id']}.ogk',
                names: (m['names'] as List).cast<String>(),
                stage: PackStage.values[(m['stage'] as int).clamp(0, PackStage.values.length - 1)],
                size: m['size'] as int,
                stand: m['stand'] as String? ?? '',
              ));
            }
          } catch (_) {
            // kein OffGrid-Handy mit Karten unter dieser Adresse
          }
        }()
    ]);
    return out;
  }

  /// Ein angebotenes Paket laden und uebernehmen.
  Future<MapPack?> fetchOffer(MapOffer o) async {
    try {
      return await import(await _get(o.url));
    } catch (_) {
      return null;
    }
  }

  /// Fuer Tests austauschbar.
  Future<Uint8List> Function(String url) get _get => httpGetOverride ?? platform.httpGet;
  Future<Uint8List> Function(String url)? httpGetOverride;

  /// Beschreibung zum Anbieten (siehe ShareServer).
  static Map<String, Object> describe(MapPack p, String stand) =>
      {'names': p.names, 'stage': p.stage.index, 'size': p.size, 'stand': stand};

  /// Fertiges Paket von einem anderen Handy uebernehmen.
  Future<MapPack?> import(Uint8List bytes) async {
    final MapPack p;
    try {
      p = MapPack.parse(bytes);
    } catch (_) {
      return null;
    }
    final id = packId(p);
    packs.removeWhere((o) => packId(o) == id);
    packs.add(p);
    _sortPacks();
    await store?.write(id, bytes);
    notifyListeners();
    return p;
  }

  static String packId(MapPack p) => '${p.stage.name}-${p.key.replaceAll(RegExp(r'[^a-zA-Z0-9.,-]'), '_')}';

  void _kickAll() {
    for (final j in jobs) {
      if (j.state == JobState.waitWifi || j.state == JobState.waitNet || j.state == JobState.paused && _autoResume.contains(j)) {
        j.state = JobState.running;
        unawaited(_run(j));
      }
    }
  }

  /// Nach dem Neustart: angefangene Downloads laufen von selbst weiter.
  final _autoResume = <MapJob>{};

  Future<void> _saveJobs() => kv.write(
      'mapJobs',
      jsonEncode([
        for (final j in jobs)
          {
            ...j.req.toJson(),
            'version': j.version,
            'tiles': [for (final (x, y) in j.tiles) [x, y]],
          }
      ]));

  Future<void> _readDone(MapJob j) async {
    final part = await store?.readPart(j.req.id);
    if (part == null) return;
    final bd = ByteData.sublistView(part);
    final idx = {for (var i = 0; i < j.tiles.length; i++) j.tiles[i]: i};
    var p = 0;
    while (p + 12 <= part.length) {
      final x = bd.getUint32(p), y = bd.getUint32(p + 4), n = bd.getUint32(p + 8);
      if (p + 12 + n > part.length) break;
      final i = idx[(x, y)];
      if (i != null) j.done.add(i);
      j.bytes += n;
      p += 12 + n;
    }
    _autoResume.add(j);
  }

  final _running = <MapJob>{};

  Future<void> _run(MapJob j) async {
    if (_running.contains(j)) return;
    _running.add(j);
    try {
      await _work(j);
    } finally {
      _running.remove(j);
    }
  }

  Future<void> _work(MapJob j) async {
    final src = source, st = store;
    if (src == null || st == null) return;
    if (!_netOk) {
      j.state = link == NetLink.none ? JobState.waitNet : JobState.waitWifi;
      notifyListeners();
      return;
    }
    try {
      if (j.version.isEmpty) {
        j.version = await src.version();
        await _saveJobs();
      }
    } catch (_) {
      j.state = JobState.waitNet;
      notifyListeners();
      return;
    }
    final todo = [for (var i = 0; i < j.tiles.length; i++) if (!j.done.contains(i)) i];
    var next = 0, fails = 0;
    var lastNote = clock();
    Future<void> worker() async {
      while (next < todo.length && j.state == JobState.running && !_disposed && fails < 8) {
        if (!_netOk) {
          j.state = link == NetLink.none ? JobState.waitNet : JobState.waitWifi;
          return;
        }
        final i = todo[next++];
        final (x, y) = j.tiles[i];
        Uint8List? raw;
        for (var a = 0; a < 3 && raw == null; a++) {
          try {
            raw = await src.fetch(j.version, j.req.z, x, y);
          } catch (_) {
            if (a < 2) await Future<void>.delayed(Duration(milliseconds: 500 << (a * 2)));
          }
        }
        if (raw == null) {
          fails++;
          continue;
        }
        final chunk = raw.isEmpty ? Uint8List(0) : convertTile(raw, j.req.stage);
        final rec = ByteData(12)
          ..setUint32(0, x)
          ..setUint32(4, y)
          ..setUint32(8, chunk.length);
        await st.appendPart(j.req.id, Uint8List.fromList([...rec.buffer.asUint8List(), ...chunk]));
        j.done.add(i);
        j.bytes += chunk.length;
        if (clock().difference(lastNote).inMilliseconds > 300) {
          lastNote = clock();
          notifyListeners();
        }
      }
    }

    await Future.wait([for (var w = 0; w < parallel; w++) worker()]);
    if (_disposed) return;
    if (j.done.length < j.tiles.length) {
      if (j.state == JobState.running) {
        // zu viele Fehler: spaeter nochmal (Netz weg oder Dienst gestoert)
        j.state = fails >= 8 ? JobState.failed : JobState.waitNet;
      }
      notifyListeners();
      return;
    }
    await _finish(j);
  }

  Future<void> _finish(MapJob j) async {
    final st = store!;
    final part = await st.readPart(j.req.id) ?? Uint8List(0);
    final bd = ByteData.sublistView(part);
    final chunks = <(int, int), Uint8List>{};
    var p = 0;
    while (p + 12 <= part.length) {
      final x = bd.getUint32(p), y = bd.getUint32(p + 4), n = bd.getUint32(p + 8);
      if (p + 12 + n > part.length) break;
      chunks[(x, y)] = Uint8List.sublistView(part, p + 12, p + 12 + n);
      p += 12 + n;
    }
    final bytes = writePack(
      stage: j.req.stage,
      zoom: j.req.z,
      key: j.req.key,
      created: clock(),
      source: 'openfreemap ${j.version}',
      names: j.req.names,
      box: j.req.box,
      chunks: [
        for (final e in chunks.entries)
          if (e.value.isNotEmpty) (e.key.$1, e.key.$2, e.value)
      ],
    );
    final pack = MapPack.parse(bytes);
    final id = packId(pack);
    await st.write(id, bytes);
    await st.deletePart(j.req.id);
    packs.removeWhere((o) => packId(o) == id);
    packs.add(pack);
    _sortPacks();
    jobs.remove(j);
    _autoResume.remove(j);
    await _saveJobs();
    notifyListeners();
  }

  /// Alles loeschen (Schnell-Loeschen).
  Future<void> wipe() async {
    if (_noStore) return;
    for (final j in [...jobs]) {
      j.state = JobState.paused;
      await store?.deletePart(j.req.id);
    }
    jobs.clear();
    for (final p in [...packs]) {
      await store?.delete(packId(p));
    }
    packs.clear();
    notifyListeners();
  }
}
