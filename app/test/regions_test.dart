import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/map/regions.dart';

void main() {
  final r = Regions.parse(File('assets/map/regions.ogr').readAsBytesSync());

  test('darmstadt: deutschland, hessen, europa', () {
    final c = r.countryAt(49.872, 8.651)!;
    expect(c.iso, 'DE');
    expect(c.continent, Continent.europe);
    expect(c.names[0], 'Deutschland');
    final s = r.stateAt(49.872, 8.651, c)!;
    expect(s.names[0], 'Hessen');
    expect(s.country, c);
  });

  test('andere laender', () {
    expect(r.countryAt(48.85, 2.35)!.iso, 'FR');
    expect(r.stateAt(40.71, -74.0)!.country!.iso, 'US');
    expect(r.countryAt(-33.87, 151.21)!.continent, Continent.oceania);
    expect(r.countryAt(50, -30), isNull, reason: 'atlantik');
  });

  test('europa: laender zum anklicken', () {
    final eu = r.of(Continent.europe);
    expect(eu.map((c) => c.iso), containsAll(['DE', 'AT', 'CH', 'FR', 'PL', 'IT']));
    expect(eu.length, greaterThan(35));
  });

  test('ueberschneidung mit rechteck', () {
    final de = r.countryAt(51, 10)!;
    expect(de.touches(49.8, 8.6, 49.9, 8.7), isTrue);
    expect(de.touches(40, -5, 41, -4), isFalse, reason: 'spanien');
  });
}
