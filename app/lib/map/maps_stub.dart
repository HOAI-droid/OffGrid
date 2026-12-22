// Browser: keine Kartenpakete laden (Speicher und Kacheln nur in der App).
import 'dart:typed_data';

import 'find.dart';
import 'maps.dart';
import 'pack.dart';

PackStore? packStore() => null;
TileSource? tileSource() => null;

Future<Uint8List> httpGet(String url) async => throw UnsupportedError('browser');

Stream<List<int>> httpStream(String url) => throw UnsupportedError('browser');

Future<Uint8List> convertAside(Uint8List raw, int zoom) async => convertTile(raw, zoom);

Future<List<Spot>> indexAside(String path, bool streets) => throw UnsupportedError('browser');
