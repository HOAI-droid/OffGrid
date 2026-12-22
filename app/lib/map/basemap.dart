// Eingebaute Grundkarte (Natural Earth, gemeinfrei), gebaut mit
// tools/build_basemap.py. Format siehe dort.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

enum LayerKind { coast, border, state, lake, river }

class MapLayer {
  MapLayer(this.kind, this.lines, this.boxes);
  final LayerKind kind;

  /// Je Linie: Mercator-x/y abwechselnd (0..1).
  final List<Float32List> lines;

  /// Je Linie: minX, minY, maxX, maxY.
  final Float32List boxes;
}

class Place {
  const Place(this.x, this.y, this.minZoom, this.title, this.name);
  final double x, y, minZoom;

  /// Name wie geschrieben und ganz klein.
  final String title, name;
}

double mercX(double lon) => (lon + 180) / 360;

double mercY(double lat) {
  final l = lat.clamp(-85.0, 85.0) * math.pi / 180;
  return (1 - math.log(math.tan(l) + 1 / math.cos(l)) / math.pi) / 2;
}

double lonOf(double x) => x * 360 - 180;

double latOf(double y) => math.atan(_sinh(math.pi * (1 - 2 * y))) * 180 / math.pi;

double _sinh(double v) => (math.exp(v) - math.exp(-v)) / 2;

class BaseMap {
  BaseMap(this.layers, this.places);
  final List<MapLayer> layers;

  /// Nach minZoom aufsteigend sortiert.
  final List<Place> places;

  static BaseMap? _cached;

  static Future<BaseMap> load([AssetBundle? bundle]) async =>
      _cached ??= parse((await (bundle ?? rootBundle).load('assets/map/base.ogm')).buffer.asUint8List());

  static BaseMap parse(Uint8List b) {
    if (b.length < 5 || String.fromCharCodes(b.sublist(0, 4)) != 'OGM1') throw const FormatException('keine og-karte');
    final bd = ByteData.sublistView(b);
    var p = 4;
    int varint() {
      var v = 0, s = 0;
      while (true) {
        final x = b[p++];
        v += (x & 0x7f) * (1 << s);
        if (x < 0x80) return v;
        s += 7;
      }
    }

    // ohne ^ und negative Bitmasken: im Browser (JavaScript) waeren die vorzeichenlos
    int zz(int v) => v.isOdd ? -((v + 1) ~/ 2) : v ~/ 2;
    final nLayers = b[p++];
    final layers = <MapLayer>[];
    for (var l = 0; l < nLayers; l++) {
      final kind = b[p++];
      final n = bd.getUint32(p);
      p += 4;
      final lines = <Float32List>[];
      final boxes = Float32List(n * 4);
      for (var i = 0; i < n; i++) {
        final m = varint();
        final pts = Float32List(m * 2);
        var lat = 0, lon = 0;
        var x0 = 2.0, y0 = 2.0, x1 = -1.0, y1 = -1.0;
        for (var j = 0; j < m; j++) {
          lat += zz(varint());
          lon += zz(varint());
          final x = mercX(lon / 1e4), y = mercY(lat / 1e4);
          pts[j * 2] = x;
          pts[j * 2 + 1] = y;
          x0 = math.min(x0, x);
          y0 = math.min(y0, y);
          x1 = math.max(x1, x);
          y1 = math.max(y1, y);
        }
        lines.add(pts);
        boxes
          ..[i * 4] = x0
          ..[i * 4 + 1] = y0
          ..[i * 4 + 2] = x1
          ..[i * 4 + 3] = y1;
      }
      layers.add(MapLayer(LayerKind.values[(kind - 1).clamp(0, LayerKind.values.length - 1)], lines, boxes));
    }
    final nPlaces = bd.getUint32(p);
    p += 4;
    final places = <Place>[];
    for (var i = 0; i < nPlaces; i++) {
      final lat = bd.getInt32(p) / 1e4, lon = bd.getInt32(p + 4) / 1e4;
      final mz = b[p + 8] / 10;
      final len = b[p + 9];
      final name = String.fromCharCodes(b.sublist(p + 10, p + 10 + len));
      p += 10 + len;
      places.add(Place(mercX(lon), mercY(lat), mz, name, name.toLowerCase()));
    }
    return BaseMap(layers, places);
  }
}
