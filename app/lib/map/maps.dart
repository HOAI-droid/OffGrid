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

/// Wo Pakete und angefangene Downloads liegen. Grosse Pakete (ein ganzes Land:
/// rund 100 MB) werden nie am Stueck in den Speicher geholt.
abstract class PackStore {
  Future<List<String>> list();
  Future<PackReader?> open(String id);

  /// Paket am Stueck oder stueckweise schreiben (ersetzt ein vorhandenes).
  Future<void> write(String id, Stream<List<int>> bytes);
  Future<void> rename(String from, String to);
  Future<void> delete(String id);

  /// Angefangene Downloads: umgewandelte Kacheln anhaengen und lesen.
  Future<void> appendPart(String id, Uint8List record);
  Future<PackReader?> openPart(String id);

  /// Halb geschriebenes Ende abschneiden (App wurde mitten im Schreiben beendet).
  Future<void> truncatePart(String id, int length);
  Future<void> deletePart(String id);
}

class MemPackStore implements PackStore {
  final packs = <String, Uint8List>{};
  final parts = <String, BytesBuilder>{};

  @override
  Future<List<String>> list() async => packs.keys.toList();
  @override
  Future<PackReader?> open(String id) async => switch (packs[id]) { final b? => BytesReader(b), _ => null };
  @override
  Future<void> write(String id, Stream<List<int>> bytes) async {
    final b = BytesBuilder();
    await for (final c in bytes) {
      b.add(c);
    }
    packs[id] = b.toBytes();
  }

  @override
  Future<void> rename(String from, String to) async => packs[to] = packs.remove(from)!;
  @override
  Future<void> delete(String id) async => packs.remove(id);
  @override
  Future<void> appendPart(String id, Uint8List record) async => (parts[id] ??= BytesBuilder()).add(record);
  @override
  Future<PackReader?> openPart(String id) async => switch (parts[id]) { final b? => BytesReader(b.toBytes()), _ => null };
  @override
  Future<void> truncatePart(String id, int length) async {
    final b = parts[id]!.toBytes();
    parts[id] = BytesBuilder()..add(Uint8List.sublistView(b, 0, length));
  }

  @override
  Future<void> deletePart(String id) async => parts.remove(id);
}

/// Dateien im App-Verzeichnis und OpenFreeMap; im Browser beides null.
PackStore? defaultPackStore() => platform.packStore();
TileSource? defaultTileSource() => platform.tileSource();
Future<Uint8List> convertAside(Uint8List raw, int zoom) => platform.convertAside(raw, zoom);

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

  /// Alle Kacheln: die zum Herauszoomen zuerst, dann die genauen.
  List<(int, int, int)> tiles() => [
        for (final z in stage.levels(z).reversed)
          for (final (x, y) in tilesFor(box, z, clip)) (z, x, y)
      ];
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
/// Deutschland mit allen Strassen hat rund 10 000.
int maxTiles(PackStage s) => switch (s) { PackStage.country => 12000, PackStage.state => 9000, _ => 3000 };

/// Mittlere Groesse einer Kachel (komprimiert uebertragen), gemessen bei
/// OpenFreeMap im Dezember 2026 (Deutschland), je Zoom in kB.
const _kbPerTile = {5: 200, 6: 120, 7: 100, 8: 80, 9: 172, 10: 91, 11: 44, 12: 25, 13: 16, 14: 25};

/// Umgewandelt bleiben im Mittel so viele kB je Kachel.
const _keptKb = {5: 6, 6: 6, 7: 6, 8: 12, 9: 20, 10: 16, 11: 10, 12: 10, 13: 7, 14: 15};

/// Kacheln eines Gebiets beim Zoom z (nur die, die den Umriss beruehren).
List<(int, int)> tilesFor((double, double, double, double) box, int z, [Region? clip]) {
  final n = 1 << z;
  int tx(double lon) => ((lon + 180) / 360 * n).floor().clamp(0, n - 1);
  int ty(double lat) => (mercY(lat) * n).floor().clamp(0, n - 1);
  final (s, w, nn, e) = box;
  final x0 = tx(w), x1 = tx(e), y0 = ty(nn), y1 = ty(s), cols = x1 - x0 + 1, rows = y1 - y0 + 1;
  if (clip == null) {
    return [for (var x = x0; x <= x1; x++) for (var y = y0; y <= y1; y++) (x, y)];
  }
  // Umriss auf das Kachelraster malen: Rand entlang der Kanten, innen zeilenweise
  final hit = Uint8List(cols * rows);
  final cross = List.generate(rows, (_) => <double>[]);
  void mark(double x, double y) {
    final c = x.floor() - x0, r = y.floor() - y0;
    if (c >= 0 && r >= 0 && c < cols && r < rows) hit[r * cols + c] = 1;
  }

  for (final ring in clip.rings) {
    final m = ring.length ~/ 2;
    if (m == 0) continue;
    double px(int i) => (ring[i * 2 + 1] + 180) / 360 * n;
    double py(int i) => mercY(ring[i * 2]) * n;
    var xa = px(m - 1), ya = py(m - 1);
    for (var i = 0; i < m; i++) {
      final xb = px(i), yb = py(i);
      final steps = (math.max((xb - xa).abs(), (yb - ya).abs()) * 3).ceil();
      for (var k = 0; k <= steps; k++) {
        final t = steps == 0 ? 0.0 : k / steps;
        mark(xa + (xb - xa) * t, ya + (yb - ya) * t);
      }
      final lo = math.min(ya, yb), hi = math.max(ya, yb);
      for (var r = math.max(0, (lo - .5).ceil() - y0); r < rows && r + y0 + .5 < hi; r++) {
        cross[r].add(xa + (r + y0 + .5 - ya) / (yb - ya) * (xb - xa));
      }
      xa = xb;
      ya = yb;
    }
  }
  for (var r = 0; r < rows; r++) {
    final c = cross[r]..sort();
    for (var k = 0; k + 1 < c.length; k += 2) {
      for (var x = math.max(x0, c[k].ceil()); x <= x1 && x < c[k + 1]; x++) {
        hit[r * cols + x - x0] = 1;
      }
    }
  }
  return [
    for (var x = 0; x < cols; x++)
      for (var y = 0; y < rows; y++)
        if (hit[y * cols + x] == 1) (x + x0, y + y0)
  ];
}

/// Zoom fuer ein Gebiet: der Stufe, aber hoechstens [maxTiles] Kacheln.
int zoomFor((double, double, double, double) box, PackStage stage, [Region? clip]) {
  final most = maxTiles(stage);
  var z = stage.zoom;
  while (z > 5 && _roughCount(box, z) > most * 6) {
    z--;
  }
  while (z > 5 && tilesFor(box, z, clip).length > most) {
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
(int, int) estimate(List<(int, int, int)> tiles) {
  var dl = 0, kept = 0;
  for (final (z, _, _) in tiles) {
    dl += _kbPerTile[z] ?? 60;
    kept += _keptKb[z] ?? 10;
  }
  return (dl * 1024, kept * 1024);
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

/// Zustand der genauen Karte eines Landes.
enum CountryMap { missing, old, ok }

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
  final List<(int, int, int)> tiles;
  final done = <int>{};
  JobState state = JobState.running;
  String version = '';
  int bytes = 0;

  double get progress => tiles.isEmpty ? 1 : done.length / tiles.length;
}

/// Verwaltet Pakete und Downloads.
class MapsService extends ChangeNotifier {
  MapsService({required this.store, required this.source, required this.kv, this.clock = DateTime.now, this.parallel = 4, Future<Uint8List> Function(Uint8List raw, int zoom)? convert})
      : convert = convert ?? ((raw, z) async => convertTile(raw, z));

  final PackStore? store;
  final TileSource? source;
  final KeyValueStore kv;
  final DateTime Function() clock;
  final int parallel;

  /// Umwandeln einer Kachel; in der App ausserhalb der Oberflaeche.
  final Future<Uint8List> Function(Uint8List raw, int zoom) convert;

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
      try {
        if (await st.open(id) case final r?) packs.add(MapPack.open(r));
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
        // aeltere Fassung: nur x und y, alle im Zoom des Pakets
        final tiles = [
          for (final t in (j['tiles'] as List).cast<List>())
            if (t.length == 2) (req.z, t[0] as int, t[1] as int) else (t[0] as int, t[1] as int, t[2] as int)
        ];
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
    final job = MapJob(req, req.tiles());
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
    notifyListeners();
    p.close();
    await store?.delete(packId(p));
  }

  /// Genaue Karte dieses Landes: fehlt sie, ist sie veraltet, oder ist alles gut?
  CountryMap countryState(Country c) {
    final key = 'c:${c.index}';
    if (jobs.any((j) => j.req.key == key && j.req.stage == PackStage.country)) return CountryMap.ok;
    final p = packs.where((p) => p.key == key && p.stage == PackStage.country).firstOrNull;
    return p == null
        ? CountryMap.missing
        : p.old
            ? CountryMap.old
            : CountryMap.ok;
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
    // Stufe neu bestimmen: alte Pakete waren groeber
    await start(MapRequest(stage: p.stage, key: k, names: p.names, box: p.box, zoom: zoomFor(p.box, p.stage, clip), clip: clip));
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
      for (final q in decodeChunk(await convert(raw, z), z, tx, ty).points) {
        if (q.kind > PK.village) continue;
        final d = (q.x - x) * (q.x - x) + (q.y - y) * (q.y - y);
        if (d < bd) {
          bd = d;
          best = q.name;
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
      return await import(_stream(o.url));
    } catch (_) {
      return null;
    }
  }

  /// Fuer Tests austauschbar.
  Future<Uint8List> Function(String url) get _get => httpGetOverride ?? platform.httpGet;
  Future<Uint8List> Function(String url)? httpGetOverride;
  Stream<List<int>> _stream(String url) => httpGetOverride == null ? platform.httpStream(url) : Stream.fromFuture(httpGetOverride!(url));

  /// Groesser wird kein Paket; mehr nimmt die App von anderen Handys nicht an.
  static const maxImport = 1 << 29;

  /// Beschreibung zum Anbieten (siehe ShareServer).
  static Map<String, Object> describe(MapPack p, String stand) =>
      {'names': p.names, 'stage': p.stage.index, 'size': p.size, 'stand': stand};

  /// Fertiges Paket von einem anderen Handy uebernehmen.
  Future<MapPack?> import(Stream<List<int>> bytes) async {
    final st = store;
    if (st == null) return null;
    final tmp = 'eingang-${_imports++}';
    var got = 0;
    try {
      await st.write(tmp, bytes.map((c) {
        got += c.length;
        if (got > maxImport) throw const FormatException('kartenpaket zu gross');
        return c;
      }));
      final r = await st.open(tmp);
      if (r == null) return null;
      final String id;
      try {
        id = packId(MapPack.open(r));
      } finally {
        r.close();
      }
      return await _adopt(tmp, id);
    } catch (_) {
      await st.delete(tmp);
      return null;
    }
  }

  int _imports = 0;

  /// Fertig geschriebenes Paket [tmp] unter seinem Namen einsetzen.
  Future<MapPack> _adopt(String tmp, String id) async {
    final st = store!;
    for (final o in packs.where((o) => packId(o) == id).toList()) {
      packs.remove(o);
      o.close();
    }
    await st.rename(tmp, id);
    final p = MapPack.open((await st.open(id))!);
    packs.add(p);
    _sortPacks();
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
            'tiles': [for (final (z, x, y) in j.tiles) [z, x, y]],
          }
      ]));

  /// Fertige Stuecke eines angefangenen Downloads: (Zoom, x, y) -> (Anfang, Laenge).
  Future<Map<(int, int, int), (int, int)>> _scan(MapJob j) async {
    final out = <(int, int, int), (int, int)>{};
    final part = await store?.openPart(j.req.id);
    if (part == null) return out;
    var p = 0;
    try {
      while (p + 12 <= part.length) {
        final h = ByteData.sublistView(part.range(p, 12));
        final v = h.getUint32(0), y = h.getUint32(4), n = h.getUint32(8);
        if (p + 12 + n > part.length) break;
        final z = v >> 24;
        out[(z == 0 ? j.req.z : z, v & 0xffffff, y)] = (p + 12, n);
        p += 12 + n;
      }
    } finally {
      part.close();
    }
    if (p < part.length) await store!.truncatePart(j.req.id, p);
    return out;
  }

  Future<void> _readDone(MapJob j) async {
    final have = await _scan(j);
    for (final (i, t) in j.tiles.indexed) {
      if (have.containsKey(t)) j.done.add(i);
    }
    j.bytes = have.values.fold(0, (s, e) => s + e.$2);
    _autoResume.add(j);
  }

  final _running = <MapJob>{};

  Future<void> _run(MapJob j) async {
    if (_running.contains(j)) return;
    _running.add(j);
    try {
      await _work(j);
    } catch (_) {
      // z. B. Speicher voll: anhalten, spaeter von Hand weiter
      j.state = JobState.failed;
      if (!_disposed) notifyListeners();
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
    var writing = Future<void>.value();
    var lastNote = clock();
    Future<void> worker() async {
      while (next < todo.length && j.state == JobState.running && !_disposed && fails < 8) {
        if (!_netOk) {
          j.state = link == NetLink.none ? JobState.waitNet : JobState.waitWifi;
          return;
        }
        final i = todo[next++];
        final (z, x, y) = j.tiles[i];
        Uint8List? raw;
        for (var a = 0; a < 3 && raw == null; a++) {
          try {
            raw = await src.fetch(j.version, z, x, y);
          } catch (_) {
            if (a < 2) await Future<void>.delayed(Duration(milliseconds: 500 << (a * 2)));
          }
        }
        if (raw == null) {
          fails++;
          continue;
        }
        final chunk = raw.isEmpty ? Uint8List(0) : await convert(raw, z);
        if (_disposed || !jobs.contains(j)) return;
        final rec = ByteData(12)
          ..setUint32(0, z * (1 << 24) + x)
          ..setUint32(4, y)
          ..setUint32(8, chunk.length);
        final all = (BytesBuilder(copy: false)
              ..add(rec.buffer.asUint8List())
              ..add(chunk))
            .toBytes();
        // nacheinander schreiben, damit sich Stuecke nie vermischen
        final w = writing = writing.then((_) => st.appendPart(j.req.id, all));
        await w;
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
    final have = await _scan(j);
    final parts = [for (final e in have.entries) if (e.value.$2 > 0) e];
    final head = packHead(
      stage: j.req.stage,
      zoom: j.req.z,
      key: j.req.key,
      created: clock(),
      source: 'openfreemap ${j.version}',
      names: j.req.names,
      box: j.req.box,
      tiles: [for (final e in parts) (e.key.$1, e.key.$2, e.key.$3, e.value.$2)],
    );
    final part = await st.openPart(j.req.id);
    final tmp = 'fertig-${j.req.id}';
    try {
      await st.write(tmp, () async* {
        yield head;
        for (final e in parts) {
          yield part!.range(e.value.$1, e.value.$2);
        }
      }());
    } finally {
      part?.close();
    }
    await _adopt(tmp, j.req.id);
    await st.deletePart(j.req.id);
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
    final all = [...packs];
    packs.clear();
    notifyListeners();
    for (final p in all) {
      p.close();
      await store?.delete(packId(p));
    }
  }
}
