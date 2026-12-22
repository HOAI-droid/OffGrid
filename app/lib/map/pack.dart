// Kartenpakete ("OGK2"): Strassen mit Namen, Wege, Haeuser, Wasser, Wald, Orte
// und wichtige Stellen einer Gegend, aus Vektorkacheln umgewandelt. Klein genug,
// um sie von Handy zu Handy weiterzugeben. Format: PROTOKOLL 8.2.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../l10n/strings.dart';
import 'mvt.dart';

/// Stufen, von genau bis grob.
enum PackStage {
  /// ~20 km um einen Ort: alles, auch Haeuser, Geschaefte und Haltestellen.
  area(14),

  /// Bundesland/Provinz: alle Strassen und Wege mit Namen.
  state(13),

  /// Land: alle Strassen, viele Wege.
  country(12),

  /// Grob (Laender eines Kontinents): Autobahnen, Staedte.
  coarse(7);

  const PackStage(this.zoom);

  /// Genauester Kachel-Zoom des Pakets (sehr grosse Gebiete: weniger).
  final int zoom;

  /// Kachel-Zooms eines Pakets: der genaue und einer zum Herauszoomen.
  List<int> levels(int main) => switch (this) {
        PackStage.coarse => [main],
        PackStage.country => [main, if (main > 9) 8],
        _ => [main, if (main > 9) main - 3],
      };
}

/// Arten im Paket. Linien und Flaechen < 20, Punkte >= 20.
/// Flaechen sind geschlossene Ringe (Loecher als eigene Ringe, gerade/ungerade).
abstract final class PK {
  static const motorway = 1, primary = 2, secondary = 3, minor = 4, path = 5, rail = 6, river = 7, stream = 8, water = 9;
  static const tertiary = 10, service = 11;
  static const wood = 12, built = 13, field = 14, building = 15, waterArea = 17;

  /// Name entlang einer Strasse oder eines Flusses.
  static const name = 16;
  static const border = 18, stateBorder = 19;
  static const city = 20, town = 21, village = 22, suburb = 23, waterName = 24;
  static const hospital = 30, pharmacy = 31, police = 32, fire = 33, drinkingWater = 34;
  static const station = 35, tram = 36, bus = 37, supermarket = 38, toilets = 39, school = 40, doctor = 41, fuel = 42, atm = 43;
  static const shelter = 44, bakery = 45, charging = 46, camp = 47, peak = 48;

  static bool isLine(int k) => k < 20;
  static bool isArea(int k) => k >= wood && k <= building || k == waterArea;

  /// Was eine Kachel dieses Zooms behaelt.
  static bool keep(int k, int zoom) => switch (k) {
        motorway || primary || river || waterArea || border || city => true,
        secondary || rail || wood || stateBorder || town => zoom >= 8,
        tertiary || built || village || waterName => zoom >= 10,
        minor || path || name || suburb => zoom >= 12,
        building => zoom >= 14,
        stream || service || field => zoom >= 13,
        _ => zoom >= 12,
      };
}

/// Linie oder Ring in Kachel-Einheiten (0..4096, x/y abwechselnd).
class PackLine {
  PackLine(this.kind, this.pts);
  final int kind;
  final Float32List pts;
}

/// Name entlang einer Linie; [ref]: Nummer (`A5`), dann nur ein Punkt.
class PackName {
  PackName(this.cls, this.ref, this.pts, this.name);

  /// Art der Strasse (oder [PK.river]).
  final int cls;
  final bool ref;
  final Float32List pts;
  final String name;
}

/// Ort oder Stelle, Mercator 0..1.
class PackPoint {
  PackPoint(this.kind, this.x, this.y, this.rank, this.name);
  final int kind;
  final double x, y;
  final int rank;
  final String name;
}

class PackTile {
  PackTile(this.zoom, this.x, this.y, this.lines, this.points, this.names);
  final int zoom, x, y;
  final List<PackLine> lines;
  final List<PackPoint> points;
  final List<PackName> names;
}

/// Bytes eines Pakets, stueckweise lesbar (grosse Pakete bleiben in der Datei).
abstract class PackReader {
  int get length;

  /// Datei auf dem Speicher (fuer die Suche neben der Oberflaeche), sonst null.
  String? get path => null;
  Uint8List range(int off, int len);
  void close();
}

class BytesReader implements PackReader {
  BytesReader(this.bytes);
  final Uint8List bytes;
  @override
  String? get path => null;
  @override
  int get length => bytes.length;
  @override
  Uint8List range(int off, int len) => Uint8List.sublistView(bytes, off, off + len);
  @override
  void close() {}
}

/// Ein Kartenpaket; Kacheln werden erst beim Zeichnen gelesen.
class MapPack {
  MapPack._(this._in, this.version, this.stage, this.zoom, this.created, this.source, this.key, this.names, this.box, this._dir, this._data) {
    for (var i = 0; i < tiles; i++) {
      final (z, x, y) = tileAt(i);
      (_index[z] ??= {})[_id(z, x, y)] = i;
    }
  }

  final PackReader _in;

  /// 1: alte Pakete ohne Namen und Haeuser; aktualisieren lohnt sich.
  final int version;
  final PackStage stage;

  /// Genauester Kachel-Zoom.
  final int zoom;
  final DateTime created;
  final String source;

  /// Wofuer das Paket gebaut wurde (zum Aktualisieren): "a:lat,lon", "s:N" (Bundesland), "c:N" (Land).
  final String key;

  /// Name der Gegend: de en es fr pt tr.
  final List<String> names;

  /// Grad: sued, west, nord, ost.
  final (double, double, double, double) box;
  final Uint32List _dir;
  final int _data;
  final _cache = <int, PackTile>{};

  /// Zoom -> Kachel -> Nummer.
  final _index = <int, Map<int, int>>{};

  static int _id(int z, int x, int y) => y * (1 << z) + x;

  bool get old => version < 2;
  int get tiles => _dir.length ~/ 4;
  int get size => _in.length;

  /// Vorhandene Kachel-Zooms, grob zuerst.
  late final List<int> levels = _index.keys.toList()..sort();

  String get name {
    final n = names[tr.lang.index];
    return normalCase ? n : n.toLowerCase();
  }

  /// Kachelnummer i: Zoom, x, y.
  (int, int, int) tileAt(int i) {
    final v = _dir[i * 4], z = v >> 24;
    return (z == 0 ? zoom : z, v & 0xffffff, _dir[i * 4 + 1]);
  }

  bool has(int z, int x, int y) => _index[z]?.containsKey(_id(z, x, y)) ?? false;

  /// Kacheln des Zooms [z] im Ausschnitt (Mercator 0..1).
  List<int> visible(int z, double x0, double y0, double x1, double y1) {
    final m = _index[z];
    if (m == null) return const [];
    final n = 1 << z;
    int c(double v) => (v * n).floor().clamp(0, n - 1);
    return [
      for (var y = c(y0); y <= c(y1); y++)
        for (var x = c(x0); x <= c(x1); x++) ?m[_id(z, x, y)]
    ];
  }

  PackTile tile(int i) {
    final hit = _cache.remove(i);
    if (hit != null) return _cache[i] = hit;
    if (_cache.length >= 160) _cache.remove(_cache.keys.first);
    final (z, x, y) = tileAt(i);
    try {
      return _cache[i] = decodeChunk(_in.range(_data + _dir[i * 4 + 2], _dir[i * 4 + 3]), z, x, y);
    } catch (_) {
      // beschaedigtes Stueck (Paket kam vielleicht von einem fremden Handy): leer statt Absturz
      return _cache[i] = PackTile(z, x, y, const [], const [], const []);
    }
  }

  String? get path => _in.path;

  /// Kachel [i] nur nach Namen durchsehen, siehe [scanChunk].
  void scan(int i, {ScanPoint? onPoint, ScanStreet? onStreet}) {
    final (z, x, y) = tileAt(i);
    try {
      scanChunk(_in.range(_data + _dir[i * 4 + 2], _dir[i * 4 + 3]), z, x, y, onPoint: onPoint, onStreet: onStreet);
    } catch (_) {
      // beschaedigtes Stueck: wie beim Zeichnen auslassen
    }
  }

  /// Naechster Ort (Stadt, Kleinstadt, Dorf) zu einer Stelle, sonst null.
  String? townNear(double x, double y) {
    for (final z in levels.reversed) {
      final n = 1 << z;
      final i = _index[z]![_id(z, (x * n).floor(), (y * n).floor())];
      if (i == null) continue;
      String? best;
      var bd = double.infinity;
      for (final p in tile(i).points) {
        if (p.kind > PK.village) continue;
        // eine Stadt reicht weiter als ein Dorf
        final d = ((p.x - x) * (p.x - x) + (p.y - y) * (p.y - y)) * const [1, 4, 9][p.kind - PK.city];
        if (d < bd) {
          bd = d;
          best = p.name;
        }
      }
      if (best != null) return best;
    }
    return null;
  }

  /// Das ganze Paket in Stuecken (Weitergeben an ein anderes Handy).
  Stream<List<int>> stream() async* {
    for (var p = 0; p < size; p += 1 << 16) {
      yield _in.range(p, math.min(1 << 16, size - p));
    }
  }

  void close() => _in.close();

  static MapPack parse(Uint8List b) => open(BytesReader(b));

  static MapPack open(PackReader r) {
    const bad = FormatException('kein kartenpaket');
    final b = r.range(0, math.min(r.length, 4096));
    if (b.length < 12) throw bad;
    final version = switch (String.fromCharCodes(b.sublist(0, 4))) { 'OGK1' => 1, 'OGK2' => 2, _ => throw bad };
    final bd = ByteData.sublistView(b);
    try {
      var p = 5;
      final stage = PackStage.values[b[p++].clamp(0, PackStage.values.length - 1)];
      final zoom = b[p++];
      p++;
      final created = DateTime.fromMillisecondsSinceEpoch(bd.getUint32(p) * 1000);
      p += 4;
      String str() {
        final n = b[p++];
        final s = utf8.decode(b.sublist(p, p + n), allowMalformed: true);
        p += n;
        return s;
      }

      final source = str();
      final key = str();
      final names = [for (var i = 0; i < 6; i++) str()];
      final box = (bd.getFloat64(p), bd.getFloat64(p + 8), bd.getFloat64(p + 16), bd.getFloat64(p + 24));
      p += 32;
      final n = bd.getUint32(p);
      p += 4;
      if (p + n * 16 > r.length) throw const FormatException('kartenpaket unvollstaendig');
      final raw = r.range(p, n * 16);
      final dd = ByteData.sublistView(raw);
      final dir = Uint32List(n * 4);
      for (var i = 0; i < n * 4; i++) {
        dir[i] = dd.getUint32(i * 4);
      }
      p += n * 16;
      if (n > 0) {
        final last = dir[(n - 1) * 4 + 2] + dir[(n - 1) * 4 + 3];
        if (p + last > r.length) throw const FormatException('kartenpaket unvollstaendig');
      }
      return MapPack._(r, version, stage, zoom, created, source, key, names, box, dir, p);
    } on RangeError {
      throw bad;
    }
  }
}

/// Kopf und Verzeichnis eines Pakets; danach folgen die Stuecke in dieser Reihenfolge.
Uint8List packHead({
  required PackStage stage,
  int? zoom,
  String key = '',
  required DateTime created,
  required String source,
  required List<String> names,
  required (double, double, double, double) box,
  required List<(int, int, int, int)> tiles,
}) {
  final out = BytesBuilder(copy: false);
  final h = ByteData(8);
  void u32(int v) {
    h.setUint32(0, v);
    out.add(Uint8List.fromList(h.buffer.asUint8List(0, 4)));
  }

  void str(String s) {
    var e = utf8.encode(s);
    if (e.length > 255) e = e.sublist(0, 255);
    out
      ..addByte(e.length)
      ..add(e);
  }

  out.add('OGK2'.codeUnits);
  out
    ..addByte(2)
    ..addByte(stage.index)
    ..addByte(zoom ?? stage.zoom)
    ..addByte(0);
  u32(created.millisecondsSinceEpoch ~/ 1000);
  str(source);
  str(key);
  for (var i = 0; i < 6; i++) {
    str(i < names.length ? names[i] : '');
  }
  for (final v in [box.$1, box.$2, box.$3, box.$4]) {
    h.setFloat64(0, v);
    out.add(Uint8List.fromList(h.buffer.asUint8List(0, 8)));
  }
  u32(tiles.length);
  final dir = ByteData(tiles.length * 16);
  var off = 0;
  for (final (i, (z, x, y, len)) in tiles.indexed) {
    dir
      ..setUint32(i * 16, z * (1 << 24) + x)
      ..setUint32(i * 16 + 4, y)
      ..setUint32(i * 16 + 8, off)
      ..setUint32(i * 16 + 12, len);
    off += len;
  }
  out.add(dir.buffer.asUint8List());
  return out.toBytes();
}

/// Fertiges Paket aus umgewandelten Kacheln (Zoom, x, y, Daten).
Uint8List writePack({
  required PackStage stage,
  int? zoom,
  String key = '',
  required DateTime created,
  required String source,
  required List<String> names,
  required (double, double, double, double) box,
  required List<(int, int, int, Uint8List)> chunks,
}) {
  final out = BytesBuilder(copy: false)
    ..add(packHead(
        stage: stage,
        zoom: zoom,
        key: key,
        created: created,
        source: source,
        names: names,
        box: box,
        tiles: [for (final (z, x, y, d) in chunks) (z, x, y, d.length)]));
  for (final (_, _, _, d) in chunks) {
    out.add(d);
  }
  return out.toBytes();
}

// ---- Umwandeln: Vektorkachel -> Paket-Kachel ----

const _poi = {
  'hospital': PK.hospital,
  'pharmacy': PK.pharmacy,
  'police': PK.police,
  'fire_station': PK.fire,
  'drinking_water': PK.drinkingWater,
  'station': PK.station,
  'halt': PK.station,
  'subway': PK.station,
  'tram_stop': PK.tram,
  'bus_stop': PK.bus,
  'bus_station': PK.bus,
  'supermarket': PK.supermarket,
  'convenience': PK.supermarket,
  'toilets': PK.toilets,
  'school': PK.school,
  'university': PK.school,
  'doctors': PK.doctor,
  'fuel': PK.fuel,
  'atm': PK.atm,
  'bank': PK.atm,
  'shelter': PK.shelter,
  'alpine_hut': PK.shelter,
  'bakery': PK.bakery,
  'charging_station': PK.charging,
  'camp_site': PK.camp,
};

final _isHospital = RegExp(r'^(?!.*(?:am|beim|im) ).*(?:hospital|krankenhaus|klinikum|h[ôo]pital|hastane)', caseSensitive: false);

int? _road(String c, String sub) => switch (c) {
      'motorway' || 'trunk' => PK.motorway,
      'primary' => PK.primary,
      'secondary' => PK.secondary,
      'tertiary' => PK.tertiary,
      'minor' || 'busway' => PK.minor,
      'service' => PK.service,
      // Fussgaengerzonen wie Strassen
      'path' when sub == 'pedestrian' => PK.minor,
      'path' || 'track' => PK.path,
      _ => null,
    };

int? _kindOf(String layer, MvtFeature f) {
  final c = f.str('class') ?? '';
  switch (layer) {
    case 'transportation':
      if (f.type != 2) return null;
      return c == 'rail' || c == 'transit' ? PK.rail : _road(c, f.str('subclass') ?? '');
    case 'waterway':
      if (f.type != 2) return null;
      return c == 'river' || c == 'canal' ? PK.river : PK.stream;
    case 'water':
      return f.type == 3 ? PK.waterArea : null;
    case 'landcover':
      if (f.type != 3) return null;
      return switch (c) {
        'wood' => PK.wood,
        'grass' || 'farmland' || 'wetland' => PK.field,
        _ => null,
      };
    case 'landuse':
      if (f.type != 3) return null;
      return switch (c) {
        'residential' || 'suburb' || 'neighbourhood' || 'commercial' || 'industrial' || 'retail' => PK.built,
        'cemetery' => PK.field,
        _ => null,
      };
    case 'building':
      return f.type == 3 ? PK.building : null;
    case 'boundary':
      if (f.type != 2 || f.number('maritime') == 1) return null;
      return switch (f.number('admin_level')?.toInt()) { 2 => PK.border, 4 => PK.stateBorder, _ => null };
    case 'place':
      if (f.type != 1) return null;
      return switch (c) {
        'city' => PK.city,
        'town' => PK.town,
        'village' => PK.village,
        'suburb' || 'quarter' || 'hamlet' || 'neighbourhood' => PK.suburb,
        _ => null,
      };
    case 'water_name':
      return f.type == 1 && c == 'lake' ? PK.waterName : null;
    case 'mountain_peak':
      return f.type == 1 ? PK.peak : null;
    case 'poi':
      if (f.type != 1) return null;
      final sub = f.str('subclass');
      // Unter "clinic" stehen auch Fachpraxen und Plasmaspenden: rot nur, wer
      // sich Krankenhaus nennt, sonst Arzt. Pflegeheime helfen niemandem weiter.
      if (sub == 'nursing_home') return null;
      if (sub == 'clinic') return _isHospital.hasMatch(f.str('name') ?? '') ? PK.hospital : PK.doctor;
      return _poi[sub] ?? _poi[c];
  }
  return null;
}

const _layers = {
  'transportation', 'transportation_name', 'waterway', 'water', 'water_name', 'landcover', 'landuse', 'building', 'boundary', 'place', 'poi', 'mountain_peak', //
};

/// Lateinische Schrift bevorzugt: die Kartenschrift kann nicht alle Schriften.
(String, Uint8List) _nameOf(MvtFeature f, [String? extra]) {
  var name = f.str('name:latin') ?? f.str('name') ?? '';
  if (extra != null && name.isNotEmpty) name = '$name $extra';
  var e = utf8.encode(name);
  if (e.length > 60) {
    name = String.fromCharCodes(name.runes.take(30));
    e = utf8.encode(name);
  }
  return (name, e);
}

/// Wandelt eine Vektorkachel des Zooms [zoom] in eine Paket-Kachel um.
Uint8List convertTile(Uint8List mvt, int zoom) {
  var count = 0;
  final body = BytesBuilder(copy: false);
  void varint(int v) {
    while (v >= 0x80) {
      body.addByte((v & 0x7f) | 0x80);
      v = v ~/ 128;
    }
    body.addByte(v);
  }

  int zz(int v) => v < 0 ? -v * 2 - 1 : v * 2;
  void points(List<int> pts, double scale) {
    varint(pts.length ~/ 2);
    var px = 0, py = 0;
    for (var i = 0; i < pts.length; i += 2) {
      final x = (pts[i] * scale).round(), y = (pts[i + 1] * scale).round();
      varint(zz(x - px));
      varint(zz(y - py));
      px = x;
      py = y;
    }
  }

  void name(int cls, List<int> pts, double scale, Uint8List text) {
    body.addByte(PK.name);
    points(pts, scale);
    body
      ..addByte(cls)
      ..addByte(text.length)
      ..add(text);
    count++;
  }

  final refs = <String>{};
  for (final l in decodeMvt(mvt, only: _layers)) {
    final scale = 4096 / l.extent;
    // Wartehaeuschen an Haltestellen sind keine Schutzhuetten
    final stops = [
      if (l.name == 'poi')
        for (final f in l.features)
          if (f.geometry.isNotEmpty && const [PK.bus, PK.tram].contains(_kindOf('poi', f))) f.geometry.first,
    ];
    for (final f in l.features) {
      if (l.name == 'transportation_name' || l.name == 'waterway') {
        final cls = l.name == 'waterway' ? _kindOf(l.name, f) : _road(f.str('class') ?? '', f.str('subclass') ?? '');
        if (cls == null || f.type != 2) continue;
        final (n, e) = _nameOf(f);
        if (e.isNotEmpty && PK.keep(PK.name, zoom) && cls != PK.path && cls != PK.service) {
          for (final part in f.geometry) {
            // zu kurz fuer den Namen, auch ganz nah herangezoomt
            if (_length(part) * scale < n.length * 12) continue;
            name(cls, _simplify(part, 6 / scale), scale, e);
          }
        }
        // "B 3;B 26": die erste genuegt
        final ref = (f.str('ref') ?? '').split(';').first.trim();
        if (ref.isNotEmpty && ref.length <= 8 && cls <= PK.primary && f.geometry.isNotEmpty) {
          final g = f.geometry.reduce((a, b) => a.length >= b.length ? a : b), m = g.length ~/ 4 * 2;
          final x = g[m] * scale, y = g[m + 1] * scale;
          if (x >= 0 && y >= 0 && x < 4096 && y < 4096 && refs.add('$ref ${x ~/ 1400} ${y ~/ 1400}')) {
            name(cls | 0x40, [g[m], g[m + 1]], scale, utf8.encode(ref));
          }
        }
      }
      final k = _kindOf(l.name, f);
      if (k == null || !PK.keep(k, zoom)) continue;
      if (PK.isLine(k)) {
        final area = PK.isArea(k), house = k == PK.building;
        for (final part in f.geometry) {
          if (area && _tiny(part, (house ? 9 : k == PK.waterArea ? 12 : 40) / scale)) continue;
          final pts = area ? _simplifyRing(part, (house ? 3 : 7) / scale) : _simplify(part, 4 / scale);
          if (pts.length < (area ? 6 : 4)) continue;
          body.addByte(k);
          points(pts, scale);
          count++;
        }
      } else {
        if (f.geometry.isEmpty) continue;
        final g = f.geometry.first;
        final x = (g[0] * scale).round(), y = (g[1] * scale).round();
        if (x < 0 || y < 0 || x >= 4096 || y >= 4096) continue;
        if (k == PK.shelter && f.str('name') == null) {
          if (zoom < 14 || stops.any((s) => (s[0] - g[0]).abs() * scale < 110 && (s[1] - g[1]).abs() * scale < 110)) continue;
        }
        final ele = k == PK.peak ? f.number('ele') : null;
        final (_, e) = _nameOf(f, ele == null ? null : '${ele.round()} m');
        if (e.isEmpty && k < 30) continue;
        var rank = (f.number('rank') ?? 0).toInt().clamp(0, 99);
        if (f.str('class') == 'neighbourhood') rank += 100;
        body.addByte(k);
        varint(zz(x));
        varint(zz(y));
        body
          ..addByte(rank)
          ..addByte(e.length)
          ..add(e);
        count++;
      }
    }
  }
  final out = BytesBuilder(copy: false);
  var v = count;
  while (v >= 0x80) {
    out.addByte((v & 0x7f) | 0x80);
    v = v ~/ 128;
  }
  out
    ..addByte(v)
    ..add(body.toBytes());
  return out.toBytes();
}

double _length(Int32List p) {
  var s = 0.0;
  for (var i = 0; i + 3 < p.length; i += 2) {
    final dx = p[i + 2] - p[i], dy = p[i + 3] - p[i + 1];
    s += math.sqrt(dx * dx + dy * dy);
  }
  return s;
}

/// Flaechenringe: Stuecke am Kachelrand weglassen (sonst entstehen Gitterlinien).
List<Float32List> _dropEdges(Float32List r, int ext) {
  int side(double x, double y) => x <= 0
      ? 1
      : x >= ext
          ? 2
          : y <= 0
              ? 3
              : y >= ext
                  ? 4
                  : 0;
  final out = <Float32List>[];
  var cur = <double>[];
  for (var i = 0; i + 3 < r.length; i += 2) {
    final a = side(r[i], r[i + 1]), b = side(r[i + 2], r[i + 3]);
    if (a != 0 && a == b) {
      if (cur.length >= 4) out.add(Float32List.fromList(cur));
      cur = [];
      continue;
    }
    if (cur.isEmpty) cur.addAll([r[i], r[i + 1]]);
    cur.addAll([r[i + 2], r[i + 3]]);
  }
  if (cur.length >= 4) out.add(Float32List.fromList(cur));
  return out;
}

/// Ring kleiner als [min] in beiden Richtungen: im Zeichenmuster nicht zu sehen.
bool _tiny(Int32List r, double min) {
  var x0 = 1 << 30, y0 = 1 << 30, x1 = -(1 << 30), y1 = -(1 << 30);
  for (var i = 0; i + 1 < r.length; i += 2) {
    x0 = math.min(x0, r[i]);
    x1 = math.max(x1, r[i]);
    y0 = math.min(y0, r[i + 1]);
    y1 = math.max(y1, r[i + 1]);
  }
  return x1 - x0 < min && y1 - y0 < min;
}

/// Geschlossener Ring: in zwei Haelften vereinfachen (Anfang = Ende).
List<int> _simplifyRing(Int32List p, double tol) {
  final n = p.length ~/ 2;
  if (n < 4) return p;
  final h = n ~/ 2;
  final a = _simplify(Int32List.sublistView(p, 0, (h + 1) * 2), tol);
  final b = _simplify(Int32List.sublistView(p, h * 2), tol);
  return [...a, ...b.skip(2)];
}

/// Douglas-Peucker in Kachel-Einheiten.
List<int> _simplify(Int32List p, double tol) {
  final n = p.length ~/ 2;
  if (n < 3) return p;
  final keep = List.filled(n, false);
  keep[0] = keep[n - 1] = true;
  final stack = <int>[0, n - 1];
  while (stack.isNotEmpty) {
    final b = stack.removeLast(), a = stack.removeLast();
    final x1 = p[a * 2].toDouble(), y1 = p[a * 2 + 1].toDouble(), x2 = p[b * 2].toDouble(), y2 = p[b * 2 + 1].toDouble();
    final dx = x2 - x1, dy = y2 - y1;
    final len = math.sqrt(dx * dx + dy * dy);
    var best = 0.0, idx = -1;
    for (var i = a + 1; i < b; i++) {
      final x = p[i * 2], y = p[i * 2 + 1];
      final d = len > 0 ? (dy * x - dx * y + x2 * y1 - y2 * x1).abs() / len : math.sqrt((x - x1) * (x - x1) + (y - y1) * (y - y1));
      if (d > best) {
        best = d;
        idx = i;
      }
    }
    if (best > tol) {
      keep[idx] = true;
      stack.addAll([a, idx, idx, b]);
    }
  }
  return [
    for (var i = 0; i < n; i++)
      if (keep[i]) ...[p[i * 2], p[i * 2 + 1]]
  ];
}

/// Paket-Kachel lesen.
PackTile decodeChunk(Uint8List b, int zoom, int tx, int ty) {
  var p = 0;
  int varint() {
    var v = 0, s = 1;
    while (true) {
      final x = b[p++];
      v += (x & 0x7f) * s;
      if (x < 0x80) return v;
      s *= 128;
    }
  }

  int zz(int v) => v.isOdd ? -((v + 1) ~/ 2) : v ~/ 2;
  Float32List points() {
    final m = varint();
    if (m > b.length) throw const FormatException('kartenstueck kaputt');
    final pts = Float32List(m * 2);
    var x = 0, y = 0;
    for (var j = 0; j < m; j++) {
      x += zz(varint());
      y += zz(varint());
      pts[j * 2] = x.toDouble();
      pts[j * 2 + 1] = y.toDouble();
    }
    return pts;
  }

  String text() {
    final len = b[p++];
    final s = utf8.decode(Uint8List.sublistView(b, p, p + len), allowMalformed: true);
    p += len;
    return s;
  }

  final n = 1 << zoom;
  final k = 1 / (n * 4096);
  final ox = tx / n, oy = ty / n;
  final lines = <PackLine>[];
  final pois = <PackPoint>[];
  final names = <PackName>[];
  final tile = PackTile(zoom, tx, ty, lines, pois, names);
  if (b.isEmpty) return tile;
  final count = varint();
  for (var i = 0; i < count; i++) {
    final kind = b[p++];
    if (kind == PK.name) {
      final pts = points();
      final cls = b[p++];
      names.add(PackName(cls & 0x3f, cls & 0x40 != 0, pts, text()));
    } else if (PK.isLine(kind)) {
      final pts = points();
      lines.add(PackLine(kind, pts));
      // Ufer als Linie, ohne die Schnittkanten am Kachelrand
      if (kind == PK.waterArea) lines.addAll([for (final e in _dropEdges(pts, 4096)) PackLine(PK.water, e)]);
    } else {
      final x = zz(varint()), y = zz(varint());
      final rank = b[p++];
      pois.add(PackPoint(kind, ox + x * k, oy + y * k, rank, text()));
    }
  }
  return tile;
}

typedef ScanPoint = void Function(int kind, double x, double y, String name);
typedef ScanStreet = void Function(int cls, double x, double y, String name);

/// Eine Paket-Kachel nur nach Namen durchsehen: Linien werden uebersprungen,
/// Strassennamen kommen mit der Mitte ihrer Linie. Deutlich schneller als [decodeChunk].
void scanChunk(Uint8List b, int zoom, int tx, int ty, {ScanPoint? onPoint, ScanStreet? onStreet}) {
  if (b.isEmpty) return;
  var p = 0;
  int varint() {
    var v = 0, s = 1;
    while (true) {
      final x = b[p++];
      v += (x & 0x7f) * s;
      if (x < 0x80) return v;
      s *= 128;
    }
  }

  void skip(int n) {
    while (n > 0) {
      if (b[p++] < 0x80) n--;
    }
  }

  int zz(int v) => v.isOdd ? -((v + 1) ~/ 2) : v ~/ 2;
  String text(int len) {
    final s = utf8.decode(Uint8List.sublistView(b, p, p + len), allowMalformed: true);
    p += len;
    return s;
  }

  final n = 1 << zoom;
  final k = 1 / (n * 4096);
  final ox = tx / n, oy = ty / n;
  for (var left = varint(); left > 0; left--) {
    final kind = b[p++];
    if (kind == PK.name) {
      final m = varint();
      var x = 0, y = 0;
      if (onStreet == null) {
        skip(m * 2);
      } else {
        for (var j = 0; j <= m ~/ 2 && j < m; j++) {
          x += zz(varint());
          y += zz(varint());
        }
        skip(math.max(0, m - m ~/ 2 - 1) * 2);
      }
      final cls = b[p++];
      final len = b[p++];
      // Nummern (A5) und Fluesse sind keine Strassen
      if (onStreet == null || cls & 0x40 != 0 || cls == PK.river || cls == PK.stream) {
        p += len;
      } else {
        onStreet(cls, ox + x * k, oy + y * k, text(len));
      }
    } else if (PK.isLine(kind)) {
      skip(varint() * 2);
    } else {
      final x = zz(varint()), y = zz(varint());
      p++;
      final len = b[p++];
      if (onPoint == null) {
        p += len;
      } else {
        onPoint(kind, ox + x * k, oy + y * k, text(len));
      }
    }
  }
}
