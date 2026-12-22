// Punktraster der Karte: Punkte und Zeichen erscheinen ganz oder gar nicht.
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offgrid/map/raster.dart';

void main() {
  testWidgets('kein angeschnittener oder verblasster Punkt am Rand', (t) async {
    await t.runAsync(() async {
      for (final dpr in [1.0, 2.0, 2.625, 3.0]) {
        const view = Rect.fromLTWH(0, 0, 90, 90);
        final rec = ui.PictureRecorder(), c = Canvas(rec)..scale(dpr);
        // schraeger Rand quer durch die Zellen
        final shape = Path()..addPolygon(const [Offset(7, 5), Offset(80, 21), Offset(61, 83), Offset(12, 60)], true);
        MapRaster.fill(c, view, MapPattern.house, const Color(0xFF56645D), (x) => x.drawPath(shape, Paint()), origin: const Offset(-1234.4, 987.7), dpr: dpr);
        final px = (90 * dpr).floor();
        final img = await rec.endRecording().toImage(px, px);
        final data = (await img.toByteData())!;
        bool on(int x, int y) => data.getUint8((y * px + x) * 4 + 3) > 100;
        final sizes = <int, int>{};
        final seen = <int>{};
        for (var y = 0; y < px; y++) {
          for (var x = 0; x < px; x++) {
            if (!on(x, y) || seen.contains(y * px + x)) continue;
            var n = 0;
            final todo = [(x, y)];
            seen.add(y * px + x);
            while (todo.isNotEmpty) {
              final (a, b) = todo.removeLast();
              n++;
              for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
                final q = a + dx, r = b + dy;
                if (q < 0 || r < 0 || q >= px || r >= px || !on(q, r) || !seen.add(r * px + q)) continue;
                todo.add((q, r));
              }
            }
            sizes[n] = (sizes[n] ?? 0) + 1;
          }
        }
        expect(sizes.length, 1, reason: 'dpr $dpr: alle Punkte gleich gross, war $sizes');
        expect(sizes.values.first, greaterThan(100));
      }
    });
  });
}
