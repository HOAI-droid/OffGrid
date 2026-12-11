// Laender- und Bundesland-Umrisse (Natural Earth, gemeinfrei), gebaut mit
// tools/build_regions.py. Damit erkennt die App ohne Internet, wo ein Ort
// liegt, und waehlt die Kacheln fuer Kartenpakete.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../l10n/strings.dart';

enum Continent { africa, antarctica, asia, europe, northAmerica, oceania, seas, southAmerica }

/// Ein Land oder ein Bundesland/eine Provinz.
class Region {
  Region(this.index, this.names, this.rings, this.country);
  final int index;

  /// de en es fr pt tr
  final List<String> names;

  /// Je Ring: lat/lon abwechselnd (Grad).
  final List<Float64List> rings;

  /// Bei Bundeslaendern das Land, sonst null.
  final Country? country;

  late final (double, double, double, double) box = _box();

  (double, double, double, double) _box() {
    var s = 90.0, w = 180.0, n = -90.0, e = -180.0;
    for (final r in rings) {
      for (var i = 0; i < r.length; i += 2) {
        if (r[i] < s) s = r[i];
        if (r[i] > n) n = r[i];
        if (r[i + 1] < w) w = r[i + 1];
        if (r[i + 1] > e) e = r[i + 1];
      }
    }
    return (s, w, n, e);
  }

  /// Name in der App-Sprache (klein, wenn die App klein schreibt).
  String get name {
    final n = names[tr.lang.index];
    return normalCase ? n : n.toLowerCase();
  }

  bool contains(double lat, double lon) {
    final (s, w, n, e) = box;
    if (lat < s || lat > n || lon < w || lon > e) return false;
    var inside = false;
    for (final r in rings) {
      final m = r.length ~/ 2;
      for (var i = 0, j = m - 1; i < m; j = i++) {
        final yi = r[i * 2], xi = r[i * 2 + 1], yj = r[j * 2], xj = r[j * 2 + 1];
        if ((yi > lat) != (yj > lat) && lon < (xj - xi) * (lat - yi) / (yj - yi) + xi) inside = !inside;
      }
    }
    return inside;
  }

  /// Ueberschneidet sich der Umriss mit dem Rechteck (Grad)? Grob: Ecke oder
  /// Mitte innen, oder ein Umrisspunkt im Rechteck.
  bool touches(double s, double w, double n, double e) {
    final (bs, bw, bn, be) = box;
    if (n < bs || s > bn || e < bw || w > be) return false;
    if (contains((s + n) / 2, (w + e) / 2) || contains(s, w) || contains(s, e) || contains(n, w) || contains(n, e)) return true;
    for (final r in rings) {
      for (var i = 0; i < r.length; i += 2) {
        if (r[i] >= s && r[i] <= n && r[i + 1] >= w && r[i + 1] <= e) return true;
      }
    }
    return false;
  }
}

class Country extends Region {
  Country(int index, this.iso, this.continent, List<String> names, List<Float64List> rings) : super(index, names, rings, null);
  final String iso;
  final Continent continent;
}

class Regions {
  Regions(this.countries, this.states);
  final List<Country> countries;
  final List<Region> states;

  static Regions? _cached;

  static Future<Regions> load([AssetBundle? bundle]) async =>
      _cached ??= parse((await (bundle ?? rootBundle).load('assets/map/regions.ogr')).buffer.asUint8List());

  /// Land, in dem der Ort liegt (sonst null, z. B. auf dem Meer).
  Country? countryAt(double lat, double lon) {
    for (final c in countries) {
      if (c.contains(lat, lon)) return c;
    }
    return null;
  }

  /// Bundesland/Provinz am Ort.
  Region? stateAt(double lat, double lon, [Country? c]) {
    for (final s in states) {
      if ((c == null || s.country == c) && s.contains(lat, lon)) return s;
    }
    return null;
  }

  List<Country> of(Continent k) =>
      [for (final c in countries) if (c.continent == k && c.rings.isNotEmpty) c]..sort((a, b) => a.name.compareTo(b.name));

  static Regions parse(Uint8List b) {
    if (b.length < 6 || String.fromCharCodes(b.sublist(0, 4)) != 'OGR1') throw const FormatException('keine og-regionen');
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

    int zz(int v) => v.isOdd ? -((v + 1) ~/ 2) : v ~/ 2;
    List<String> names() => [
          for (var i = 0; i < 6; i++)
            () {
              final n = b[p++];
              final s = utf8.decode(b.sublist(p, p + n), allowMalformed: true);
              p += n;
              return s;
            }()
        ];
    List<Float64List> rings() {
      final n = varint();
      return [
        for (var r = 0; r < n; r++)
          () {
            final m = varint();
            final pts = Float64List(m * 2);
            var lat = 0, lon = 0;
            for (var j = 0; j < m; j++) {
              lat += zz(varint());
              lon += zz(varint());
              pts[j * 2] = lat / 1e3;
              pts[j * 2 + 1] = lon / 1e3;
            }
            return pts;
          }()
      ];
    }

    final nc = bd.getUint16(p);
    p += 2;
    final countries = <Country>[];
    for (var i = 0; i < nc; i++) {
      final iso = String.fromCharCodes(b.sublist(p, p + 2));
      final k = b[p + 2];
      p += 3;
      final n = names();
      countries.add(Country(i, iso, Continent.values[k.clamp(0, Continent.values.length - 1)], n, rings()));
    }
    final ns = bd.getUint16(p);
    p += 2;
    final states = <Region>[];
    for (var i = 0; i < ns; i++) {
      final c = bd.getUint16(p);
      p += 2;
      final n = names();
      states.add(Region(i, n, rings(), countries[c]));
    }
    return Regions(countries, states);
  }
}
