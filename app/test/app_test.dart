import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offgrid/art/logos.dart';
import 'package:offgrid/art/stickers.dart';
import 'package:offgrid/ascii/theme.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/main.dart';

Future<void> loadFonts() async {
  final l = FontLoader(Og.font)
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMonoNL-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMonoNL-Bold.ttf'));
  await l.load();
}

/// iPhone-Groesse (390 x 844 pt).
Future<void> phone(WidgetTester t) async {
  t.view.physicalSize = const Size(390 * 2, 844 * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

Future<ChatStore> pumpApp(WidgetTester t, Stage stage) async {
  await phone(t);
  final store = ChatStore(FakeBackend(), autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
  await t.pumpWidget(OffGridApp(session: Session.fixed(store), stage: stage));
  return store;
}

/// Uhr anhalten, sonst bleibt ein Timer offen.
void done() => OgClock.instance.stop();

/// N Animations-Frames weiterlaufen lassen.
Future<void> frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadFonts);

  test('36 sticker, alle frames gleich gross', () {
    expect(stickers.length, 36);
    for (final s in stickers) {
      final size = s.frames.first.length;
      expect(s.frames.every((f) => f.length == size), isTrue, reason: s.name);
    }
  });

  test('logos sind deterministisch und unterscheiden sich', () {
    expect(logoStyles.length, 12);
    final a = logoFrame(0xb6e, 6, 10).join('|');
    expect(logoFrame(0xb6e, 6, 10).join('|'), a);
    expect(logoFrame(0xb6e, 7, 10).join('|'), isNot(a));
    expect(logoFrame(0xb6e, 6, 11).join('|'), isNot(a), reason: 'animiert');
  });

  testWidgets('boot -> einrichtung -> app', (t) async {
    await pumpApp(t, Stage.boot);
    await frames(t, 45);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/boot.png'));
    await t.tap(find.text('[ enter ]'));
    await t.pump();
    await t.tap(find.text('[ gps: standort bestimmen ]'));
    await frames(t, 12);
    expect(find.text('> hessen'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/setup.png'));
    await t.tap(find.text('ueberspringen'));
    await t.pump();
    expect(find.text('[1 chats]'), findsOneWidget);
    done();
  });

  testWidgets('chat: senden, zugestellt, gelesen, antwort', (t) async {
    final store = await pumpApp(t, Stage.app);
    await t.tap(find.text('anna#9b6e'));
    await t.pump();
    await t.enterText(find.byType(TextField), 'bin gleich da, bringe wasser mit');
    await t.pump();
    expect(find.textContaining('og-pack'), findsOneWidget);
    await t.tap(find.text('senden'));
    await t.pump();
    expect(find.textContaining('im netz'), findsOneWidget);
    store.tick(900);
    await t.pump();
    expect(find.textContaining('zugestellt'), findsOneWidget);
    store.tick(1200);
    await t.pump();
    expect(find.textContaining('gelesen'), findsOneWidget);
    store.tick(2000);
    await t.pump();
    expect(find.text('ok, verstanden'), findsOneWidget);
    // sticker
    await t.tap(find.text(':)'));
    await t.pump();
    await t.tap(find.text(stickers[0].name));
    await frames(t, 8);
    // nav bleibt sichtbar
    expect(find.text('2 karte'), findsOneWidget);
    expect(find.text('!sos'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chat.png'));
    done();
  });

  testWidgets('chatliste, ich, mesh, sos', (t) async {
    final store = await pumpApp(t, Stage.app);
    store.send(2, 'hallo anna');
    store.send(1, 'bin unterwegs');
    store.tick(4000);
    store.send(3, 'wo seid ihr?');
    await frames(t, 20);
    expect(find.text('ok, verstanden'), findsNWidgets(2));
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chats.png'));
    await t.tap(find.text('4 ich'));
    await frames(t, 20);
    await t.tap(find.text('kristall'));
    await frames(t, 4);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/me.png'));
    await t.tap(find.text('3 mesh'));
    await frames(t, 10);
    expect(find.textContaining('gesendet'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/mesh.png'));
    await t.tap(find.text('!sos'));
    await frames(t, 10);
    expect(find.textContaining('S O S'), findsOneWidget);
    await t.tap(find.text('[ abbrechen ]'));
    await t.pump();
    expect(find.text('[1 chats]'), findsOneWidget);
    done();
  });
}
