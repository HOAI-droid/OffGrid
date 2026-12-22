// Zoombare Offline-Karte: Marker und Gesten; die Karte selbst zeichnet
// [MapScene] in ein Bild, das beim Verschieben nur bewegt wird.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import 'basemap.dart';
import 'map_scene.dart';
import 'pack.dart';
import 'regions.dart';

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
    this.sub = '',
  });
  final double lat, lon;
  final MarkerKind kind;
  final String label;

  /// Zweite Zeile in Klammern (`(Nordtor 14:30)`).
  final String sub;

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
        MarkerKind.me => '[*]',
        MarkerKind.contact => '[${label.isEmpty ? '?' : label[0]}]',
        MarkerKind.meet => '(+)',
        MarkerKind.sos => '!!',
        MarkerKind.point => sym ?? '*',
      };
}

const minZoom = 1.0, maxZoom = 15.0;

/// Groesse der Welt in Rasterpunkten bei [zoom].
double worldDots(double zoom) => 256 * math.pow(2, zoom).toDouble();

/// Runde Strecke fuer den Massstab: Beschriftung und Laenge in Pixeln.
({String label, double px}) scaleOf(double lat, double zoom) {
  final mpd = metersPerDot(lat, zoom);
  final target = mpd * 24;
  final p10 = math.pow(10, (math.log(target) / math.ln10).floor()).toDouble();
  final nice = [1, 2, 5, 10].map((f) => f * p10).firstWhere((v) => v >= target * .7, orElse: () => 10 * p10);
  final label = nice >= 1000 ? '${(nice / 1000).toStringAsFixed(nice < 10000 && nice % 1000 != 0 ? 1 : 0)} km' : '${nice.round()} m';
  return (label: label, px: nice / mpd * dotPitch);
}

/// Meter pro Rasterpunkt am Breitengrad.
double metersPerDot(double lat, double zoom) => 40075016 * math.cos(lat * math.pi / 180) / worldDots(zoom);

/// Gezeichnete Karte als Bild, groesser als der Bildschirm. Verschieben und
/// Zoomen bewegen nur das Bild; neu gezeichnet wird am Ende der Geste oder wenn
/// der Rand erreicht ist.
class MapShot {
  ui.Image? _img;
  double _cx = 0, _cy = 0, _zoom = 0;
  Size _size = Size.zero, _view = Size.zero;
  int _key = 0;

  /// Rand rundherum, Anteil der Bildschirmgroesse.
  static const margin = .3;

  /// So oft wurde gezeichnet (Tests).
  int shots = 0;

  void clear() {
    _img?.dispose();
    _img = null;
  }

  void draw(Canvas canvas, Size view, {required double cx, required double cy, required double zoom, required bool moving, required double dpr, required int key, required void Function(Canvas canvas, Size size, double dpr) scene}) {
    if (view.isEmpty) return;
    var at = _place(view, cx, cy, zoom);
    final covers = at.left <= .5 && at.top <= .5 && at.right >= view.width - .5 && at.bottom >= view.height - .5;
    final fresh = _img != null && _key == key && _view == view && covers;
    if (!fresh || (moving ? (zoom - _zoom).abs() > 1 : zoom != _zoom)) {
      final size = Size(view.width * (1 + 2 * margin), view.height * (1 + 2 * margin));
      final s = math.min(dpr, 4096 / size.longestSide);
      final rec = ui.PictureRecorder();
      final c = Canvas(rec)..scale(s);
      scene(c, size, s);
      final pic = rec.endRecording();
      clear();
      _img = pic.toImageSync((size.width * s).ceil(), (size.height * s).ceil());
      pic.dispose();
      shots++;
      _cx = cx;
      _cy = cy;
      _zoom = zoom;
      _size = size;
      _view = view;
      _key = key;
      at = _place(view, cx, cy, zoom);
    }
    // still: auf ganze Pixel legen, damit nichts verschwimmt
    if (!moving && zoom == _zoom) {
      at = Rect.fromLTWH((at.left * dpr).round() / dpr, (at.top * dpr).round() / dpr, at.width, at.height);
    }
    final i = _img!;
    canvas.drawImageRect(i, Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble()), at, Paint()..filterQuality = moving ? FilterQuality.low : FilterQuality.medium);
  }

  /// Wo das Bild jetzt hingehoert.
  Rect _place(Size view, double cx, double cy, double zoom) {
    final f = math.pow(2, zoom - _zoom).toDouble(), w = worldDots(zoom) * dotPitch;
    return Rect.fromCenter(
        center: Offset((_cx - cx) * w + view.width / 2, (_cy - cy) * w + view.height / 2), width: _size.width * f, height: _size.height * f);
  }
}

class MapPainter extends CustomPainter {
  MapPainter({
    required this.base,
    required this.cx,
    required this.cy,
    required this.zoom,
    required this.markers,
    required this.accent,
    required this.frame,
    required this.shot,
    this.regions,
    this.moving = false,
    this.dpr = 1,
    this.selected,
    this.packs = const [],
    this.foot = 0,
  });

  final MapShot shot;

  /// Finger auf der Karte: das fertige Bild bewegen statt neu zu zeichnen.
  final bool moving;
  final double dpr;

  /// Unten verdeckte Hoehe (Hinweiskasten): der Massstab steht darueber.
  final double foot;

  final BaseMap? base;

  /// Laenderumrisse: trennen von weitem Land und Meer.
  final Regions? regions;

  /// Geladene Kartenpakete (Strassen, Wege, Orte).
  final List<MapPack> packs;
  final double cx, cy, zoom;
  final List<MapMarker> markers;
  final Color accent;
  final int frame;
  final MapMarker? selected;

  static const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

  /// Bildschirmposition eines Mercator-Punkts.
  static Offset toScreen(double x, double y, double cx, double cy, double zoom, Size size) {
    final w = worldDots(zoom) * dotPitch;
    return Offset((x - cx) * w + size.width / 2, (y - cy) * w + size.height / 2);
  }

  static const _prio = {MarkerKind.sos: 0, MarkerKind.me: 1, MarkerKind.meet: 2, MarkerKind.contact: 3, MarkerKind.point: 4};

  /// Marker im Ausschnitt, nahe zusammengefasst: wichtigster zuerst.
  List<(MapMarker, Offset, int)> _placed(Size size) {
    final placed = <(MapMarker, Offset, int)>[];
    final order = [...markers]..sort((a, b) => _prio[a.kind]!.compareTo(_prio[b.kind]!));
    for (final m in order) {
      final o = toScreen(m.x, m.y, cx, cy, zoom, size);
      if (!(Offset.zero & size).inflate(20).contains(o)) continue;
      final near = placed.indexWhere((p) => (p.$2 - o).distance < 26);
      if (near >= 0) {
        placed[near] = (placed[near].$1, placed[near].$2, placed[near].$3 + 1);
      } else {
        placed.add((m, o, 0));
      }
    }
    return placed;
  }

  static Rect _markerBox(MapMarker m, Offset o) {
    final tw = OgType.body * Og.charWidth * (math.max(m.label.length, m.sub.length + 2) + 4);
    return Rect.fromLTWH(o.dx - 14, o.dy - 11, tw + 14, m.sub.isEmpty ? 22 : 40);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    shot.draw(
      canvas,
      size,
      cx: cx,
      cy: cy,
      zoom: zoom,
      moving: moving,
      dpr: dpr,
      key: Object.hash(identityHashCode(base), identityHashCode(regions), Object.hashAll(packs.map(identityHashCode)), Object.hashAll([for (final m in markers) Object.hash(m.x, m.y, m.label, m.sub)])),
      scene: (c, s, px) => MapScene(
        dpr: px,
        base: base,
        regions: regions,
        packs: packs,
        cx: cx,
        cy: cy,
        zoom: zoom,
        size: s,
        // Namen weichen den Markern aus
        keepFree: [for (final (m, o, _) in _placed(s)) _markerBox(m, o)],
      ).paint(c),
    );

    // Gefahrenflaechen: geordnetes Raster (Bayer 4x4), innen dichter
    for (final m in markers) {
      if (m.areaM <= 0) continue;
      final o = toScreen(m.x, m.y, cx, cy, zoom, size);
      final r = m.areaM / metersPerDot(latOf(m.y), zoom) * dotPitch;
      if (r < dotPitch * 2) continue;
      final pts = <double>[];
      final gw = (size.width / dotPitch).floor(), gh = (size.height / dotPitch).floor();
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

    // Marker
    for (final (m, o, more) in _placed(size)) {
      final blink = m.kind == MarkerKind.sos && frame % 10 >= 5;
      final color = switch (m.kind) {
        MarkerKind.me || MarkerKind.contact => accent,
        MarkerKind.meet => Og.amber,
        MarkerKind.sos => Og.red,
        MarkerKind.point => (m.color ?? accent).o(m.fade),
      };
      final sel = identical(m, selected) || (selected != null && selected!.id == m.id && selected!.kind == m.kind);
      // `(+) SAMMELPUNKT` und darunter `(Nordtor)`; das Zeichen sitzt auf dem Ort
      final sym = _text(m.symbol, ogStyle(13, blink ? Og.bg : color, height: 1.15));
      final lt = _text([m.label, if (more > 0) '+$more'].join(' '), ogStyle(13, color, height: 1.15));
      final st = m.sub.isEmpty ? null : _text('(${m.sub})', ogStyle(13, color, height: 1.15));
      final box = Rect.fromCenter(center: o, width: sym.width + 4, height: sym.height);
      final all = Rect.fromLTRB(box.left, box.top, box.right + 5 + math.max(lt.width, st == null ? 0 : st.width + 2), box.bottom + (st == null ? 0 : st.height - 2));
      canvas.drawRect(all, Paint()..color = Og.bg.o(.72));
      if (blink) canvas.drawRect(box, Paint()..color = Og.red);
      if (sel) {
        canvas.drawRect(
            all.inflate(3),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = color);
      }
      sym.paint(canvas, Offset(o.dx - sym.width / 2, box.top));
      lt.paint(canvas, Offset(box.right + 5, box.top));
      st?.paint(canvas, Offset(box.right + 7, box.bottom - 2));
    }

    // Massstab: Doppellinie mit Enden, `|═════| 1 km`
    final sc = scaleOf(latOf(cy), zoom);
    final by = size.height - foot - 18;
    final line = Paint()
      ..color = Og.text
      ..strokeWidth = 1.3;
    final lt = _text(sc.label, ogStyle(13, Og.text));
    canvas
      ..drawRect(Rect.fromLTWH(12, by - 12, sc.px + lt.width + 20, 24), Paint()..color = Og.bg.o(.72))
      ..drawLine(Offset(16, by - 2.2), Offset(16 + sc.px, by - 2.2), line)
      ..drawLine(Offset(16, by + 2.2), Offset(16 + sc.px, by + 2.2), line)
      ..drawLine(Offset(16, by - 8), Offset(16, by + 8), line)
      ..drawLine(Offset(16 + sc.px, by - 8), Offset(16 + sc.px, by + 8), line);
    lt.paint(canvas, Offset(16 + sc.px + 10, by - lt.height / 2));
    if (packs.isNotEmpty) {
      final at = _text('© OpenStreetMap', ogStyle(7.9, Og.mid).copyWith(fontSize: 10));
      canvas.drawRect(Rect.fromLTWH(size.width - at.width - 8, 2, at.width + 6, at.height + 2), Paint()..color = Og.bg.o(.72));
      at.paint(canvas, Offset(size.width - at.width - 5, 3));
    }
  }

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

  @override
  bool shouldRepaint(MapPainter o) =>
      o.cx != cx ||
      o.cy != cy ||
      o.zoom != zoom ||
      o.base != base ||
      o.regions != regions ||
      o.moving != moving ||
      o.dpr != dpr ||
      !identical(o.packs, packs) ||
      o.markers != markers ||
      o.accent != accent ||
      o.selected != selected ||
      o.foot != foot ||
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
    this.regions,
    this.foot = 0,
  });
  final Regions? regions;
  final double foot;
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

  /// Verschieben um Pixel, optional neuer Zoom
  /// um die Stelle [focus] (Abstand zur Bildmitte).
  void gesture(Offset delta, double? newZoom, {Offset focus = Offset.zero}) {
    final w = worldDots(zoom) * dotPitch;
    cx -= delta.dx / w;
    cy -= delta.dy / w;
    if (newZoom != null) {
      zoom = newZoom.clamp(minZoom, maxZoom);
      final n = worldDots(zoom) * dotPitch;
      cx += focus.dx / w - focus.dx / n;
      cy += focus.dy / w - focus.dy / n;
    }
    cx = cx.clamp(0.0, 1.0);
    cy = cy.clamp(0.0, 1.0);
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
  bool _moving = false;
  final _shot = MapShot();
  late final AppLifecycleListener _life;

  MapController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    // nach dem Hintergrund kann das Bild im Grafikspeicher weg sein
    _life = AppLifecycleListener(onResume: () => setState(_shot.clear));
  }

  @override
  void dispose() {
    _life.dispose();
    _shot.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return LayoutBuilder(builder: (context, box) {
      final size = box.biggest;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: (d) {
          _z0 = c.zoom;
          setState(() => _moving = true);
        },
        onScaleEnd: (_) => setState(() => _moving = false),
        // zoomt um die Stelle zwischen den Fingern
        onScaleUpdate: (d) => c.gesture(d.focalPointDelta, d.pointerCount > 1 ? _z0 + math.log(d.scale) / math.ln2 : null,
            focus: d.localFocalPoint - size.center(Offset.zero)),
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
          // Takt nur, wenn ein Notruf blinkt; sonst steht die Karte still
          builder: (context, _) => _Blink(
            on: widget.markers.any((m) => m.kind == MarkerKind.sos),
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
                foot: widget.foot,
                regions: widget.regions,
                shot: _shot,
                moving: _moving,
                dpr: MediaQuery.devicePixelRatioOf(context),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _Blink extends StatelessWidget {
  const _Blink({required this.on, required this.builder});
  final bool on;
  final Widget Function(BuildContext, int) builder;

  @override
  Widget build(BuildContext context) => on ? Frames(builder: builder) : builder(context, 0);
}
