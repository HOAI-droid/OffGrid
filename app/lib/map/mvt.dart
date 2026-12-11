// Liest Vektorkacheln (Mapbox Vector Tile 2.1, Protobuf) ohne Bibliothek.
// Quelle der Kacheln: OpenFreeMap (OpenMapTiles-Schema, Daten (c) OpenStreetMap).
import 'dart:convert';
import 'dart:typed_data';

class MvtFeature {
  MvtFeature(this.type, this.props, this.geometry);

  /// 1 Punkt, 2 Linie, 3 Flaeche
  final int type;
  final Map<String, Object> props;

  /// Teile (Linien, Ringe oder Punkte) mit x/y abwechselnd in Kachel-Einheiten.
  final List<Int32List> geometry;

  String? str(String k) => props[k] is String ? props[k] as String : null;
  num? number(String k) => props[k] is num ? props[k] as num : null;
}

class MvtLayer {
  MvtLayer(this.name, this.extent, this.features);
  final String name;
  final int extent;
  final List<MvtFeature> features;
}

class _Pb {
  _Pb(this.b, [this.p = 0, int? end]) : end = end ?? b.length;
  final Uint8List b;
  int p;
  final int end;

  bool get more => p < end;

  int varint() {
    var v = 0, s = 0;
    while (true) {
      final x = b[p++];
      // ohne Bitschieben ueber 32: im Browser waeren Zahlen sonst abgeschnitten
      v += (x & 0x7f) * _pow2(s);
      if (x < 0x80) return v;
      s += 7;
    }
  }

  static int _pow2(int s) => s < 31 ? 1 << s : (1 << 30) * (1 << (s - 30));

  /// Laenge-begrenztes Feld: [start, ende).
  (int, int) span() {
    final n = varint();
    final s = p;
    p += n;
    return (s, p);
  }

  void skip(int wire) {
    switch (wire) {
      case 0:
        varint();
      case 1:
        p += 8;
      case 2:
        span();
      case 5:
        p += 4;
      default:
        throw const FormatException('kachel: unbekannter typ');
    }
  }
}

int _zz(int v) => v.isOdd ? -((v + 1) ~/ 2) : v ~/ 2;

/// Alle Ebenen einer Kachel; [only] begrenzt auf diese Ebenen (schneller).
List<MvtLayer> decodeMvt(Uint8List bytes, {Set<String>? only}) {
  final pb = _Pb(bytes);
  final out = <MvtLayer>[];
  while (pb.more) {
    final key = pb.varint();
    if (key >> 3 == 3 && key & 7 == 2) {
      final (s, e) = pb.span();
      final l = _layer(bytes, s, e, only);
      if (l != null) out.add(l);
    } else {
      pb.skip(key & 7);
    }
  }
  return out;
}

MvtLayer? _layer(Uint8List b, int s, int e, Set<String>? only) {
  // erst Name, Schluessel, Werte und Ausdehnung, dann die Merkmale
  final pb = _Pb(b, s, e);
  var name = '';
  var extent = 4096;
  final keys = <String>[];
  final values = <Object>[];
  final feats = <(int, int)>[];
  while (pb.more) {
    final key = pb.varint();
    final f = key >> 3, w = key & 7;
    if (f == 1 && w == 2) {
      final (a, z) = pb.span();
      name = utf8.decode(b.sublist(a, z), allowMalformed: true);
      if (only != null && !only.contains(name)) return null;
    } else if (f == 2 && w == 2) {
      feats.add(pb.span());
    } else if (f == 3 && w == 2) {
      final (a, z) = pb.span();
      keys.add(utf8.decode(b.sublist(a, z), allowMalformed: true));
    } else if (f == 4 && w == 2) {
      final (a, z) = pb.span();
      values.add(_value(b, a, z));
    } else if (f == 5 && w == 0) {
      extent = pb.varint();
    } else {
      pb.skip(w);
    }
  }
  final out = <MvtFeature>[];
  for (final (a, z) in feats) {
    final fp = _Pb(b, a, z);
    var type = 0;
    final props = <String, Object>{};
    var geom = const <Int32List>[];
    while (fp.more) {
      final key = fp.varint();
      final f = key >> 3, w = key & 7;
      if (f == 2 && w == 2) {
        final (ta, tz) = fp.span();
        final tp = _Pb(b, ta, tz);
        while (tp.more) {
          final k = tp.varint(), v = tp.varint();
          if (k < keys.length && v < values.length) props[keys[k]] = values[v];
        }
      } else if (f == 3 && w == 0) {
        type = fp.varint();
      } else if (f == 4 && w == 2) {
        final (ga, gz) = fp.span();
        geom = _geometry(b, ga, gz);
      } else {
        fp.skip(w);
      }
    }
    if (type >= 1 && type <= 3) out.add(MvtFeature(type, props, geom));
  }
  return MvtLayer(name, extent, out);
}

Object _value(Uint8List b, int s, int e) {
  final pb = _Pb(b, s, e);
  final bd = ByteData.sublistView(b);
  Object v = '';
  while (pb.more) {
    final key = pb.varint();
    final f = key >> 3, w = key & 7;
    switch (f) {
      case 1 when w == 2:
        final (a, z) = pb.span();
        v = utf8.decode(b.sublist(a, z), allowMalformed: true);
      case 2 when w == 5:
        v = bd.getFloat32(pb.p, Endian.little);
        pb.p += 4;
      case 3 when w == 1:
        v = bd.getFloat64(pb.p, Endian.little);
        pb.p += 8;
      case 4 || 5 when w == 0:
        v = pb.varint();
      case 6 when w == 0:
        v = _zz(pb.varint());
      case 7 when w == 0:
        v = pb.varint() != 0;
      default:
        pb.skip(w);
    }
  }
  return v;
}

List<Int32List> _geometry(Uint8List b, int s, int e) {
  final pb = _Pb(b, s, e);
  final parts = <Int32List>[];
  var cur = <int>[];
  var x = 0, y = 0;
  while (pb.more) {
    final c = pb.varint();
    final cmd = c & 7, n = c >> 3;
    if (cmd == 1) {
      // neuer Teil (Linie/Ring) oder mehrere Punkte
      for (var i = 0; i < n; i++) {
        if (cur.isNotEmpty) parts.add(Int32List.fromList(cur));
        x += _zz(pb.varint());
        y += _zz(pb.varint());
        cur = [x, y];
      }
    } else if (cmd == 2) {
      for (var i = 0; i < n; i++) {
        x += _zz(pb.varint());
        y += _zz(pb.varint());
        cur
          ..add(x)
          ..add(y);
      }
    } else if (cmd == 7) {
      // Ring schliessen
      if (cur.length >= 2) cur.addAll([cur[0], cur[1]]);
    } else {
      break;
    }
  }
  if (cur.isNotEmpty) parts.add(Int32List.fromList(cur));
  return parts;
}
