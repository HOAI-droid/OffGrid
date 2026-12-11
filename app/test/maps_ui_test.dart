import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show EditableText;
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/main.dart';
import 'package:offgrid/map/basemap.dart';
import 'package:offgrid/map/maps.dart';
import 'package:offgrid/map/pack.dart';
import 'package:offgrid/map/regions.dart';
import 'package:offgrid/l10n/strings.dart';

import 'app_test.dart' show loadFonts, phone, frames, done;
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
      await m.start(MapRequest(
          stage: PackStage.area, key: 'a:49.872,8.651', names: List.filled(6, 'Darmstadt'), box: (49.86, 8.64, 49.88, 8.66)));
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
    await t.pumpWidget(OffGridApp(session: Session.fixed(store, maps: maps), stage: Stage.setup, setupDone: false));
    await t.pump();
    await t.enterText(find.byType(EditableText), 'anna');
    await t.tap(find.text('[ fertig ]'));
    await t.pump();
    expect(find.textContaining('jederzeit später unter karte'), findsOneWidget);
    await t.tap(find.text('[ gps: wo bin ich? ]'));
    // GPS + Gebiete erkennen + Ortsname aus der Kachel
    for (var i = 0; i < 20 && find.textContaining('umgebung darmstadt').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('umgebung darmstadt'), findsOneWidget);
    expect(find.textContaining('hessen'), findsWidgets);
    expect(find.textContaining('deutschland'), findsWidgets);
    await frames(t, 24);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/setup_map.png'));
    await t.ensureVisible(find.text('überspringen'));
    await t.tap(find.text('überspringen'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await frames(t, 3);
    expect(find.text('[1:chats]'), findsOneWidget);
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
    await t.pumpWidget(OffGridApp(session: Session.fixed(store, maps: maps), stage: Stage.app));
    await t.pump();
    // mapFocus oeffnet die Karte von selbst
    await frames(t, 4);
    expect(find.text('[2:karte]'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map_pack.png'));

    await t.tap(find.text('[ karten ]'));
    await frames(t, 24);
    expect(find.text('karten'), findsOneWidget);
    expect(find.textContaining('umgebung darmstadt'), findsOneWidget);
    expect(find.text('[ weitergeben ]'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/maps.png'));
    done();
  });
}
