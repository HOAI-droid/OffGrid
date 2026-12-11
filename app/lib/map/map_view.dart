// Zoombare Offline-Karte im Punkt-Raster-Stil (wie Braille, 2x4 Punkte je
// Zeichen), gezeichnet mit Canvas, damit es auf jedem Geraet gleich aussieht.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../l10n/strings.dart' show normalCase;
import 'basemap.dart';
import 'pack.dart';

enum MarkerKind { me, contact, meet, sos, point }

class MapMarker {
  const MapMarker({
    required this.lat,
    required this.lon,
    required this.kind,
    required this.label,
    this.id = '',
    this.sym,
    this.color,
    this.fade = 1,
    this.areaM = 0,
  });
  final double lat, lon;
  final MarkerKind kind;
  final String label;

  /// Lagekarte: eigenes Zeichen und eigene Farbe.
  final String? sym;
  final Color? color;

  /// 1 = frisch und bestaetigt, kleiner = verblasst (alt oder bestritten).
  final double fade;

  /// > 0: Gefahrenflaeche mit diesem Radius in Metern, gerastert gezeichnet.
  final double areaM;

  /// frei waehlbar, z. B. Kontakt-Index oder Nachrichten-ID
  final String id;

  double get x => mercX(lon);
  double get y => mercY(lat);

  String get symbol => switch (kind) {
        MarkerKind.me => '@',
        MarkerKind.contact => label.isEmpty ? '?' : label[0],
        MarkerKind.meet => '>>',
        MarkerKind.sos => '!!',
        MarkerKind.point => sym ?? '*',
      };
}

const minZoom = 1.0, maxZoom = 15.0;

/// Abstand zweier Punkte des Rasters in logischen Pixeln.
const dotPitch = 3.0;

/// Groesse der Welt in Rasterpunkten bei [zoom].
double worldDots(double zoom) => 256 * math.pow(2, zoom).toDouble();

/// Meter pro Rasterpunkt am Breitengrad.
double metersPerDot(double lat, double zoom) => 40075016 * math.cos(lat * math.pi / 180) / worldDots(zoom);

class MapPainter extends CustomPainter {
  MapPainter({
    required this.base,
    required this.cx,
    required this.cy,
    required this.zoom,
    required this.markers,
    required this.accent,
    required this.frame,
    this.selected,
    this.packs = const [],
  });

  final BaseMap? base;

  /// Geladene Kartenpakete (Strassen, Wege, Orte).
  final List<MapPack> packs;
  final double cx, cy, zoom;
  final List<MapMarker> markers;
  final Color accent;
  final int frame;
  final MapMarker? selected;

  static const _river = Color(0xFF5FD7FF);
  static const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

  /// Bildschirmposition eines Mercator-Punkts.
  static Offset toScreen(double x, double y, double cx, double cy, double zoom, Size size) {
    final w = worldDots(zoom) * dotPitch;
    return Offset((x - cx) * w + size.width / 2, (y - cy) * w + size.height / 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final gw = (size.width / dotPitch).floor(), gh = (size.height / dotPitch).floor();
    final wd = worldDots(zoom);
    final ox = gw / 2 - cx * wd, oy = gh / 2 - cy * wd;
    final grid = Uint8List(gw * gh);
    final vx0 = cx - gw / 2 / wd, vx1 = cx + gw / 2 / wd, vy0 = cy - gh / 2 / wd, vy1 = cy + gh / 2 / wd;

    // feines Hintergrundraster: Laengen- und Breitengrade alle 10° bzw. 1°
    final step = zoom < 4 ? 10.0 : zoom < 7 ? 1.0 : 0.1;
    final graticule = <double>[];
    for (var lon = (lonOf(vx0) / step).floor() * step; lon <= lonOf(vx1); lon += step) {
      final gx = (mercX(lon) * wd + ox).round();
      for (var gy = 0; gy < gh; gy += 3) {
        graticule.addAll([(gx + .5) * dotPitch, (gy + .5) * dotPitch]);
      }
    }
    for (var lat = (latOf(vy1) / step).floor() * step; lat <= latOf(vy0); lat += step) {
      final gy = (mercY(lat) * wd + oy).round();
      for (var gx = 0; gx < gw; gx += 3) {
        graticule.addAll([(gx + .5) * dotPitch, (gy + .5) * dotPitch]);
      }
    }
    _dots(canvas, graticule, 1, Og.line.o(.5));

    final b = base;
    if (b != null) {
      for (final layer in b.layers) {
        final show = switch (layer.kind) {
          LayerKind.coast || LayerKind.border => true,
          LayerKind.lake => zoom >= 2.5,
          LayerKind.state => zoom >= 3.5,
          LayerKind.river => zoom >= 3.5,
        };
        if (!show) continue;
        final code = layer.kind.index + 1;
        for (var i = 0; i < layer.lines.length; i++) {
          final bx = layer.boxes;
          if (bx[i * 4 + 2] < vx0 || bx[i * 4] > vx1 || bx[i * 4 + 3] < vy0 || bx[i * 4 + 1] > vy1) continue;
          final pts = layer.lines[i];
          var px = (pts[0] * wd + ox).round(), py = (pts[1] * wd + oy).round();
          for (var j = 2; j < pts.length; j += 2) {
            final qx = (pts[j] * wd + ox).round(), qy = (pts[j + 1] * wd + oy).round();
            if (!((px < 0 && qx < 0) || (py < 0 && qy < 0) || (px >= gw && qx >= gw) || (py >= gh && qy >= gh))) {
              _line(grid, gw, gh, px, py, qx, qy, code);
            }
            px = qx;
            py = qy;
          }
        }
      }
    }
    // Kartenpakete: Strassen, Wege, Bahn, Wasser
    var osm = false;
    final packPts = <PackPoint>[];
    for (final pk in packs) {
      if (zoom < _packMin(pk.stage)) continue;
      for (final i in pk.visible(vx0, vy0, vx1, vy1)) {
        final t = pk.tile(i);
        osm = true;
        for (final l in t.lines) {
          if (zoom < PK.minZoom(l.kind)) continue;
          final (bx0, by0, bx1, by1) = l.box;
          if (bx1 < vx0 || bx0 > vx1 || by1 < vy0 || by0 > vy1) continue;
          final code = _code(l.kind);
          final pts = l.pts;
          var px = (pts[0] * wd + ox).round(), py = (pts[1] * wd + oy).round();
          for (var j = 2; j < pts.length; j += 2) {
            final qx = (pts[j] * wd + ox).round(), qy = (pts[j + 1] * wd + oy).round();
            if (!((px < 0 && qx < 0) || (py < 0 && qy < 0) || (px >= gw && qx >= gw) || (py >= gh && qy >= gh))) {
              _line(grid, gw, gh, px, py, qx, qy, code, dash: l.kind == PK.path);
            }
            px = qx;
            py = qy;
          }
        }
        for (final q in t.points) {
          if (zoom >= PK.minZoom(q.kind) && q.x >= vx0 && q.x <= vx1 && q.y >= vy0 && q.y <= vy1) packPts.add(q);
        }
      }
    }
    final buckets = List.generate(_codes, (_) => <double>[]);
    for (var i = 0; i < grid.length; i++) {
      final c = grid[i];
      if (c == 0) continue;
      buckets[c - 1]
        ..add((i % gw + .5) * dotPitch)
        ..add((i ~/ gw + .5) * dotPitch);
    }
    for (var k = 0; k < _codes; k++) {
      final pts = buckets[k];
      if (pts.isEmpty) continue;
      final color = switch (k + 1) {
        1 => accent.o(.9),
        2 => accent.o(.55),
        3 => accent.o(.28),
        4 => _river.o(.5),
        5 => _river.o(.32),
        6 => Og.amber.o(.85),
        7 => accent.o(.75),
        8 => accent.o(.5),
        9 => Og.mid.o(.55),
        10 => Og.text.o(.4),
        11 => Og.mid.o(.45),
        _ => _river.o(.45),
      };
      _dots(canvas, pts, dotPitch * (k + 1 == 11 ? .5 : .62), color);
    }

    // Gefahrenflaechen: geordnetes Raster (Bayer 4x4), innen dichter
    for (final m in markers) {
      if (m.areaM <= 0) continue;
      final o = toScreen(m.x, m.y, cx, cy, zoom, size);
      final r = m.areaM / metersPerDot(latOf(m.y), zoom) * dotPitch;
      if (r < dotPitch * 2) continue;
      final pts = <double>[];
      final gx0 = ((o.dx - r) / dotPitch).floor().clamp(0, gw), gx1 = ((o.dx + r) / dotPitch).ceil().clamp(0, gw);
      final gy0 = ((o.dy - r) / dotPitch).floor().clamp(0, gh), gy1 = ((o.dy + r) / dotPitch).ceil().clamp(0, gh);
      for (var gy = gy0; gy < gy1; gy++) {
        for (var gx = gx0; gx < gx1; gx++) {
          final px = (gx + .5) * dotPitch, py = (gy + .5) * dotPitch;
          final d = math.sqrt((px - o.dx) * (px - o.dx) + (py - o.dy) * (py - o.dy)) / r;
          if (d >= 1) continue;
          final density = .12 + .55 * (1 - d);
          if ((_bayer[(gy & 3) * 4 + (gx & 3)] + .5) / 16 < density) pts..add(px)..add(py);
        }
      }
      _dots(canvas, pts, dotPitch * .55, (m.color ?? Og.red).o(.6 * m.fade));
    }

    // Marker zuerst einplanen, damit Ortsnamen ausweichen
    // nahe Marker zusammenfassen: wichtigster zuerst (sos, ich, treffpunkt, kontakt)
    final taken = <Rect>[];
    final placed = <(MapMarker, Offset, int)>[];
    const prio = {MarkerKind.sos: 0, MarkerKind.me: 1, MarkerKind.meet: 2, MarkerKind.contact: 3, MarkerKind.point: 4};
    final order = [...markers]..sort((a, b) => prio[a.kind]!.compareTo(prio[b.kind]!));
    for (final m in order) {
      final o = toScreen(m.x, m.y, cx, cy, zoom, size);
      if (!(Offset.zero & size).inflate(20).contains(o)) continue;
      final near = placed.indexWhere((p) => (p.$2 - o).distance < 26);
      if (near >= 0) {
        placed[near] = (placed[near].$1, placed[near].$2, placed[near].$3 + 1);
        continue;
      }
      placed.add((m, o, 0));
      taken.add(Rect.fromCenter(center: o, width: 22, height: 16));
    }

    // Orte und wichtige Stellen aus den Kartenpaketen (genauer als die Grundkarte)
    var n = 0;
    final named = <String>{};
    packPts.sort((a, b) => a.kind != b.kind ? a.kind.compareTo(b.kind) : a.rank.compareTo(b.rank));
    for (final q in packPts) {
      final o = toScreen(q.x, q.y, cx, cy, zoom, size);
      if (q.kind >= PK.hospital) {
        final (sym, color) = _poi(q.kind);
        final tp = _text(sym, ogStyle(10, color, bold: true));
        final r = Rect.fromCenter(center: o, width: tp.width + 4, height: tp.height);
        if (taken.any((t) => t.overlaps(r))) continue;
        taken.add(r);
        canvas.drawRect(r, Paint()..color = Og.bg.o(.85));
        tp.paint(canvas, Offset(o.dx - tp.width / 2, o.dy - tp.height / 2));
        continue;
      }
      final name = normalCase ? q.name : q.name.toLowerCase();
      if (named.contains(name.toLowerCase()) || n >= 45) continue;
      final big = q.kind == PK.city || (q.kind == PK.town && zoom >= 11);
      final tp = _text(name, ogStyle(big ? 10.5 : 9.5, big ? Og.text : Og.mid));
      final r = Rect.fromLTWH(o.dx - 2, o.dy - tp.height / 2, tp.width + 8, tp.height);
      if (r.right > size.width || r.bottom > size.height || taken.any((t) => t.overlaps(r))) continue;
      taken.add(r);
      named.add(name.toLowerCase());
      canvas.drawCircle(o, 1.6, Paint()..color = Og.text);
      tp.paint(canvas, Offset(o.dx + 5, o.dy - tp.height / 2));
      n++;
    }

    // Ortsnamen der Grundkarte
    if (b != null) {
      for (final p in b.places) {
        if (p.minZoom > zoom + 1.6) break;
        if (p.x < vx0 || p.x > vx1 || p.y < vy0 || p.y > vy1) continue;
        final o = toScreen(p.x, p.y, cx, cy, zoom, size);
        final tp = _text(p.name, ogStyle(9.5, Og.mid));
        final r = Rect.fromLTWH(o.dx - 2, o.dy - tp.height / 2, tp.width + 8, tp.height);
        if (named.contains(p.name) || r.right > size.width || r.bottom > size.height || taken.any((t) => t.overlaps(r))) continue;
        taken.add(r);
        canvas.drawCircle(o, 1.6, Paint()..color = Og.text);
        tp.paint(canvas, Offset(o.dx + 5, o.dy - tp.height / 2));
        if (++n >= 45) break;
      }
    }

    // Marker
    for (final (m, o, more) in placed) {
      final blink = m.kind == MarkerKind.sos && frame % 10 >= 5;
      final color = switch (m.kind) {
        MarkerKind.me => Og.bright,
        MarkerKind.contact => accent,
        MarkerKind.meet => Og.amber,
        MarkerKind.sos => Og.red,
        MarkerKind.point => (m.color ?? accent).o(m.fade),
      };
      final sel = identical(m, selected) || (selected != null && selected!.id == m.id && selected!.kind == m.kind);
      final sym = _text(m.kind == MarkerKind.contact ? '[${m.symbol}]' : m.symbol,
          ogStyle(13, blink ? Og.bg : color, bold: true).copyWith(shadows: [Shadow(color: color, blurRadius: 8)]));
      final box = Rect.fromCenter(center: o, width: sym.width + 6, height: sym.height + 2);
      canvas.drawRect(box, Paint()..color = blink ? Og.red : Og.bg.o(.85));
      if (sel) {
        canvas.drawRect(
            box.inflate(2),
            Paint()
              ..style = PaintingStyle.stroke
              ..color = color);
      }
      sym.paint(canvas, Offset(o.dx - sym.width / 2, o.dy - sym.height / 2));
      final label = [if (m.kind != MarkerKind.me) m.label, if (more > 0) '+$more'].join(' ');
      if (label.isNotEmpty) {
        final lt = _text(label, ogStyle(10, color));
        final lo = Offset(box.right + 4, o.dy - lt.height / 2);
        canvas.drawRect(Rect.fromLTWH(lo.dx - 2, lo.dy, lt.width + 4, lt.height), Paint()..color = Og.bg.o(.8));
        lt.paint(canvas, lo);
      }
    }

    // Massstab
    final mpd = metersPerDot(latOf(cy), zoom);
    final target = mpd * 30;
    final p10 = math.pow(10, (math.log(target) / math.ln10).floor()).toDouble();
    final nice = [1, 2, 5, 10].map((f) => f * p10).firstWhere((v) => v >= target * .7, orElse: () => 10 * p10);
    final dots = (nice / mpd).round();
    final label = nice >= 1000 ? '${(nice / 1000).toStringAsFixed(nice < 10000 && nice % 1000 != 0 ? 1 : 0)} km' : '${nice.round()} m';
    final bar = '|${'_' * math.max(1, (dots * dotPitch / (9 * Og.charWidth)).round() - 2)}| $label';
    final st = _text(bar, ogStyle(9, Og.dim));
    st.paint(canvas, Offset(8, size.height - st.height - 6));
    if (osm) {
      final at = _text('© openstreetmap', ogStyle(8.5, Og.dim));
      at.paint(canvas, Offset(size.width - at.width - 6, size.height - at.height - 6));
    }
  }

  /// Rastercodes: 1-5 Grundkarte, 6-12 Kartenpakete (kleiner gewinnt).
  static const _codes = 12;

  static int _code(int kind) => switch (kind) {
        PK.motorway => 6,
        PK.primary => 7,
        PK.secondary => 8,
        PK.rail => 9,
        PK.minor => 10,
        PK.path => 11,
        _ => 12,
      };

  /// Ab welchem Zoom ein Paket der Stufe gezeichnet wird.
  static double _packMin(PackStage s) => switch (s) {
        PackStage.area => 10,
        PackStage.state => 7,
        PackStage.country => 5,
        PackStage.coarse => 3.5,
      };

  static (String, Color) _poi(int k) => switch (k) {
        PK.hospital => ('H', Og.red),
        PK.pharmacy => ('+', Color(0xFF5FFFA0)),
        PK.police => ('P', Color(0xFF5FD7FF)),
        PK.fire => ('F', Og.amber),
        _ => ('w', _river),
      };

  /// Quadratische Punkte (Mittelpunkte x,y abwechselnd). Als ein Pfad gezeichnet:
  /// sieht auf allen Renderern gleich aus (drawRawPoints verhielt sich im Browser anders).
  static void _dots(Canvas canvas, List<double> xy, double d, Color color) {
    final path = Path();
    final h = d / 2;
    for (var i = 0; i < xy.length; i += 2) {
      path.addRect(Rect.fromLTRB(xy[i] - h, xy[i + 1] - h, xy[i] + h, xy[i + 1] + h));
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  static TextPainter _text(String t, TextStyle s) =>
      TextPainter(text: TextSpan(text: t, style: s), textDirection: TextDirection.ltr)..layout();

  /// Bresenham; niedrigerer Code (z. B. Kueste) gewinnt.
  static void _line(Uint8List g, int w, int h, int x0, int y0, int x1, int y1, int code, {bool dash = false}) {
    final dx = (x1 - x0).abs(), dy = -(y1 - y0).abs();
    final sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
    var err = dx + dy;
    var n = 0;
    while (true) {
      if (x0 >= 0 && y0 >= 0 && x0 < w && y0 < h && (!dash || (x0 + y0).isEven)) {
        final i = y0 * w + x0;
        if (g[i] == 0 || g[i] > code) g[i] = code;
      }
      if ((x0 == x1 && y0 == y1) || ++n > 4000) break;
      final e2 = 2 * err;
      if (e2 >= dy) {
        err += dy;
        x0 += sx;
      }
      if (e2 <= dx) {
        err += dx;
        y0 += sy;
      }
    }
  }

  @override
  bool shouldRepaint(MapPainter o) =>
      o.cx != cx ||
      o.cy != cy ||
      o.zoom != zoom ||
      o.base != base ||
      !identical(o.packs, packs) ||
      o.markers != markers ||
      o.accent != accent ||
      o.selected != selected ||
      (o.frame != frame && markers.any((m) => m.kind == MarkerKind.sos));
}

/// Zoombare Karte mit Gesten (verschieben, zwei Finger zoomen, Doppeltippen).
class MapView extends StatefulWidget {
  const MapView({
    super.key,
    required this.base,
    required this.markers,
    required this.controller,
    this.onTapMarker,
    this.onLongPress,
    this.packs = const [],
  });
  final BaseMap? base;
  final List<MapPack> packs;
  final List<MapMarker> markers;
  final MapController controller;
  final ValueChanged<MapMarker?>? onTapMarker;

  /// Lange druecken: Ort (Breite, Laenge) unter dem Finger.
  final void Function(double lat, double lon)? onLongPress;

  @override
  State<MapView> createState() => _MapViewState();
}

/// Mittelpunkt und Zoom, von aussen steuerbar.
class MapController extends ChangeNotifier {
  MapController({double lat = 51, double lon = 10, this.zoom = 4}) : cx = mercX(lon), cy = mercY(lat);
  double cx, cy, zoom;
  MapMarker? selected;

  double get lat => latOf(cy);
  double get lon => lonOf(cx);

  void moveTo(double lat, double lon, {double? zoom}) {
    cx = mercX(lon);
    cy = mercY(lat);
    if (zoom != null) this.zoom = zoom.clamp(minZoom, maxZoom);
    notifyListeners();
  }

  /// Verschieben um Pixel, optional neuer Zoom.
  void gesture(Offset delta, double? newZoom) {
    final w = worldDots(zoom) * dotPitch;
    cx = (cx - delta.dx / w).clamp(0.0, 1.0);
    cy = (cy - delta.dy / w).clamp(0.0, 1.0);
    if (newZoom != null) zoom = newZoom.clamp(minZoom, maxZoom);
    notifyListeners();
  }

  void zoomBy(double d) {
    zoom = (zoom + d).clamp(minZoom, maxZoom);
    notifyListeners();
  }

  void select(MapMarker? m) {
    selected = m;
    notifyListeners();
  }

  /// Alle Punkte ins Bild holen.
  void fit(List<(double, double)> pts, Size size, {double maxZ = 13}) {
    if (pts.isEmpty) return;
    final xs = pts.map((p) => mercX(p.$2)), ys = pts.map((p) => mercY(p.$1));
    final x0 = xs.reduce(math.min), x1 = xs.reduce(math.max), y0 = ys.reduce(math.min), y1 = ys.reduce(math.max);
    cx = (x0 + x1) / 2;
    cy = (y0 + y1) / 2;
    final w = math.max(x1 - x0, 1e-7), h = math.max(y1 - y0, 1e-7);
    final z = math.min(math.log((size.width * .5 / dotPitch) / (256 * w)), math.log((size.height * .7 / dotPitch) / (256 * h))) / math.ln2;
    zoom = z.clamp(minZoom, maxZ);
    notifyListeners();
  }
}

class _MapViewState extends State<MapView> {
  double _z0 = 0;

  MapController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return LayoutBuilder(builder: (context, box) {
      final size = box.biggest;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: (d) => _z0 = c.zoom,
        onScaleUpdate: (d) => c.gesture(d.focalPointDelta, d.pointerCount > 1 ? _z0 + math.log(d.scale) / math.ln2 : null),
        onDoubleTapDown: (d) {
          final w = worldDots(c.zoom) * dotPitch;
          c.cx += (d.localPosition.dx - size.width / 2) / w / 2;
          c.cy += (d.localPosition.dy - size.height / 2) / w / 2;
          c.zoomBy(1);
        },
        onDoubleTap: () {},
        onLongPressStart: widget.onLongPress == null
            ? null
            : (d) {
                final w = worldDots(c.zoom) * dotPitch;
                final x = c.cx + (d.localPosition.dx - size.width / 2) / w;
                final y = c.cy + (d.localPosition.dy - size.height / 2) / w;
                widget.onLongPress!(latOf(y), lonOf(x));
              },
        onTapUp: (d) {
          MapMarker? best;
          var bd = 28.0;
          for (final m in widget.markers) {
            final o = MapPainter.toScreen(m.x, m.y, c.cx, c.cy, c.zoom, size);
            final dist = (o - d.localPosition).distance;
            if (dist < bd) {
              bd = dist;
              best = m;
            }
          }
          c.select(best);
          widget.onTapMarker?.call(best);
        },
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => Frames(
            builder: (context, f) => CustomPaint(
              size: size,
              painter: MapPainter(
                base: widget.base,
                cx: c.cx,
                cy: c.cy,
                zoom: c.zoom,
                markers: widget.markers,
                accent: a,
                frame: f,
                selected: c.selected,
                packs: widget.packs,
              ),
            ),
          ),
        ),
      );
    });
  }
}
