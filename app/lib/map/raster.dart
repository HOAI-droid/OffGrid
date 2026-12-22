// Punktraster und ASCII-Muster fuer Flaechen der Karte. Eine Flaeche wird erst
// grob gezeichnet (ein Bildpunkt je Zelle), dann wird das Muster hineingestanzt:
// so bleiben Punkte und Zeichen immer ganz.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';

/// Muster, das sich wiederholt. In [rows] ist alles ausser Leerzeichen besetzt.
class MapPattern {
  /// Quadratische Punkte im Abstand [size], gefuellt zum Anteil [fill].
  const MapPattern.dots(this.rows, {double size = 3, this.fill = .55})
      : cell = const Size(1, 1),
        scale = size,
        px = 0;

  /// Zeichen in der Schriftgroesse [px].
  const MapPattern.signs(this.rows, {this.cell = const Size(8, 11), this.px = 11})
      : scale = 1,
        fill = 0;

  final List<String> rows;
  final Size cell;
  final double scale, fill, px;

  static const sea = MapPattern.dots(['# # ', '    ', ' # #', '    '], fill: .5);
  static const seaSigns = MapPattern.signs(['~     ~   ', '   ~     ~', '~~    ~   ', '    ~~    ']);
  static const water = MapPattern.dots(['# ', ' #'], fill: .6);
  static const waterSigns = MapPattern.signs(['~  ~~ ', ' ~~  ~'], px: 12);
  static const wood = MapPattern.dots(['#   ', '    ', '  # ', '    ']);
  static const woodSigns = MapPattern.signs(['^  *  ^ ', ' *   ^ *', '^  ^  * ', ' *  *  ^']);
  static const fieldSigns = MapPattern.signs(['.   "   ', '   .    ', ' "    . ', '    .   '], px: 9);
  static const built = MapPattern.dots(['#   ', '    ', '  # ', '    ']);
  static const house = MapPattern.dots(['# ', ' #'], fill: .72);
}

abstract final class MapRaster {
  static final _tiles = <(MapPattern, double), ui.Image>{};

  /// Zelle in ganzen Bildpunkten, damit jeder Punkt gleich gross und scharf ist.
  static (int, int) _cell(MapPattern p, double dpr) =>
      (math.max(2, (p.cell.width * p.scale * dpr).round()), math.max(2, (p.cell.height * p.scale * dpr).round()));

  /// Eine Wiederholung des Musters in Weiss.
  static ui.Image _tile(MapPattern p, double dpr) => _tiles[(p, dpr)] ??= () {
        final (cw, ch) = _cell(p, dpr);
        final rec = ui.PictureRecorder(), c = Canvas(rec);
        const white = Color(0xFFFFFFFF);
        final d = math.max(1, (cw * p.fill).round()), g = (cw - d) ~/ 2;
        for (final (y, row) in p.rows.indexed) {
          for (var x = 0; x < row.length; x++) {
            if (row[x] == ' ') continue;
            if (p.px == 0) {
              final r = Rect.fromLTWH((x * cw + g).toDouble(), (y * ch + g).toDouble(), d.toDouble(), d.toDouble());
              c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(d * .25)), Paint()..color = white);
            } else {
              final t = TextPainter(
                  text: TextSpan(text: row[x], style: TextStyle(fontFamily: Og.font, fontSize: p.px * dpr, height: 1, color: white, fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)
                ..layout();
              t.paint(c, Offset((x + .5) * cw - t.width / 2, (y + .5) * ch - t.height / 2));
              t.dispose();
            }
          }
        }
        final pic = rec.endRecording();
        final img = pic.toImageSync(p.rows[0].length * cw, p.rows.length * ch);
        pic.dispose();
        return img;
      }();

  /// Fuellt, was [shape] zeichnet (deckend), mit dem Muster in [color].
  /// [origin] haengt das Muster an die Karte, damit es beim Verschieben mitgeht.
  static void fill(Canvas canvas, Rect view, MapPattern p, Color color, void Function(Canvas c) shape, {Offset origin = Offset.zero, double dpr = 3}) {
    final (cw, ch) = _cell(p, dpr);
    final w = cw / dpr, h = ch / dpr, pw = w * p.rows[0].length, ph = h * p.rows.length;
    // auf ganze Bildpunkte legen
    final gx = ((view.left + (origin.dx - view.left) % pw - pw) * dpr).round() / dpr, gy = ((view.top + (origin.dy - view.top) % ph - ph) * dpr).round() / dpr;
    final cols = ((view.right - gx) / w).ceil(), rows = ((view.bottom - gy) / h).ceil();
    final rec = ui.PictureRecorder();
    shape(Canvas(rec)
      ..scale(1 / w, 1 / h)
      ..translate(-gx, -gy));
    final pic = rec.endRecording();
    final low = pic.toImageSync(cols, rows);
    pic.dispose();
    canvas
      ..saveLayer(view, Paint())
      ..drawImageRect(
          low,
          Rect.fromLTWH(0, 0, cols.toDouble(), rows.toDouble()),
          Rect.fromLTWH(gx, gy, cols * w, rows * h),
          Paint()
            ..filterQuality = FilterQuality.none
            // Zelle ganz oder gar nicht: Rand nicht verblassen lassen
            ..colorFilter = ColorFilter.matrix([
              0, 0, 0, 0, color.r * 255, //
              0, 0, 0, 0, color.g * 255, //
              0, 0, 0, 0, color.b * 255, //
              0, 0, 0, 100 * color.a, -42 * 255 * color.a, //
            ]))
      // etwas groesser, sonst bliebe an krummen Kanten eine ungestanzte Linie
      ..drawRect(
          view.inflate(2),
          Paint()
            ..blendMode = BlendMode.dstIn
            ..filterQuality = FilterQuality.none
            ..shader = ui.ImageShader(_tile(p, dpr), TileMode.repeated, TileMode.repeated, (Matrix4.translationValues(gx, gy, 0)..scaleByDouble(1 / dpr, 1 / dpr, 1, 1)).storage,
                filterQuality: FilterQuality.none))
      ..restore();
    low.dispose();
  }
}
