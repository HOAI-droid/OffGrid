// Kartenpakete ("OGK1"): Strassen, Wege, Wasser, Orte und wichtige Stellen
// (Krankenhaus, Apotheke ...) einer Gegend, aus Vektorkacheln umgewandelt.
// Klein genug, um sie von Handy zu Handy weiterzugeben. Format: PROTOKOLL 8.4.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../l10n/strings.dart';
import 'mvt.dart';

/// Stufen, von genau bis grob.
enum PackStage {
  /// ~20 km um einen Ort: alle Strassen und Wege, Orte, Krankenhaus, Apotheke ...
  area(14),

  /// Bundesland/Provinz: Haupt- und Landstrassen, Bahn, Fluesse, Orte.
  state(11),

  /// Land: Autobahnen, Hauptstrassen, grosse Orte.
  country(9),

  /// Grob (Laender eines Kontinents): Autobahnen, Staedte.
  coarse(7);

  const PackStage(this.zoom);

  /// Kachel-Zoom, aus dem das Paket gebaut wird.
  final int zoom;
}

/// Arten im Paket. Linien und Flaechen < 20, Punkte >= 20.
/// Flaechen sind geschlossene Ringe (Loecher als eigene Ringe, gerade/ungerade).
abstract final class PK {
  static const wood = 12, built = 13, field = 14;
  static bool isArea(int k) => k >= wood && k <= field;

  static const motorway = 1, primary = 2, secondary = 3, minor = 4, path = 5, rail = 6, river = 7, stream = 8, water = 9;
  static const city = 20, town = 21, village = 22, suburb = 23;
  static const hospital = 30, pharmacy = 31, police = 32, fire = 33, drinkingWater = 34;

  static bool isLine(int k) => k < 20;

  /// Ab welchem Karten-Zoom eine Art gezeichnet wird.
  static double minZoom(int k) => switch (k) {
        motorway => 5,
        primary => 7.5,
        secondary => 10,
        minor => 12.5,
        path => 13.5,
        rail => 9,
        river => 8,
        stream => 12.5,
        water => 8,
        wood || built || field => 9,
        city => 6,
        town => 9,
        village => 11,
        suburb => 13,
        _ => 13.5,
      };

  /// Was jede Stufe behaelt.
  static Set<int> keep(PackStage s) => switch (s) {
        PackStage.area => const {1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 13, 14, 20, 21, 22, 23, 30, 31, 32, 33, 34},
        PackStage.state => const {1, 2, 3, 6, 7, 9, 12, 13, 20, 21, 22},
        PackStage.country => const {1, 2, 6, 7, 9, 20, 21},
        PackStage.coarse => const {1, 2, 7, 9, 20},
      };
}

/// Linie in Mercator-Koordinaten (0..1, x/y abwechselnd).
class PackLine {
  PackLine(this.kind, this.pts, this.box);
  final int kind;
  final Float32List pts;
  final (double, double, double, double) box;
}

class PackPoint {
  PackPoint(this.kind, this.x, this.y, this.rank, this.name);
  final int kind;
  final double x, y;
  final int rank;
  final String name;
}

class PackTile {
  PackTile(this.lines, this.points);
  final List<PackLine> lines;
  final List<PackPoint> points;
}

/// Ein Kartenpaket im Speicher; Kacheln werden erst beim Zeichnen gelesen.
class MapPack {
  MapPack._(this.bytes, this.stage, this.zoom, this.created, this.source, this.key, this.names, this.box, this._dir, this._data);

  final Uint8List bytes;
  final PackStage stage;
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

  int get tiles => _dir.length ~/ 4;
  int get size => bytes.length;

  String get name {
    final n = names[tr.lang.index];
    return normalCase ? n : n.toLowerCase();
  }

  /// Kachelnummer i: x, y beim Paket-Zoom.
  (int, int) tileAt(int i) => (_dir[i * 4], _dir[i * 4 + 1]);

  /// Kacheln im Ausschnitt (Mercator 0..1).
  Iterable<int> visible(double x0, double y0, double x1, double y1) sync* {
    final n = 1 << zoom;
    final tx0 = (x0 * n).floor(), tx1 = (x1 * n).floor(), ty0 = (y0 * n).floor(), ty1 = (y1 * n).floor();
    for (var i = 0; i < tiles; i++) {
      final x = _dir[i * 4], y = _dir[i * 4 + 1];
      if (x >= tx0 && x <= tx1 && y >= ty0 && y <= ty1) yield i;
    }
  }

  PackTile tile(int i) {
    final hit = _cache.remove(i);
    if (hit != null) return _cache[i] = hit;
    if (_cache.length > 600) _cache.remove(_cache.keys.first);
    final (x, y) = tileAt(i);
    final off = _data + _dir[i * 4 + 2], len = _dir[i * 4 + 3];
    return _cache[i] = decodeChunk(Uint8List.sublistView(bytes, off, off + len), zoom, x, y);
  }

  static MapPack parse(Uint8List b) {
    if (b.length < 12 || String.fromCharCodes(b.sublist(0, 4)) != 'OGK1') throw const FormatException('kein kartenpaket');
    final bd = ByteData.sublistView(b);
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
    final dir = Uint32List(n * 4);
    for (var i = 0; i < n * 4; i++) {
      dir[i] = bd.getUint32(p);
      p += 4;
    }
    if (n > 0) {
      final last = dir[(n - 1) * 4 + 2] + dir[(n - 1) * 4 + 3];
      if (p + last > b.length) throw const FormatException('kartenpaket unvollstaendig');
    }
    return MapPack._(b, stage, zoom, created, source, key, names, box, dir, p);
  }
}

/// Fertiges Paket aus umgewandelten Kacheln (x, y, Daten).
Uint8List writePack({
  required PackStage stage,
  int? zoom,
  String key = '',
  required DateTime created,
  required String source,
  required List<String> names,
  required (double, double, double, double) box,
  required List<(int, int, Uint8List)> chunks,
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

  out.add('OGK1'.codeUnits);
  out
    ..addByte(1)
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
  u32(chunks.length);
  var off = 0;
  for (final (x, y, d) in chunks) {
    u32(x);
    u32(y);
    u32(off);
    u32(d.length);
    off += d.length;
  }
  for (final (_, _, d) in chunks) {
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
};

int? _kindOf(String layer, MvtFeature f) {
  final c = f.str('class') ?? '';
  switch (layer) {
    case 'transportation':
      if (f.type != 2) return null;
      return switch (c) {
        'motorway' || 'trunk' => PK.motorway,
        'primary' => PK.primary,
        'secondary' || 'tertiary' => PK.secondary,
        'minor' || 'busway' => PK.minor,
        'path' || 'track' => PK.path,
        'rail' || 'transit' => PK.rail,
        _ => null,
      };
    case 'waterway':
      if (f.type != 2) return null;
      return c == 'river' || c == 'canal' ? PK.river : PK.stream;
    case 'water':
      if (f.type != 3 || c == 'ocean' || c == 'swimming_pool') return null;
      return PK.water;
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
        _ => null,
      };
    case 'place':
      if (f.type != 1) return null;
      return switch (c) {
        'city' => PK.city,
        'town' => PK.town,
        'village' => PK.village,
        'suburb' || 'quarter' || 'hamlet' || 'neighbourhood' => PK.suburb,
        _ => null,
      };
    case 'poi':
      if (f.type != 1) return null;
      return _poi[f.str('subclass')] ?? _poi[c];
  }
  return null;
}

const _layers = {'transportation', 'waterway', 'water', 'landcover', 'landuse', 'place', 'poi'};

/// Wandelt eine Vektorkachel in eine Paket-Kachel um (nur was die Stufe braucht).
Uint8List convertTile(Uint8List mvt, PackStage stage) {
  final keep = PK.keep(stage);
  final out = BytesBuilder(copy: false);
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
  for (final l in decodeMvt(mvt, only: _layers)) {
    final scale = 4096 / l.extent;
    for (final f in l.features) {
      final k = _kindOf(l.name, f);
      if (k == null || !keep.contains(k)) continue;
      if (PK.isLine(k)) {
        final area = PK.isArea(k);
        final parts = f.type == 3 && !area ? [for (final r in f.geometry) ..._dropEdges(r, l.extent)] : f.geometry;
        for (final part in parts) {
          // Flaechen werden nur als grobes Zeichenmuster gezeichnet: staerker vereinfachen
          if (area && _tiny(part, 160 / scale)) continue;
          final pts = area ? _simplifyRing(part, 24 / scale) : _simplify(part, 6 / scale);
          if (pts.length < (area ? 6 : 4)) continue;
          body.addByte(k);
          varint(pts.length ~/ 2);
          var px = 0, py = 0;
          for (var i = 0; i < pts.length; i += 2) {
            final x = (pts[i] * scale).round(), y = (pts[i + 1] * scale).round();
            varint(zz(x - px));
            varint(zz(y - py));
            px = x;
            py = y;
          }
          count++;
        }
      } else {
        if (f.geometry.isEmpty) continue;
        final g = f.geometry.first;
        final x = (g[0] * scale).round(), y = (g[1] * scale).round();
        if (x < 0 || y < 0 || x >= 4096 || y >= 4096) continue;
        // lateinische Schrift bevorzugt: die Kartenschrift kann nicht alle Schriften
        var name = f.str('name:latin') ?? f.str('name') ?? '';
        if (name.isEmpty && k < 30) continue;
        var e = utf8.encode(name);
        if (e.length > 60) {
          name = String.fromCharCodes(name.runes.take(30));
          e = utf8.encode(name);
        }
        body.addByte(k);
        varint(zz(x));
        varint(zz(y));
        body.addByte((f.number('rank') ?? 0).toInt().clamp(0, 255));
        body
          ..addByte(e.length)
          ..add(e);
        count++;
      }
    }
  }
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

/// Flaechenringe: Stuecke am Kachelrand weglassen (sonst entstehen Gitterlinien).
List<Int32List> _dropEdges(Int32List r, int ext) {
  int side(int x, int y) => x <= 0
      ? 1
      : x >= ext
          ? 2
          : y <= 0
              ? 3
              : y >= ext
                  ? 4
                  : 0;
  final out = <Int32List>[];
  var cur = <int>[];
  for (var i = 0; i + 3 < r.length; i += 2) {
    final a = side(r[i], r[i + 1]), b = side(r[i + 2], r[i + 3]);
    if (a != 0 && a == b) {
      if (cur.length >= 4) out.add(Int32List.fromList(cur));
      cur = [];
      continue;
    }
    if (cur.isEmpty) cur.addAll([r[i], r[i + 1]]);
    cur.addAll([r[i + 2], r[i + 3]]);
  }
  if (cur.length >= 4) out.add(Int32List.fromList(cur));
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

/// Paket-Kachel lesen und in Mercator umrechnen.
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
  final n = 1 << zoom;
  final k = 1 / (n * 4096);
  final ox = tx / n, oy = ty / n;
  final lines = <PackLine>[];
  final points = <PackPoint>[];
  if (b.isEmpty) return PackTile(lines, points);
  final count = varint();
  for (var i = 0; i < count; i++) {
    final kind = b[p++];
    if (PK.isLine(kind)) {
      final m = varint();
      final pts = Float32List(m * 2);
      var x = 0, y = 0;
      var x0 = 2.0, y0 = 2.0, x1 = -1.0, y1 = -1.0;
      for (var j = 0; j < m; j++) {
        x += zz(varint());
        y += zz(varint());
        final mx = ox + x * k, my = oy + y * k;
        pts[j * 2] = mx;
        pts[j * 2 + 1] = my;
        if (mx < x0) x0 = mx;
        if (mx > x1) x1 = mx;
        if (my < y0) y0 = my;
        if (my > y1) y1 = my;
      }
      lines.add(PackLine(kind, pts, (x0, y0, x1, y1)));
    } else {
      final x = zz(varint()), y = zz(varint());
      final rank = b[p++];
      final len = b[p++];
      final name = utf8.decode(b.sublist(p, p + len), allowMalformed: true);
      p += len;
      points.add(PackPoint(kind, ox + x * k, oy + y * k, rank, name));
    }
  }
  return PackTile(lines, points);
}
