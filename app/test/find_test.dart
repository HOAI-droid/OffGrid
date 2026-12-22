import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/map/basemap.dart';
import 'package:offgrid/map/find.dart';
import 'package:offgrid/map/maps.dart';
import 'package:offgrid/map/pack.dart';
import 'package:offgrid/map/regions.dart';
import 'package:offgrid/screens/find.dart';
import 'package:offgrid/screens/shell.dart' show NavBar;
import 'package:material_ui/material_ui.dart' show EditableText, SizedBox;

import 'app_test.dart' show loadFonts, phone, frames, done, tapSeen;
import 'fake_backend.dart';
import 'fake_tiles.dart';
import 'finders.dart';

/// Luisenplatz in Darmstadt.
const lat = 49.8725, lon = 8.6512;

void main() {
  late BaseMap base;
  setUpAll(() async {
    await loadFonts();
    setLang(Lang.de);
    base = await BaseMap.load();
  });
  tearDown(() => setLang(Lang.de));

  final bytes = File('test/fixtures/darmstadt.ogk').readAsBytesSync();
  Future<MapFinder> finder({List<MapPack>? packs, double at = lat}) async {
    final f = MapFinder(base: base, packs: packs ?? [MapPack.parse(bytes)], lat: at, lon: lon);
    await f.prepare(() {});
    return f;
  }

  test('schreibweisen: umlaute, ß, str., punkte und akzente', () {
    expect(foldName('Müller-Str. 5'), 'muller strasse 5');
    expect(foldName('Rheinstraße'), foldName('rheinstrasse'));
    expect(foldName('Rheinstr.'), 'rheinstrasse');
    expect(foldName('Hôpital  Saint-Étienne'), 'hopital saint etienne');
    expect(foldName('İstiklâl Cd.'), 'istiklal cd');
    expect(foldName('Straßburg'), 'strassburg');
  });

  test('nur namen lesen findet dasselbe wie das ganze lesen', () {
    final p = MapPack.parse(bytes);
    for (var i = 0; i < p.tiles; i++) {
      final t = p.tile(i);
      final pts = <String>[], streets = <String>[];
      p.scan(i, onPoint: (k, x, y, n) => pts.add('$k $x $y $n'), onStreet: (c, x, y, n) => streets.add('$c $n'));
      expect(pts, [for (final q in t.points) '${q.kind} ${q.x} ${q.y} ${q.name}']);
      expect(streets, [for (final n in t.names) if (!n.ref && n.cls != PK.river && n.cls != PK.stream) '${n.cls} ${n.name}']);
      final only = <String>[];
      p.scan(i, onPoint: (k, x, y, n) => only.add('$k $x $y $n'));
      expect(only, pts);
    }
  });

  test('art in jeder sprache, auch mit anderen woertern', () {
    for (final (l, w, k) in [
      (Lang.de, 'apo', PK.pharmacy),
      (Lang.de, 'klo', PK.toilets),
      (Lang.de, 'klinik', PK.hospital),
      (Lang.de, 'trinkwasser', PK.drinkingWater),
      (Lang.en, 'pharm', PK.pharmacy),
      (Lang.es, 'farmacia', PK.pharmacy),
      (Lang.fr, 'eau', PK.drinkingWater),
      (Lang.pt, 'agua', PK.drinkingWater),
      (Lang.tr, 'eczane', PK.pharmacy),
    ]) {
      setLang(l);
      expect(categoryOf(w), k, reason: '$l $w');
    }
    setLang(Lang.de);
    expect(categoryOf('a'), isNull);
    expect(categoryOf('luisenplatz'), isNull);
    for (final l in Lang.values) {
      setLang(l);
      expect(tr.findWords.length, tr.legendPoi.length);
    }
  });

  test('in der naehe: das naechste jeder art, wirklich das naechste', () async {
    final f = await finder();
    final near = f.nearest(nearKinds);
    expect(near.map((h) => h.spot.kind), containsAllInOrder([PK.hospital, PK.pharmacy, PK.toilets]));
    final p = MapPack.parse(bytes);
    for (final h in near) {
      for (var i = 0; i < p.tiles; i++) {
        if (p.tileAt(i).$1 != 14) continue;
        for (final q in p.tile(i).points.where((q) => q.kind == h.spot.kind)) {
          expect(distanceM(lat, lon, latOf(q.y), lonOf(q.x)), greaterThanOrEqualTo(h.m - .01));
        }
      }
    }
  });

  test('apotheken nach entfernung, jede nur einmal', () async {
    final r = (await finder()).find('apo');
    expect(r.category, PK.pharmacy);
    expect(r.nearest.length, greaterThan(4));
    expect(r.nearest.first.spot.name, 'Engel-Apotheke');
    expect(r.places, isEmpty, reason: 'apodi in brasilien ist nicht gemeint');
    for (var i = 1; i < r.nearest.length; i++) {
      expect(r.nearest[i].m, greaterThanOrEqualTo(r.nearest[i - 1].m));
    }
    expect(r.spots.any((h) => h.spot.kind == PK.pharmacy), isFalse, reason: 'steht schon oben');
  });

  test('strassen: schreibweise egal, mit hausnummer, mit ort', () async {
    final f = await finder();
    for (final q in ['Hügelstraße', 'huegelstr', 'hugelstr.', 'Hügelstraße 12a', 'hügelstraße darmstadt', 'darmstadt hügelstraße']) {
      final r = f.find(q);
      expect(r.streets.map((h) => h.spot.name), contains('Hügelstraße'), reason: q);
      expect(r.streets.firstWhere((h) => h.spot.name == 'Hügelstraße').town, 'darmstadt', reason: q);
      expect(r.streets.where((h) => h.spot.name == 'Hügelstraße'), hasLength(1), reason: q);
    }
    final a = f.find('apotheke darmstadt');
    expect(a.category, PK.pharmacy);
    expect(a.nearest, isNotEmpty);
    expect(f.find('xqzw').isEmpty, isTrue);
    expect(f.find('h').isEmpty, isTrue, reason: 'ein buchstabe ist zu wenig');
  });

  test('ohne karte: orte der grundkarte, weltweit', () async {
    final f = await finder(packs: const []);
    expect(f.nearest(nearKinds), isEmpty);
    expect(f.exactAt(lat, lon), isFalse);
    expect(f.find('paris').places.first.spot.name, 'Paris');
    expect(f.find('munich').places.first.spot.name, 'Munich');
    expect(f.find('rheinstraße mainz').at?.name, 'Mainz', reason: 'umgebung anbieten');
    expect((await finder()).exactAt(lat, lon), isTrue);
  });

  test('landkarte: strassen nur um den ort herum', () async {
    final raw = File('test/fixtures/tiles/11_1073_695.pbf').readAsBytesSync();
    // dieselbe Kachel als Landkarte im Zoom 12
    final p = MapPack.parse(writePack(
        stage: PackStage.country,
        zoom: 12,
        created: DateTime(2026),
        source: 'x',
        names: List.filled(6, 'Land'),
        box: (49.0, 8.0, 50.0, 9.0),
        chunks: [(12, 2146, 1391, convertTile(File('test/fixtures/tiles/14_8585_5565.pbf').readAsBytesSync(), 12)), (12, 2100, 1391, convertTile(raw, 12))]));
    expect((await spotsOf(p)).any((s) => s.street), isFalse);
    final near = await finder(packs: [p]);
    expect(near.find('straße').streets, isNotEmpty);
    expect(near.exactAt(lat, lon), isFalse);
    final far = await finder(packs: [p], at: 52);
    expect(far.find('straße').streets, isEmpty);
  });

  test('ort als nachricht: hin und zurueck, sonst gewoehnlicher text', () {
    const n = PlaceNote('engel-apotheke · apotheke', 49.8731, -8.6521);
    expect(n.text, 'engel-apotheke · apotheke\ngeo:49.87310,-8.65210');
    final b = PlaceNote.of(n.text)!;
    expect((b.name, b.lat, b.lon), ('engel-apotheke · apotheke', 49.8731, -8.6521));
    for (final t in ['hallo', 'geo:1.0,2.0', 'a\ngeo:99.0,2.0', 'a\ngeo:9.0,2.0 b', 'a\nb\ngeo:9.0,2.0']) {
      expect(PlaceNote.of(t), isNull, reason: t);
    }
  });

  Future<(ChatStore, MapsService)> app(WidgetTester t, {bool pack = true}) async {
    await phone(t);
    final maps = MapsService(store: MemPackStore(), source: FakeTiles(), kv: MemStore());
    await t.runAsync(() async {
      await Regions.load();
      await maps.init();
      if (pack) await maps.import(Stream.value(bytes));
    });
    final store = ChatStore(FakeBackend(), autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
    store.here = (lat: lat, lon: lon, acc: 8.0);
    await t.pumpWidget(OffGridApp(session: Session.fixed(store, maps: maps), stage: Stage.app));
    await t.pump();
    await t.tap(findText(NavBar.label(tr.tabs[1])));
    await frames(t, 4);
    return (store, maps);
  }

  testWidgets('karte: suchen, treffer zeigen, an ben schicken', (t) async {
    final (store, _) = await app(t);
    await t.tap(findText('[suchen]'));
    await frames(t, 24);
    expect(findText('krankenhaus'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map_find.png'));

    await t.enterText(find.byType(EditableText), 'apo');
    await frames(t, 24);
    expect(findText('engel-apotheke'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map_find_apo.png'));

    await t.tap(findText('engel-apotheke'));
    await frames(t, 24);
    expect(store.found?.name, 'engel-apotheke');
    expect(findText('+ engel-apotheke'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map_found.png'));

    // schicken: beim anderen eine Karte, die auf die Landkarte fuehrt
    await t.tap(findText('[ SENDEN ]'));
    await frames(t, 4);
    await t.tap(findText('ben#b31c'));
    await frames(t, 4);
    final m = store.of(1).last;
    expect(m.place?.name, 'engel-apotheke · apotheke');
    expect(m.summary, 'engel-apotheke · apotheke');
    await t.tap(findText('X'));
    await frames(t, 2);
    expect(store.found, isNull);
    store.openChat(1);
    await frames(t, 24);
    expect(findTextContaining('ENGEL-APOTHEKE'), findsWidgets);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chat_place.png'));
    done();
  });

  testWidgets('andere umgebung laden: ort suchen, antippen, laden', (t) async {
    final (store, _) = await app(t);
    await t.tap(findText('[suchen]'));
    await frames(t, 4);
    await t.enterText(find.byType(EditableText), 'apo');
    await frames(t, 4);
    await tapSeen(t, findText('[ andere umgebung laden ]'));
    await t.enterText(find.byType(EditableText), 'mainz');
    await frames(t, 4);
    await tapSeen(t, findText('mainz'));
    await frames(t, 24);
    expect(store.mapLoadAt, isNotNull);
    expect(findTextContaining('offline-karten'), findsWidgets);
    done();
  });

  testWidgets('ohne genaue karte: kein leeres versprechen, laden anbieten', (t) async {
    await app(t, pack: false);
    await t.tap(findText('[suchen]'));
    await frames(t, 4);
    expect(findText('krankenhaus'), findsNothing);
    expect(findText('[ genaue umgebung laden ]'), findsOneWidget);
    await t.enterText(find.byType(EditableText), 'mainz');
    await frames(t, 4);
    expect(findText('[ umgebung mainz laden ]'), findsOneWidget);
    done();
  });

  testWidgets('kopfzeile und suche passen in jeder sprache, auch mit grosser schrift', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.25;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final l in Lang.values) {
      setLang(l);
      final (store, _) = await app(t);
      await t.tap(findText('[${tr.mapSearch}]'));
      await frames(t, 4);
      expect(findText(tr.legendPoi.first), findsOneWidget, reason: '$l');
      await t.enterText(find.byType(EditableText), tr.legendPoi[4]);
      await frames(t, 4);
      await tapSeen(t, findText('engel-apotheke'));
      await frames(t, 4);
      expect(store.found, isNotNull);
      await t.pumpWidget(const SizedBox());
    }
    done();
  });
}
