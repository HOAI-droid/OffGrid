// Zeichnet die Karte: Meer und Laender (Grundkarte), darueber die geladenen
// Pakete mit Flaechen, Strassen, Haeusern, Namen und wichtigen Stellen.
// Flaechen sind Punktraster und ASCII-Zeichen, Strassen, Namen und Symbole
// liegen scharf darueber.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import 'basemap.dart';
import 'pack.dart';
import 'raster.dart';
import 'regions.dart';

/// Abstand der Welt in Pixeln bei Zoom 0 ist 256 * [dotPitch].
const dotPitch = 3.0;

/// Farben der Karte.
abstract final class MapColors {
  static const water = Color(0xFF3E7FA3), waterSign = Color(0xFF8CCBEA), seaSign = Color(0xFF6FB2D6), shore = Color(0xFF5A96B4);
  static const wood = Color(0xFF2E6B42), woodSign = Color(0xFF4F9A66), field = Color(0xFF2A5238);
  static const built = Color(0xFF3A4641), house = Color(0xFF56645D);
  static const motorway = Color(0xFFD6B260), primary = Color(0xFFE2E8E4), secondary = Color(0xFFBAC4BE), tertiary = Color(0xFF9EA8A2);
  static const minor = Color(0xFF4E5A54), service = Color(0xFF38423D), path = Color(0xFF5C7864), rail = Color(0xFF786E8C);
  static const border = Color(0xFF8C9691), state = Color(0xFF4A544F);
  static const place = Color(0xFFE8F0EB), street = Color(0xFFD6DEDA), river = Color(0xFF78B4D2);
  static const green = Color(0xFF8CD696), blue = Color(0xFF78B8DC), lilac = Color(0xFFBAAADE), plain = Color(0xFFCDD6D1);
}

/// Wichtige Stelle: Zeichen im Kasten, Farbe, ab welchem Zoom, Vorrang.
class PoiSign {
  const PoiSign(this.kind, this.sign, this.color, this.from, {this.named = true});
  final int kind;
  final String sign;
  final Color color;
  final double from;

  /// Name danebenschreiben, wenn Platz ist.
  final bool named;
}

/// Alle Symbole in der Reihenfolge ihrer Wichtigkeit (auch fuer die Legende).
const poiSigns = [
  PoiSign(PK.hospital, 'H', Og.red, 11.3),
  PoiSign(PK.station, 'B', MapColors.lilac, 11.3),
  PoiSign(PK.police, 'P', MapColors.blue, 12.3),
  PoiSign(PK.fire, 'F', Og.amber, 12.3),
  PoiSign(PK.pharmacy, '+', MapColors.green, 12.6),
  PoiSign(PK.drinkingWater, '~', MapColors.blue, 12.6, named: false),
  PoiSign(PK.shelter, '⌂', MapColors.plain, 12.6),
  PoiSign(PK.peak, '▲', MapColors.plain, 10.5),
  PoiSign(PK.camp, 'C', MapColors.plain, 12.6),
  PoiSign(PK.tram, 't', MapColors.lilac, 13.2),
  PoiSign(PK.supermarket, r'$', MapColors.plain, 13.2),
  PoiSign(PK.toilets, 'wc', MapColors.plain, 13.2, named: false),
  PoiSign(PK.fuel, 'T', MapColors.plain, 13.2),
  PoiSign(PK.school, 'S', MapColors.plain, 13.4),
  PoiSign(PK.doctor, 'Dr', MapColors.green, 13.6),
  PoiSign(PK.bakery, 'o', MapColors.plain, 13.8, named: false),
  PoiSign(PK.atm, '€', MapColors.plain, 13.8, named: false),
  PoiSign(PK.bus, 'b', MapColors.lilac, 13.8, named: false),
  PoiSign(PK.charging, 'z', MapColors.plain, 13.8, named: false),
];

final _signOf = {for (final (i, s) in poiSigns.indexed) s.kind: (i, s)};

/// Ein Ausschnitt der Karte bei festem Zoom.
class MapScene {
  MapScene({required this.base, required this.regions, required this.packs, required this.cx, required this.cy, required this.zoom, required this.size, this.keepFree = const [], this.dpr = 3});

  final BaseMap? base;
  final Regions? regions;
  final List<MapPack> packs;
  final double cx, cy, zoom;
  final Size size;

  /// Bildpunkte je Einheit: danach richtet sich das Raster.
  final double dpr;

  /// Hier stehen Marker: keine Namen darunter.
  final List<Rect> keepFree;

  late final double w = 256 * math.pow(2, zoom) * dotPitch;
  late final double ox = size.width / 2 - cx * w, oy = size.height / 2 - cy * w;
  late final double x0 = -ox / w, x1 = (size.width - ox) / w, y0 = -oy / w, y1 = (size.height - oy) / w;
  late final Rect view = Offset.zero & size;

  final _levels = <_Level>[];

  void paint(Canvas canvas) {
    canvas.clipRect(view);
    _findTiles();
    _land(canvas);
    for (final l in _levels) {
      _pack(canvas, l);
    }
    _borders(canvas);
    _labels(canvas);
  }

  // ---------------------------------------------------------------- kacheln

  /// Ab welchem Zoom die genauen Kacheln einer Stufe gezeichnet werden
  /// (vorher waeren es zu viele auf einmal).
  static double _mainFrom(MapPack p) =>
      p.zoom - (p.levels.length < 2 && p.stage != PackStage.coarse ? 4 : switch (p.stage) { PackStage.area => 2.2, PackStage.state => 2.8, _ => 3.5 });

  void _findTiles() {
    // grob zuerst, damit genauere Pakete darueber liegen
    for (final p in packs.reversed) {
      final z = p.levels.reversed.where((z) => zoom >= (z == p.zoom ? _mainFrom(p) : z - 3.2)).firstOrNull;
      if (z == null) continue;
      final v = p.visible(z, x0, y0, x1, y1);
      if (v.isNotEmpty) _levels.add(_Level(p, z, v));
    }
    _levels.sort((a, b) => a.zoom.compareTo(b.zoom));
    for (var i = 0; i < _levels.length; i++) {
      final l = _levels[i], above = _levels.sublist(i + 1);
      for (final n in l.found) {
        final (z, x, y) = l.pack.tileAt(n);
        // ganz von einem genaueren Paket verdeckt: gar nicht erst lesen
        if (above.any((a) => a.zoom - z <= 2 && _coversAll(a, z, x, y))) continue;
        l.tiles.add(l.pack.tile(n));
      }
    }
  }

  static bool _coversAll(_Level a, int z, int x, int y) {
    final d = 1 << (a.zoom - z);
    for (var i = 0; i < d; i++) {
      for (var j = 0; j < d; j++) {
        if (!a.pack.has(a.zoom, x * d + i, y * d + j)) return false;
      }
    }
    return true;
  }

  /// Liegt der Ort unter einem genaueren Paket als [l]?
  bool _hidden(_Level l, double x, double y) {
    for (var i = _levels.length - 1; i >= 0 && _levels[i] != l; i--) {
      final z = _levels[i].zoom, n = 1 << z;
      if (_levels[i].pack.has(z, (x * n).floor(), (y * n).floor())) return true;
    }
    return false;
  }

  // -------------------------------------------------------------- grundkarte

  static final _landPaths = Expando<Path>();

  void _raster(Canvas canvas, MapPattern p, Color color, void Function(Canvas c) shape) => MapRaster.fill(canvas, view, p, color, shape, origin: Offset(ox, oy), dpr: dpr);

  void _land(Canvas canvas) {
    canvas.drawRect(view, Paint()..color = Og.bg);
    // nah dran ist die Grundkarte zu ungenau fuer eine Meeresflaeche
    final sea = 1 - ((zoom - 8.5) / 1).clamp(0.0, 1.0);
    if (regions != null && sea > 0) {
      _raster(canvas, MapPattern.sea, MapColors.water.o(sea), _sea);
      _raster(canvas, MapPattern.seaSigns, MapColors.seaSign.o(sea), _sea);
    }
    _baseLines(canvas, LayerKind.lake, 3, MapColors.shore.o(.7), 1);
    _baseLines(canvas, LayerKind.river, 3.5, MapColors.shore.o(.6), 1);
    _baseLines(canvas, LayerKind.coast, 0, MapColors.shore, 1.2);
  }

  /// Alles, was kein Land ist, und die grossen Seen.
  void _sea(Canvas c) {
    c
      ..drawRect(view.inflate(60), Paint())
      ..save()
      ..translate(ox, oy)
      ..scale(w);
    for (final r in regions!.countries) {
      final (s, west, n, e) = r.box;
      if (mercX(e) < x0 || mercX(west) > x1 || mercY(s) < y0 || mercY(n) > y1) continue;
      final path = _landPaths[r] ??= () {
        final p = Path()..fillType = PathFillType.evenOdd;
        for (final ring in r.rings) {
          for (var i = 0; i + 1 < ring.length; i += 2) {
            final x = mercX(ring[i + 1]), y = mercY(ring[i]);
            i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
          }
          p.close();
        }
        return p;
      }();
      c
        ..drawPath(path, Paint()..blendMode = BlendMode.clear)
        // Fugen zwischen Nachbarlaendern schliessen
        ..drawPath(
            path,
            Paint()
              ..blendMode = BlendMode.clear
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7 / w);
    }
    c.restore();
    if (zoom >= 3) c.drawPath(_basePath(LayerKind.lake, 0, whole: true), Paint());
  }

  void _borders(Canvas canvas) {
    // die Pakete haben genauere Grenzen; die Grundkarte nur, wo sie fehlen
    if (zoom < 9) {
      _baseLines(canvas, LayerKind.state, 3.6, MapColors.state.o(.8), .9, dash: 4);
      _baseLines(canvas, LayerKind.border, 0, MapColors.border, 1.2);
    }
  }

  void _baseLines(Canvas canvas, LayerKind kind, double from, Color color, double width, {double dash = 0}) {
    if (zoom < from) return;
    canvas.drawPath(
        _basePath(kind, dash),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeJoin = StrokeJoin.round
          ..color = color);
  }

  Path _basePath(LayerKind kind, double dash, {bool whole = false}) {
    final path = Path();
    for (final layer in base?.layers ?? const <MapLayer>[]) {
      if (layer.kind != kind) continue;
      final bx = layer.boxes;
      for (var i = 0; i < layer.lines.length; i++) {
        if (bx[i * 4 + 2] < x0 || bx[i * 4] > x1 || bx[i * 4 + 3] < y0 || bx[i * 4 + 1] > y1) continue;
        _stroke(path, layer.lines[i], w, ox, oy, view.inflate(20), dash, dash, whole: whole);
      }
    }
    return path;
  }

  // ----------------------------------------------------------------- pakete

  static final _tilePaths = Expando<Map<int, Path>>();

  /// Alle Linien einer Art in Kachel-Einheiten, einmal gebaut.
  static Map<int, Path> _pathsOf(PackTile t) => _tilePaths[t] ??= () {
        final out = <int, Path>{};
        for (final l in t.lines) {
          final p = out[l.kind] ??= Path(), pts = l.pts;
          p.moveTo(pts[0], pts[1]);
          for (var i = 2; i + 1 < pts.length; i += 2) {
            p.lineTo(pts[i], pts[i + 1]);
          }
        }
        return out;
      }();

  void _pack(Canvas canvas, _Level l) {
    final n = (1 << l.zoom).toDouble(), px = w / n, s = px / 4096;
    void each(void Function(PackTile t, Map<int, Path> paths) f) {
      for (final t in l.tiles) {
        canvas
          ..save()
          ..translate(t.x * px + ox, t.y * px + oy)
          ..scale(s);
        f(t, _pathsOf(t));
        canvas.restore();
      }
    }

    // Flaeche einer Art, ohne die Arten in [but], die darueber liegen
    void area(int kind, List<(MapPattern, Color)> looks, {double from = 0, List<int> but = const [], double grow = 0}) {
      if (zoom < from || !l.tiles.any((t) => _pathsOf(t).containsKey(kind))) return;
      for (final (p, color) in looks) {
        _raster(canvas, p, color, (c) {
          for (final (k, mode) in [(kind, BlendMode.srcOver), for (final k in but) (k, BlendMode.clear)]) {
            for (final t in l.tiles) {
              final path = _pathsOf(t)[k];
              if (path == null) continue;
              c
                ..save()
                ..translate(t.x * px + ox, t.y * px + oy)
                ..scale(s)
                ..drawPath(path, Paint()..blendMode = mode);
              if (grow > 0 && k == kind) {
                c.drawPath(
                    path,
                    Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = grow / s);
              }
              c.restore();
            }
          }
        });
      }
    }

    void line(int kind, double width, Color c, {double from = 0}) {
      if (zoom < from) return;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width / s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = c;
      each((_, m) {
        if (m[kind] case final path?) canvas.drawPath(path, p);
      });
    }

    void dashed(int kind, double width, Color c, double dash, double gap, {double from = 0}) {
      if (zoom < from) return;
      final path = Path();
      for (final t in l.tiles) {
        for (final x in t.lines) {
          if (x.kind == kind) _stroke(path, x.pts, s, t.x * px + ox, t.y * px + oy, view.inflate(8), dash, gap);
        }
      }
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = c);
    }

    // Untergrund deckt groebere Karten ab
    final ground = Paint()..color = Og.bg;
    for (final t in l.tiles) {
      canvas.drawRect(Rect.fromLTWH(t.x * px + ox, t.y * px + oy, px, px).inflate(.6), ground);
    }
    final houses = l.zoom >= 14 && zoom >= 12.6;
    area(PK.field, const [(MapPattern.fieldSigns, MapColors.field)], from: 11, but: [PK.wood, PK.waterArea, if (houses) PK.building]);
    if (!houses) area(PK.built, const [(MapPattern.built, MapColors.built)], from: 8, but: const [PK.wood, PK.waterArea]);
    area(PK.wood, const [(MapPattern.wood, MapColors.wood), (MapPattern.woodSigns, MapColors.woodSign)], from: 4, but: [PK.waterArea, if (houses) PK.building]);
    // von weitem wie das Meer der Grundkarte, sonst saehe man den Rand des Pakets
    area(PK.waterArea, zoom < 9.5 ? const [(MapPattern.sea, MapColors.water), (MapPattern.seaSigns, MapColors.seaSign)] : const [(MapPattern.water, MapColors.water), (MapPattern.waterSigns, MapColors.waterSign)]);
    line(PK.water, 1, MapColors.shore.o(zoom < 11 ? .6 : 1));
    if (houses) area(PK.building, const [(MapPattern.house, MapColors.house)], grow: 1.5);
    line(PK.stream, .9, MapColors.shore.o(.55), from: 11.5);
    line(PK.river, zoom < 9 ? 1 : 1.5, MapColors.shore.o(.8), from: 4.5);
    dashed(PK.path, 1, MapColors.path, 3, 3, from: 12.4);

    // Strassen: dunkler Rand, farbiger Strich, bei breiten ein dunkler Kern
    final widths = {for (final k in _roads) k: _roadWidth(k, zoom)};
    if (zoom >= 11) {
      for (final k in _roads) {
        if (zoom >= _roadFrom[k]!) line(k, widths[k]! + 2.2, Og.bg);
      }
    }
    dashed(PK.rail, 1.2, MapColors.rail, 6, 3, from: 8.5);
    for (final k in _roads) {
      line(k, widths[k]!, _roadColor(k), from: _roadFrom[k]!);
    }
    for (final k in _roads) {
      final core = widths[k]! - 2.2;
      if (core > 1) line(k, core, _coreColor(k), from: _roadFrom[k]!);
    }
    // Punktreihe in der Mitte der grossen Strassen
    if (zoom >= 13.4) {
      for (final k in const [PK.secondary, PK.primary, PK.motorway]) {
        dashed(k, 1.8, _roadColor(k).o(.8), 1.8, 6);
      }
    }
    dashed(PK.stateBorder, 1, MapColors.state, 5, 4, from: 7);
    line(PK.border, 1.3, MapColors.border);
  }

  /// Unwichtige zuerst, damit wichtige darueber liegen.
  static const _roads = [PK.service, PK.minor, PK.tertiary, PK.secondary, PK.primary, PK.motorway];
  static const _roadFrom = {PK.motorway: 4.0, PK.primary: 5.5, PK.secondary: 7.8, PK.tertiary: 9.2, PK.minor: 10.6, PK.service: 13.0};

  static double _roadWidth(int k, double zoom) {
    final full = const {PK.motorway: 9.0, PK.primary: 8.0, PK.secondary: 6.5, PK.tertiary: 5.5, PK.minor: 4.0, PK.service: 2.2}[k]!;
    if (zoom >= 12.6) return full * math.pow(2, zoom - 13.5).clamp(.55, 1.7);
    final far = const {PK.motorway: 1.5, PK.primary: 1.0, PK.secondary: .8, PK.tertiary: .7, PK.minor: .5, PK.service: .5}[k]!;
    final t = ((zoom - 8) / 4.6).clamp(0.0, 1.0);
    return far + (full * .55 - far) * t * t;
  }

  static Color _roadColor(int k) => switch (k) {
        PK.motorway => MapColors.motorway,
        PK.primary => MapColors.primary,
        PK.secondary => MapColors.secondary,
        PK.tertiary => MapColors.tertiary,
        PK.minor => MapColors.minor,
        _ => MapColors.service,
      };

  static Color _coreColor(int k) => switch (k) {
        PK.motorway => const Color(0xFF342E1C),
        PK.primary || PK.secondary => const Color(0xFF2C3530),
        PK.tertiary => const Color(0xFF222A26),
        _ => const Color(0xFF181F1C),
      };

  // ------------------------------------------------------------------ namen

  late final _taken = [...keepFree];

  bool _free(Rect r) => r.left > 2 && r.top > 2 && r.right < size.width - 2 && r.bottom < size.height - 2 && !_taken.any((t) => t.overlaps(r));

  Offset _at(double x, double y) => Offset(x * w + ox, y * w + oy);

  void _labels(Canvas canvas) {
    final later = <void Function()>[];
    final named = <String>{};
    _places(canvas, later, named);
    _pois(canvas, later);
    _streets(canvas);
    for (final f in later) {
      f();
    }
  }

  void _places(Canvas canvas, List<void Function()> later, Set<String> named) {
    void put(Offset o, String name, int kind) {
      if (!view.contains(o) || named.contains(name.toLowerCase())) return;
      final far = zoom < 9;
      final big = kind == PK.city || (kind == PK.town && zoom >= 9) || (kind == PK.suburb && zoom >= 12.6);
      final water = kind == PK.waterName;
      final t = _text(kind == PK.suburb ? name.toUpperCase() : name, big && !far ? 15 : 13, water ? MapColors.river : MapColors.place, bold: big && !water);
      // von weitem ein Punkt am Ort mit dem Namen daneben, nah dran der Name mittig
      final dot = zoom < 11 && !water;
      final r = dot ? Rect.fromLTWH(o.dx - 3, o.dy - t.height / 2, t.width + 12, t.height) : Rect.fromCenter(center: o, width: t.width + 8, height: t.height);
      if (!_free(r)) return;
      _taken.add(r);
      named.add(name.toLowerCase());
      later.add(() {
        if (dot) canvas.drawCircle(o, 1.8, Paint()..color = MapColors.place);
        t.paint(canvas, dot ? Offset(o.dx + 6, r.top) : Offset(o.dx - t.width / 2, r.top));
      });
    }

    final all = <(int, int, PackPoint)>[];
    for (final l in _levels) {
      for (final t in l.tiles) {
        for (final p in t.points) {
          if (p.kind >= 30 || p.rank >= 100 && zoom < 14) continue;
          final from = switch (p.kind) { PK.city => 4.0, PK.town => 8.2, PK.village => 10.2, PK.suburb => 12.0, _ => 11.0 };
          if (zoom < from || _hidden(l, p.x, p.y)) continue;
          all.add((p.kind, p.rank, p));
        }
      }
    }
    all.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    for (final (k, _, p) in all) {
      put(_at(p.x, p.y), p.name, k);
    }
    // Grundkarte, wo kein Paket liegt
    var n = 0;
    for (final p in base?.places ?? const <Place>[]) {
      if (p.minZoom > zoom + 1.6 || n > 60) break;
      if (p.x < x0 || p.x > x1 || p.y < y0 || p.y > y1) continue;
      if (zoom >= 5 && _levels.any((l) => l.pack.has(l.zoom, (p.x * (1 << l.zoom)).floor(), (p.y * (1 << l.zoom)).floor()))) continue;
      put(_at(p.x, p.y), p.title, PK.city);
      n++;
    }
  }

  void _pois(Canvas canvas, List<void Function()> later) {
    final all = <(int, int, PackPoint, PoiSign)>[];
    for (final l in _levels) {
      for (final t in l.tiles) {
        for (final p in t.points) {
          final s = _signOf[p.kind];
          if (s == null || zoom < s.$2.from || p.x < x0 || p.x > x1 || p.y < y0 || p.y > y1 || _hidden(l, p.x, p.y)) continue;
          all.add((s.$1, p.rank, p, s.$2));
        }
      }
    }
    all.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    final put = <(int, Offset)>[];
    for (final (_, _, p, s) in all) {
      final o = _at(p.x, p.y);
      final t = _text(s.sign, 13, s.color, bold: true, halo: false);
      final r = Rect.fromCenter(center: o, width: t.width + 8, height: 18);
      if (!_free(r) || put.any((a) => a.$1 == s.kind && (a.$2 - o).distance < 46)) continue;
      _taken.add(r);
      put.add((s.kind, o));
      _Text? label;
      if (s.named && p.name.isNotEmpty && zoom >= s.from + (s.kind == PK.peak ? 0 : .5)) {
        final n = p.name.length > 22 ? '${p.name.substring(0, 21)}…' : p.name;
        final x = _text(n, 12, s.color);
        final b = Rect.fromLTWH(r.right + 2, o.dy - 7.5, x.width + 3, 15);
        if (_free(b)) {
          _taken.add(b);
          label = x;
        }
      }
      later.add(() {
        canvas
          ..drawRect(r, Paint()..color = Og.bg)
          ..drawRect(
              r,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1
                ..color = Color.lerp(Og.bg, s.color, .6)!);
        t.paint(canvas, Offset(o.dx - t.width / 2, o.dy - t.height / 2));
        label?.paint(canvas, Offset(r.right + 3, o.dy - label.height / 2));
      });
    }
  }

  void _streets(Canvas canvas) {
    final all = <(int, double, PackName, Offset, double)>[];
    for (final l in _levels) {
      final n = (1 << l.zoom).toDouble(), px = w / n, s = px / 4096;
      for (final t in l.tiles) {
        final o = Offset(t.x * px + ox, t.y * px + oy);
        if (!view.overlaps(Rect.fromLTWH(o.dx, o.dy, px, px))) continue;
        for (final m in t.names) {
          final rank = switch (m.cls) { PK.motorway => 0, PK.primary => 1, PK.secondary => 2, PK.river => 3, PK.tertiary => 4, _ => 5 };
          final from = m.ref ? (m.cls == PK.motorway ? 6.5 : 9.5) : const [11.5, 11.5, 12.0, 11.0, 12.4, 13.0][rank];
          if (zoom < from) continue;
          final mx = (t.x + m.pts[0] / 4096) / n, my = (t.y + m.pts[1] / 4096) / n;
          if (_hidden(l, mx, my)) continue;
          var len = 0.0;
          for (var i = 2; i + 1 < m.pts.length; i += 2) {
            final dx = m.pts[i] - m.pts[i - 2], dy = m.pts[i + 1] - m.pts[i - 1];
            len += math.sqrt(dx * dx + dy * dy);
          }
          all.add((m.ref ? -1 : rank, len * s, m, o, s));
        }
      }
    }
    all.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : b.$2.compareTo(a.$2));
    final seen = <String, List<Offset>>{};
    for (final (_, len, m, o, s) in all) {
      if (m.ref) {
        final c = Offset(m.pts[0] * s + o.dx, m.pts[1] * s + o.dy);
        final col = m.cls == PK.motorway ? MapColors.motorway : MapColors.secondary;
        final t = _text(m.name.replaceAll(' ', ''), 11, col, bold: true, halo: false);
        final r = Rect.fromCenter(center: c, width: t.width + 7, height: 14);
        if (!_free(r) || (seen[m.name] ?? const []).any((p) => (p - c).distance < 170)) continue;
        _taken.add(r);
        (seen[m.name] ??= []).add(c);
        canvas
          ..drawRect(r, Paint()..color = Og.bg)
          ..drawRect(
              r,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1
                ..color = col.o(.7));
        t.paint(canvas, Offset(c.dx - t.width / 2, c.dy - t.height / 2));
        continue;
      }
      final t = _text(m.name, 12, m.cls == PK.river ? MapColors.river : MapColors.street);
      if (len < t.width * 1.05) continue;
      final p = _spot(m, o, s, len, t.width, seen[m.name] ?? const []);
      if (p == null) continue;
      (seen[m.name] ??= []).add(p.$1);
      canvas
        ..save()
        ..translate(p.$1.dx, p.$1.dy)
        ..rotate(p.$2);
      t.paint(canvas, Offset(-t.width / 2, -t.height / 2));
      canvas.restore();
    }
  }

  /// Fast gerades, freies Stueck der Strasse fuer einen Namen: Mitte und Winkel.
  (Offset, double)? _spot(PackName m, Offset o, double s, double len, double tw, List<Offset> same) {
    final pts = m.pts;
    final acc = <double>[0];
    for (var i = 2; i + 1 < pts.length; i += 2) {
      final dx = (pts[i] - pts[i - 2]) * s, dy = (pts[i + 1] - pts[i - 1]) * s;
      acc.add(acc.last + math.sqrt(dx * dx + dy * dy));
    }
    Offset at(double q, int from) {
      var i = from;
      while (i + 2 < acc.length && acc[i + 1] < q) {
        i++;
      }
      final d = acc[i + 1] - acc[i], u = d == 0 ? 0.0 : ((q - acc[i]) / d).clamp(0.0, 1.0);
      return Offset((pts[i * 2] + (pts[i * 2 + 2] - pts[i * 2]) * u) * s + o.dx, (pts[i * 2 + 1] + (pts[i * 2 + 3] - pts[i * 2 + 1]) * u) * s + o.dy);
    }

    var i = 0;
    for (var q = 0.0; q + tw <= len; q += 18) {
      while (i + 2 < acc.length && acc[i + 1] < q) {
        i++;
      }
      final a = at(q, i);
      if (!view.contains(a)) continue;
      final b = at(q + tw, i);
      if (!view.contains(b) || (b - a).distance < tw * .985) continue;
      final mid = at(q + tw / 2, i);
      if (same.any((p) => (p - mid).distance < 260)) continue;
      final steps = (tw / 12).ceil();
      final boxes = [for (var k = 0; k <= steps; k++) Rect.fromCenter(center: Offset.lerp(a, b, k / steps)!, width: 13, height: 13)];
      if (!boxes.every(_free)) continue;
      _taken.addAll(boxes);
      var ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
      if (ang > math.pi / 2) ang -= math.pi;
      if (ang < -math.pi / 2) ang += math.pi;
      return (mid, ang);
    }
    return null;
  }

  static final _texts = <(String, double, Color, bool, bool), _Text>{};

  static _Text _text(String t, double px, Color c, {bool bold = false, bool halo = true}) {
    final k = (t, px, c, bold, halo);
    final hit = _texts.remove(k);
    if (hit != null) return _texts[k] = hit;
    if (_texts.length > 900) _texts.remove(_texts.keys.first)!.dispose();
    return _texts[k] = _Text(t, px, c, bold, halo);
  }

  /// Linienzug (gestrichelt, wenn [dash] > 0) an [out] anhaengen, nur was in [view] liegt.
  static void _stroke(Path out, Float32List pts, double s, double ox, double oy, Rect view, double dash, double gap, {bool whole = false}) {
    var x0 = pts[0] * s + ox, y0 = pts[1] * s + oy, pos = 0.0;
    var pen = false;
    for (var j = 2; j + 1 < pts.length; j += 2) {
      final x1 = pts[j] * s + ox, y1 = pts[j + 1] * s + oy;
      final dx = x1 - x0, dy = y1 - y0, len = math.sqrt(dx * dx + dy * dy);
      final seen = whole ||
          !((x0 < view.left && x1 < view.left) || (x0 > view.right && x1 > view.right) || (y0 < view.top && y1 < view.top) || (y0 > view.bottom && y1 > view.bottom));
      if (len > 0 && seen) {
        if (dash == 0 || len > 4000) {
          if (!pen) out.moveTo(x0, y0);
          out.lineTo(x1, y1);
          pen = true;
        } else {
          final ux = dx / len, uy = dy / len, cyc = dash + gap;
          for (var a = -(pos % cyc); a < len; a += cyc) {
            final f = math.max(0.0, a), e = math.min(len, a + dash);
            if (e > f) {
              out
                ..moveTo(x0 + ux * f, y0 + uy * f)
                ..lineTo(x0 + ux * e, y0 + uy * e);
            }
          }
        }
      } else {
        pen = false;
      }
      pos += len;
      x0 = x1;
      y0 = y1;
    }
  }
}

class _Level {
  _Level(this.pack, this.zoom, this.found);
  final MapPack pack;
  final int zoom;
  final List<int> found;
  final tiles = <PackTile>[];
}

/// Text mit dunklem Saum, damit er auf jeder Flaeche lesbar ist.
class _Text {
  _Text(String t, double px, Color c, bool bold, bool halo) : _ink = _lay(t, _style(px, c, bold)) {
    if (halo) {
      _halo = _lay(
          t,
          _style(px, null, bold).copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 4
                ..strokeJoin = StrokeJoin.round
                ..color = Og.bg));
    }
  }
  final TextPainter _ink;
  TextPainter? _halo;

  double get width => _ink.width;
  double get height => _ink.height;

  void paint(Canvas canvas, Offset o) {
    _halo?.paint(canvas, o);
    _ink.paint(canvas, o);
  }

  void dispose() {
    _ink.dispose();
    _halo?.dispose();
  }

  static TextStyle _style(double px, Color? c, bool bold) => TextStyle(fontFamily: Og.font, fontFamilyFallback: const ['monospace'], fontSize: px, height: 1.2, color: c, fontWeight: bold ? FontWeight.w700 : FontWeight.w400);

  static TextPainter _lay(String t, TextStyle s) => TextPainter(text: TextSpan(text: t, style: s), textDirection: TextDirection.ltr)..layout();
}
