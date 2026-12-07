import 'dart:io' show File;

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/map/basemap.dart';

void main() {
  test('grundkarte: ebenen, orte, koordinaten plausibel', () async {
    final bytes = File('assets/map/base.ogm').readAsBytesSync();
    final m = BaseMap.parse(bytes);
    expect(m.layers.length, 5);
    expect(m.places.length, greaterThan(7000));
    final f = m.places.firstWhere((p) => p.name == 'frankfurt');
    expect(lonOf(f.x), closeTo(8.68, .1));
    expect(latOf(f.y), closeTo(50.11, .1));
    // alle Kuestenpunkte im gueltigen Bereich, keine Spruenge ueber halbe Welt
    var maxJump = 0.0;
    for (final l in m.layers.first.lines) {
      for (var i = 2; i < l.length; i += 2) {
        expect(l[i], inInclusiveRange(0, 1));
        expect(l[i + 1], inInclusiveRange(0, 1));
        final j = (l[i] - l[i - 2]).abs();
        if (j > maxJump && j < .9) maxJump = j;
      }
    }
    expect(maxJump, lessThan(.05));
  });
}
