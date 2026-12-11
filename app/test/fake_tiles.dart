import 'dart:io';
import 'dart:typed_data';

import 'package:offgrid/map/maps.dart';

/// Liefert fuer jede Kachel die echte Darmstaedter Kachel des Zooms (oder leer).
class FakeTiles implements TileSource {
  int calls = 0;
  int failFrom = 1 << 30;
  final tiles = {
    for (final f in ['14_8585_5565', '11_1073_695', '9_268_173'])
      int.parse(f.split('_').first): File('test/fixtures/tiles/$f.pbf').readAsBytesSync(),
  };

  @override
  Future<String> version() async => '20261122_124456_pt';

  @override
  Future<Uint8List> fetch(String v, int z, int x, int y) async {
    if (++calls > failFrom) throw const SocketException('weg');
    await Future<void>.delayed(Duration.zero);
    return (x + y).isEven || z == 11 ? tiles[z] ?? Uint8List(0) : Uint8List(0);
  }
}

Future<void> until(bool Function() f) async {
  for (var i = 0; i < 2000 && !f(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}
