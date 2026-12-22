// Suche in den geladenen Karten, ganz ohne Netz: Orte, Strassen und wichtige
// Stellen, dazu das Naechste jeder Art. Siehe PROTOKOLL 8.3.
import 'dart:math' as math;

import '../backend/attach.dart' show distanceM;
import '../l10n/strings.dart';
import 'basemap.dart';
import 'map_scene.dart' show poiSigns;
import 'maps_stub.dart' if (dart.library.io) 'maps_io.dart' as platform;
import 'pack.dart';

/// Ort, Strasse ([PK.name]) oder Stelle aus einer Karte.
class Spot {
  Spot(this.kind, this.x, this.y, this.name) : key = foldName(name);
  final int kind;

  /// Mercator 0..1.
  final double x, y;
  final String name;

  /// Vergleichsform des Namens, siehe [foldName].
  final String key;

  double get lat => latOf(y);
  double get lon => lonOf(x);
  bool get street => kind == PK.name;
  bool get place => kind >= PK.city && kind <= PK.waterName;

  /// `Apotheke`, `Straße`, `Dorf` ...
  String get kindLabel {
    if (street) return tr.findStreet;
    if (place) return tr.findPlaceKinds[kind - PK.city];
    final i = poiSigns.indexWhere((s) => s.kind == kind);
    return i < 0 ? '' : tr.legendPoi[i];
  }

  /// Name, wie er in der App steht; ohne Namen die Art.
  String get label => name.isEmpty ? kindLabel : inCase(name);
}

/// Ein Treffer mit Entfernung.
class Hit {
  Hit(this.spot, this.m, [this.town]);
  final Spot spot;

  /// Luftlinie in Metern.
  final double m;

  /// Ort dazu, falls bekannt (bei Strassen und Ortsteilen).
  final String? town;
}

class FindResult {
  FindResult({this.category, this.nearest = const [], this.places = const [], this.streets = const [], this.spots = const [], this.at});

  /// Gesuchte Art ("apo" -> Apotheke) und ihre naechsten Stellen.
  final int? category;
  final List<Hit> nearest, places, streets, spots;

  /// Der Ort, der genau so in der Eingabe steht ("apotheke mainz" -> Mainz),
  /// auch wenn es dort noch keine Treffer gibt.
  final Spot? at;

  bool get isEmpty => nearest.isEmpty && places.isEmpty && streets.isEmpty && spots.isEmpty;
}

// ---- Vergleichen ----

const _from = 'àáâãäåāăąçćčďđèéêëēėęěğìíîïīįıłñńňòóôõöøōőŕřśšşșťţțùúûüūůűųýÿžźż';
const _to = 'aaaaaaaaacccddeeeeeeeegiiiiiiilnnnoooooooorrsssstttuuuuuuuuyyzzz';
final _plain = {for (var i = 0; i < _from.length; i++) _from.codeUnitAt(i): _to[i]};
final _other = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
final _str = RegExp(r'str(?= |$)');

/// Klein, ohne Umlaute und Akzente, ß als ss, `Str.` ausgeschrieben, nur
/// einfache Leerzeichen: "Müller-Str. 5" -> "muller strasse 5".
String foldName(String s) {
  final b = StringBuffer();
  for (final c in s.toLowerCase().codeUnits) {
    if (c < 0x80) {
      b.writeCharCode(c);
    } else if (c == 0xdf) {
      b.write('ss');
    } else if (c == 0xe6) {
      b.write('ae');
    } else if (c == 0x153) {
      b.write('oe');
    } else if (c == 0x307) {
      // Punkt, der beim Kleinschreiben von İ uebrig bleibt
    } else {
      final p = _plain[c];
      p == null ? b.writeCharCode(c) : b.write(p);
    }
  }
  final r = b.toString().replaceAll(_other, ' ').trim();
  return r.contains('str') ? r.replaceAll(_str, 'strasse') : r;
}

/// Eine Eingabe, auch in der Schreibweise mit ae, oe, ue.
class _Query {
  _Query(String text) : this.of(foldName(text));
  _Query.of(String q) : forms = {q, q.replaceAll('ae', 'a').replaceAll('oe', 'o').replaceAll('ue', 'u')}.toList();
  final List<String> forms;

  String get text => forms.first;
  bool get empty => text.isEmpty;
  late final List<List<String>> _words = [for (final f in forms) f.split(' ')];

  /// 0 genau so, 1 faengt so an, 2 jedes Wort am Wortanfang, 3 kommt vor; null: nein.
  int? rank(String key) {
    int? best;
    for (var i = 0; i < forms.length; i++) {
      final r = _rank(forms[i], _words[i], key);
      if (r != null && (best == null || r < best)) best = r;
    }
    return best;
  }

  static int? _rank(String q, List<String> words, String key) {
    if (key.startsWith(q)) return key.length == q.length ? 0 : 1;
    var r = 2;
    for (final w in words) {
      final i = key.indexOf(w);
      if (i < 0) return null;
      if (i == 0 || key.codeUnitAt(i - 1) == 0x20 || key.contains(' $w')) continue;
      if (w.length < 3) return null;
      r = 3;
    }
    return r;
  }
}

/// Art zu einem Suchwort in der Sprache der App ("klo" -> Toilette), sonst null.
int? categoryOf(String query) {
  final q = _Query(query);
  if (q.text.length < 2) return null;
  int? best;
  var bestRank = 2;
  for (final (i, s) in poiSigns.indexed) {
    for (final w in [...tr.legendPoi[i].split(','), ...tr.findWords[i].split(',')]) {
      final r = q.rank(foldName(w));
      if (r != null && r < bestRank) {
        best = s.kind;
        bestRank = r;
      }
    }
  }
  return best;
}

// ---- Verzeichnis ----

/// Alle Orte und Stellen eines Pakets, mit [streets] auch die Strassen.
List<Spot> indexPack(MapPack p, {required bool streets}) {
  final out = <Spot>[];
  for (var i = 0; i < p.tiles; i++) {
    if (p.tileAt(i).$1 != p.levels.last) continue;
    p.scan(i, onPoint: (k, x, y, n) => out.add(Spot(k, x, y, n)), onStreet: streets ? _streets(out) : null);
  }
  return out;
}

/// Lange Strassen stehen vielfach in einer Kachel; eine Stelle je halber Kilometer genuegt.
ScanStreet _streets(List<Spot> out) {
  final seen = <(String, int, int)>{};
  return (_, x, y, n) {
    if (seen.add((n, (x * 80000).floor(), (y * 80000).floor()))) out.add(Spot(PK.name, x, y, n));
  };
}

final _index = Expando<Future<List<Spot>>>();

/// Verzeichnis eines Pakets; wird einmal je App-Start gebaut.
Future<List<Spot>> spotsOf(MapPack p) => _index[p] ??= () async {
      final streets = p.stage == PackStage.area;
      final path = p.path;
      return path == null ? indexPack(p, streets: streets) : await platform.indexAside(path, streets);
    }();

double metersTo(Spot s, double lat, double lon) => distanceM(lat, lon, s.lat, s.lon);

/// Durchsucht Grundkarte und geladene Pakete von einem Ort aus.
class MapFinder {
  MapFinder({required this.base, required this.packs, required this.lat, required this.lon});
  final BaseMap base;
  final List<MapPack> packs;

  /// Von hier wird gemessen: eigener Standort oder Kartenmitte.
  final double lat, lon;

  /// Genaue Pakete zuerst.
  final _spots = <Spot>[];
  late final List<Spot> _towns = [
    for (final p in base.places) Spot(p.minZoom < 6 ? PK.city : PK.town, p.x, p.y, p.title),
  ];

  /// Fertig, wenn alle Pakete durchgesehen sind.
  bool ready = false;

  /// Pakete nacheinander durchsehen; [progress] nach jedem.
  Future<void> prepare(void Function() progress) async {
    for (final p in packs) {
      try {
        _spots.addAll(await spotsOf(p));
      } catch (_) {
        // Paket inzwischen geloescht oder kaputt: ohne es suchen
      }
      progress();
    }
    ready = true;
    progress();
  }

  /// Gibt es hier die genaue Umgebungskarte (Apotheken, alle Strassen)?
  bool exactAt(double lat, double lon) => exactPack(packs, lat, lon) != null;

  /// Das Naechste jeder Art aus [kinds] (nur, was es gibt).
  List<Hit> nearest(List<int> kinds) {
    final best = <int, Hit>{};
    for (final s in _spots) {
      if (s.kind < PK.hospital || !kinds.contains(s.kind)) continue;
      final m = metersTo(s, lat, lon);
      final b = best[s.kind];
      if (b == null || m < b.m) best[s.kind] = Hit(s, m);
    }
    return [for (final k in kinds) ?best[k]];
  }

  FindResult find(String text) {
    final q = _Query(text);
    if (q.text.length < 2) return FindResult();
    final all = _search(q, categoryOf(text), lat, lon, near: 12000, at: _place(q));
    if (all.at != null || all.places.any((h) => q.rank(h.spot.key)! < 2)) return all;
    // "rheinstraße mainz", "apotheke mainz": den Ort abtrennen und dort suchen
    final words = q.text.split(' ');
    Spot? named;
    for (var n = words.length - 1; n > 0; n--) {
      for (final last in [true, false]) {
        final town = _Query.of((last ? words.sublist(words.length - n) : words.sublist(0, n)).join(' '));
        final rest = (last ? words.sublist(0, words.length - n) : words.sublist(n)).join(' ');
        final at = _place(town);
        if (at == null) continue;
        named ??= at;
        final r = _search(_Query.of(rest), categoryOf(rest), at.lat, at.lon, near: at.kind == PK.city ? 12000 : 5000, only: true, at: at);
        if (!r.isEmpty) return r;
      }
    }
    // Hausnummern stehen nicht in der Karte
    final plain = words.where((w) => !RegExp(r'^\d+[a-z]?$').hasMatch(w)).join(' ');
    if (all.isEmpty && plain.isNotEmpty && plain != q.text) return find(plain);
    return all.isEmpty ? FindResult(at: named) : all;
  }

  /// Genau dieser Ort, der groesste und dann der naechste.
  Spot? _place(_Query q) {
    Spot? best;
    var score = double.infinity;
    for (final s in _spots.followedBy(_towns)) {
      if (!s.place || s.kind == PK.waterName) continue;
      final r = q.rank(s.key);
      if (r != 0) continue;
      final m = metersTo(s, lat, lon) * const [1, 3, 9, 9][s.kind - PK.city];
      if (m < score) {
        score = m;
        best = s;
      }
    }
    return best;
  }

  /// [near]: so weit werden Strassen in groben Paketen gesucht (Meter);
  /// [only]: auch alles andere nur in diesem Umkreis.
  FindResult _search(_Query q, int? category, double lat, double lon, {required double near, bool only = false, Spot? at}) {
    final cat = <Hit>[], places = <(int, Hit)>[], streets = <(int, Hit)>[], spots = <(int, Hit)>[];
    void take(Spot s) {
      final isCat = s.kind == category;
      final r = isCat ? 0 : (s.key.isEmpty ? null : q.rank(s.key));
      if (r == null) return;
      final h = Hit(s, metersTo(s, lat, lon));
      if (only && h.m > near) return;
      // "apo" meint die Apotheke, nicht Apodi in Brasilien
      if (category != null && s.place && r > 0 && h.m > 100000) return;
      if (isCat) {
        cat.add(h);
      } else {
        (s.street
                ? streets
                : s.place
                    ? places
                    : spots)
            .add((r, h));
      }
    }

    _spots.forEach(take);
    _towns.forEach(take);
    for (final p in packs) {
      if (p.stage != PackStage.area) _streetsNear(p, lat, lon, near).forEach(take);
    }
    cat.sort((a, b) => a.m.compareTo(b.m));
    // gleich gut: die groessere Stadt, dann das Naehere
    places.sort((a, b) => a.$1 != b.$1
        ? a.$1.compareTo(b.$1)
        : a.$2.spot.kind != b.$2.spot.kind
            ? a.$2.spot.kind.compareTo(b.$2.spot.kind)
            : a.$2.m.compareTo(b.$2.m));
    int byDistance((int, Hit) a, (int, Hit) b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.m.compareTo(b.$2.m);
    streets.sort(byDistance);
    spots.sort(byDistance);
    // gemessen wird immer von mir aus, auch wenn woanders gesucht wurde
    List<Hit> out(Iterable<Hit> l, int most, double same) => [
          for (final h in _once(l, most, same))
            Hit(h.spot, metersTo(h.spot, this.lat, this.lon), h.spot.street || h.spot.kind == PK.suburb ? _townOf(h.spot) : null)
        ];
    return FindResult(
      category: category,
      at: at,
      nearest: out(cat, 12, 60),
      places: out(places.map((e) => e.$2), 8, 4000),
      streets: out(streets.map((e) => e.$2), 12, 2500),
      spots: out(spots.map((e) => e.$2), 12, 200),
    );
  }

  /// Dasselbe aus mehreren Karten oder Kacheln nur einmal.
  List<Hit> _once(Iterable<Hit> sorted, int most, double same) {
    final out = <Hit>[];
    for (final h in sorted) {
      if (out.length >= most) break;
      if (!out.any((o) => o.spot.key == h.spot.key && metersTo(o.spot, h.spot.lat, h.spot.lon) < same)) out.add(h);
    }
    return out;
  }

  String? _townOf(Spot s) {
    Spot? best;
    var bd = double.infinity;
    for (final t in _spots.followedBy(_towns)) {
      if (t.kind < PK.city || t.kind > PK.village || identical(t, s)) continue;
      final dx = t.x - s.x, dy = t.y - s.y, d = (dx * dx + dy * dy) * const [1, 4, 9][t.kind - PK.city];
      if (d < bd) {
        bd = d;
        best = t;
      }
    }
    return best == null || metersTo(best, s.lat, s.lon) > 20000 ? null : best.label;
  }

  final _streetCache = <(MapPack, int, int, double), List<Spot>>{};

  /// Strassen in Land- und Laenderkarten: nur um einen Ort herum, das ganze
  /// Land waeren Hunderttausende.
  List<Spot> _streetsNear(MapPack p, double lat, double lon, double m) {
    final x = mercX(lon), y = mercY(lat);
    return _streetCache[(p, (x * 1e6).round(), (y * 1e6).round(), m)] ??= () {
      if (_streetCache.length > 6) _streetCache.remove(_streetCache.keys.first);
      final out = <Spot>[];
      if (p.levels.isEmpty) return out;
      final r = m / (40075017 * math.cos(lat * math.pi / 180));
      for (final i in p.visible(p.levels.last, x - r, y - r, x + r, y + r)) {
        p.scan(i, onStreet: _streets(out));
      }
      return out;
    }();
  }
}

/// Genaue Umgebungskarte, die diesen Ort enthaelt.
MapPack? exactPack(List<MapPack> packs, double lat, double lon) {
  for (final p in packs) {
    final (s, w, n, e) = p.box;
    if (p.stage == PackStage.area && !p.old && lat > s && lat < n && lon > w && lon < e) return p;
  }
  return null;
}
