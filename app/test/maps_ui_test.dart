import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'finders.dart';

import 'package:material_ui/material_ui.dart' show EditableText;
import 'package:offgrid/ascii/widgets.dart' show OgTick;
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/main.dart';
import 'package:offgrid/map/basemap.dart';
import 'package:offgrid/map/maps.dart';
import 'package:offgrid/map/pack.dart';
import 'package:offgrid/map/regions.dart';
import 'package:offgrid/l10n/strings.dart';

import 'app_test.dart' show loadFonts, phone, frames, done, tapSeen;
import 'fake_backend.dart';
import 'fake_tiles.dart';

void main() {
  setUpAll(() async {
    await loadFonts();
    setLang(Lang.de);
  });

  /// Kartendienst mit fertigem Darmstadt-Paket (echte Kacheln, umgewandelt).
  Future<MapsService> withPack(WidgetTester t) async {
    final m = MapsService(store: MemPackStore(), source: FakeTiles(), kv: MemStore(), clock: () => DateTime.utc(2026, 12, 11));
    await t.runAsync(() async {
      await m.init();
      await m.start(
        MapRequest(stage: PackStage.area, key: 'a:49.872,8.651', names: List.filled(6, 'Darmstadt'), box: (49.86, 8.64, 49.88, 8.66)),
      );
      await until(() => m.jobs.isEmpty);
    });
    return m;
  }

  testWidgets('einrichtung: nach dem namen karte waehlen oder ueberspringen', (t) async {
    await phone(t);
    await t.runAsync(() async {
      await BaseMap.load();
      await Regions.load();
    });
    final maps = MapsService(store: MemPackStore(), source: FakeTiles(), kv: MemStore());
    final store = ChatStore(FakeBackend(), autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
    await t.pumpWidget(
      OffGridApp(
        session: Session.fixed(store, maps: maps),
        stage: Stage.setup,
        setupDone: false,
      ),
    );
    await t.pump();
    await t.enterText(find.byType(EditableText), 'anna');
    await t.ensureVisible(findText('[ gps: wo bin ich? ]'));
    await t.tap(findText('[ gps: wo bin ich? ]'));
    // GPS + Gebiete erkennen + Ortsname aus der Kachel
    for (var i = 0; i < 20 && findTextContaining('umgebung darmstadt').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(findTextContaining('umgebung darmstadt'), findsOneWidget);
    expect(findTextContaining('hessen'), findsWidgets);
    expect(findTextContaining('deutschland'), findsWidgets);
    await frames(t, 24);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/setup_map.png'));
    // nichts gewaehlt: ohne Karte fertig (spaeter unter karte > karten)
    await t.ensureVisible(findText(tr.finish));
    await t.tap(findText(tr.finish));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await frames(t, 3);
    expect(findText('[1:chats]'), findsOneWidget);
    expect(maps.jobs, isEmpty);
    done();
  });

  testWidgets('karte mit paket, karten verwalten', (t) async {
    await phone(t);
    await t.runAsync(() => BaseMap.load());
    final maps = await withPack(t);
    expect(maps.packs, hasLength(1));
    final store = ChatStore(FakeBackend(), autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
    store.here = (lat: 49.872, lon: 8.651, acc: 8.0);
    store.mapFocus = (lat: 49.872, lon: 8.651);
    await t.pumpWidget(
      OffGridApp(
        session: Session.fixed(store, maps: maps),
        stage: Stage.app,
      ),
    );
    await t.pump();
    // mapFocus oeffnet die Karte von selbst
    await frames(t, 4);
    expect(findText('[2:karte]'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map_pack.png'));

    // Karten verwalten: ich > einstellungen > offline-karten
    await t.tap(findText('[4:ich]'));
    await frames(t, 4);
    await tapSeen(t, findText(tr.settingsTitle));
    await frames(t, 4);
    expect(findText(tr.mapsCount(1)), findsOneWidget);
    await tapSeen(t, findText(tr.pageMaps));
    await frames(t, 24);
    expect(findTextContaining('offline-karten'), findsWidgets);
    expect(findTextContaining('umgebung darmstadt'), findsOneWidget);
    expect(findText('[ weitergeben ]'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/maps.png'));
    done();
  });

  testWidgets('hinweis auf der karte: genaue karte des landes laden oder ausblenden', (t) async {
    await phone(t);
    await t.runAsync(() async {
      await BaseMap.load();
      await Regions.load();
    });
    final maps = await withPack(t);
    final kv = MemStore();
    final store = ChatStore(FakeBackend(), autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
    store.here = (lat: 49.872, lon: 8.651, acc: 8.0);
    await t.pumpWidget(
      OffGridApp(
        session: Session.fixed(store, maps: maps, kv: kv),
        stage: Stage.app,
      ),
    );
    await t.pump();
    await t.tap(findText('[2:karte]'));
    await frames(t, 6);
    expect(findTextContaining('genaue karte fehlt: deutschland'), findsOneWidget);
    await t.tap(findText(tr.mapsGet));
    for (var i = 0; i < 20 && findTextContaining('umgebung darmstadt').evaluate().length < 2; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 50));
    }
    // ohne nochmal zu fragen, wo man ist; das land ist angehakt, die umgebung gibt es schon
    final ticks = t.widgetList<OgTick>(find.byType(OgTick)).where((w) => w.on).map((w) => w.label.toLowerCase());
    expect(ticks, contains('deutschland'));
    expect(ticks.where((l) => l.contains('umgebung')), isEmpty);

    // zurueck und ausblenden: bleibt weg
    await tapSeen(t, findText(tr.backBtn));
    await frames(t, 4);
    await t.tap(findText('x').first);
    await frames(t, 2);
    expect(findTextContaining('genaue karte fehlt'), findsNothing);
    expect(await kv.read('mapSkip'), 'DEmissing');
    await t.tap(findText('[1:chats]'));
    await frames(t, 2);
    await t.tap(findText('[2:karte]'));
    await frames(t, 4);
    expect(findTextContaining('genaue karte fehlt'), findsNothing);
    done();
  });

  // Echtes Stueck Darmstadt (OpenStreetMap ueber OpenFreeMap), umgewandelt mit convertTile
  testWidgets('stadtkarte: strassennamen, haeuser, geschaefte', (t) async {
    await phone(t);
    final maps = MapsService(store: MemPackStore(), source: FakeTiles(), kv: MemStore());
    await t.runAsync(() async {
      await BaseMap.load();
      await Regions.load();
      await maps.init();
      await maps.import(Stream.value(File('test/fixtures/darmstadt.ogk').readAsBytesSync()));
    });
    final kv = MemStore();
    await kv.write('mapHint', '1');
    await kv.write('mapSkip', 'DEmissing');
    final store = ChatStore(FakeBackend()..calm = true, autoTick: false, clock: () => DateTime(2026, 12, 22, 12, 40));
    store.here = (lat: 49.8725, lon: 8.6512, acc: 8.0);
    await t.pumpWidget(
      OffGridApp(
        session: Session.fixed(store, maps: maps, kv: kv),
        stage: Stage.app,
      ),
    );
    await t.pump();
    await t.tap(findText('[2:karte]'));
    await frames(t, 2);
    await t.tap(findText('[*]').last);
    await frames(t, 2);
    await t.tap(findText('[+]'));
    await frames(t, 24);
    expect(findTextContaining('karte: darmstadt'), findsOneWidget);
    expect(findText(tr.markHint), findsNothing, reason: 'schon einmal lange gedrueckt');
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map_city.png'));
    done();
  });
}
