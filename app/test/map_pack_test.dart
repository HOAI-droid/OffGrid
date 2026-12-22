import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/map/basemap.dart';
import 'package:offgrid/map/mvt.dart';
import 'package:offgrid/map/pack.dart';

Uint8List tile(String n) => File('test/fixtures/tiles/$n.pbf').readAsBytesSync();

void main() {
  test('vektorkachel lesen (darmstadt, z14)', () {
    final ls = decodeMvt(tile('14_8585_5565'));
    final names = ls.map((l) => l.name).toSet();
    expect(names, containsAll(['transportation', 'place', 'poi', 'water', 'building']));
    final city = ls.firstWhere((l) => l.name == 'place').features.firstWhere((f) => f.str('class') == 'city');
    expect(city.str('name'), 'Darmstadt');
    expect(city.type, 1);
  });

  test('umwandeln: klein, alles wichtige drin, stufen filtern', () {
    final raw = tile('14_8585_5565');
    final c = convertTile(raw, 14);
    expect(c.length, lessThan(raw.length ~/ 2), reason: 'viel kleiner als die kachel');
    final t = decodeChunk(c, 14, 8585, 5565);
    final kinds = t.lines.map((l) => l.kind).toSet();
    expect(kinds, containsAll([PK.primary, PK.secondary, PK.minor, PK.path, PK.building]));
    expect(t.points.map((p) => p.name), contains('Darmstadt'));
    expect(t.points.any((p) => p.kind == PK.pharmacy || p.kind == PK.hospital), isTrue);
    // alles liegt in (oder knapp um) die Kachel
    for (final l in t.lines) {
      expect(l.pts.every((v) => v > -400 && v < 4500), isTrue);
    }
    // Strassen haben Namen, Haltestellen und Laeden sind dabei
    expect(t.names.map((n) => n.name), containsAll(['Rheinstraße', 'Bleichstraße']));
    expect(t.points.map((p) => p.kind).toSet(), containsAll([PK.bus, PK.tram, PK.supermarket, PK.toilets]));
    // Darmstadt (49.872, 8.651) liegt in dieser Kachel
    final d = t.points.firstWhere((p) => p.name == 'Darmstadt');
    expect((lonOf(d.x) - 8.65).abs(), lessThan(.05));
    expect((latOf(d.y) - 49.87).abs(), lessThan(.05));

    final coarse = decodeChunk(convertTile(tile('9_268_173'), 9), 9, 268, 173);
    expect(coarse.lines.every((l) => l.kind == PK.water || PK.keep(l.kind, 9)), isTrue);
    expect(coarse.names.where((n) => n.ref).map((n) => n.name), contains('A 5'));
    expect(coarse.points.map((p) => p.name), contains('Frankfurt am Main'));
  });

  test('paket schreiben und lesen', () {
    final chunks = [(14, 8585, 5565, convertTile(tile('14_8585_5565'), 14)), (14, 8586, 5565, Uint8List(0))];
    final b = writePack(
      stage: PackStage.area,
      created: DateTime.utc(2026, 12, 11),
      source: 'openfreemap 20261122',
      names: ['Darmstadt', 'Darmstadt', 'Darmstadt', 'Darmstadt', 'Darmstadt', 'Darmstadt'],
      box: (49.7, 8.4, 50.05, 8.9),
      chunks: chunks,
    );
    final p = MapPack.parse(b);
    expect(p.stage, PackStage.area);
    expect(p.zoom, 14);
    expect(p.tiles, 2);
    expect(p.names.first, 'Darmstadt');
    expect(p.source, 'openfreemap 20261122');
    expect(p.created.toUtc(), DateTime.utc(2026, 12, 11));
    expect(p.box.$4, 8.9);
    final n = 1 << 14;
    expect(p.visible(14, 8585.5 / n, 5565.5 / n, 8585.6 / n, 5565.6 / n).toList(), [0]);
    expect(p.tile(0).lines, isNotEmpty);
    expect(p.tile(1).lines, isEmpty);
    expect(p.townNear(8585.5 / n, 5565.5 / n), 'Darmstadt');
    expect(p.old, isFalse);
    // kaputtes Stueck: leer statt Absturz
    final broken = Uint8List.fromList(b)..fillRange(b.length - 4000, b.length, 0xff);
    expect(MapPack.parse(broken).tile(0).lines, isEmpty);
    expect(() => MapPack.parse(Uint8List.sublistView(b, 0, b.length - 10)), throwsFormatException);
  });
}
