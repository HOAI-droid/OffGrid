// Browser: keine Kartenpakete laden (Speicher und Kacheln nur in der App).
import 'dart:typed_data';

import 'maps.dart';

PackStore? packStore() => null;
TileSource? tileSource() => null;

Future<Uint8List> httpGet(String url) async => throw UnsupportedError('browser');
