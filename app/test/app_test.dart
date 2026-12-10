import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offgrid/art/logos.dart';
import 'package:offgrid/art/stickers.dart';
import 'package:offgrid/ascii/theme.dart';
import 'package:offgrid/backend/background.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/device.dart';
import 'package:offgrid/backend/payload_map.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/ascii/widgets.dart';
import 'package:offgrid/map/map_view.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/main.dart';
import 'package:offgrid/screens/calc.dart';
import 'package:offgrid/map/basemap.dart';
import 'package:offgrid/src/rust/frb_generated.dart';
import 'package:offgrid/l10n/strings.dart';
import 'fake_backend.dart';

Future<void> loadFonts() async {
  final l = FontLoader(Og.font)
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMonoNL-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMonoNL-Bold.ttf'));
  await l.load();
}

/// Systemschrift von Android fuer den Taschenrechner (aus dem Flutter-SDK, falls vorhanden).
Future<void> loadRoboto() async {
  final dir = '${Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter'}/bin/cache/artifacts/material_fonts';
  final r = File('$dir/Roboto-Regular.ttf'), light = File('$dir/Roboto-Light.ttf');
  if (!r.existsSync()) return;
  final l = FontLoader('Roboto')
    ..addFont(Future.value(ByteData.sublistView(r.readAsBytesSync())))
    ..addFont(Future.value(ByteData.sublistView(light.readAsBytesSync())));
  await l.load();
}

/// iPhone-Groesse (390 x 844 pt).
Future<void> phone(WidgetTester t) async {
  t.view.physicalSize = const Size(390 * 2, 844 * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

/// Fake-Kern, aber Foto/Sprache ueber die echte Rust-Bibliothek (falls gebaut).
class RustMediaFake extends FakeBackend with RustMedia {}

const _lib = 'rust/target/debug/libog_bridge.so';
final haveRust = File(_lib).existsSync();

Future<ChatStore> pumpApp(WidgetTester t, Stage stage, {Backend? backend}) async {
  await phone(t);
  final store = ChatStore(backend ?? FakeBackend(), autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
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

String b2s(List<int> v) => v.join(',');

/// Verlauf mit Kanten, wie ein Foto.
Uint8List fakePhotoPixels() => Uint8List.fromList([
      for (var y = 0; y < 240; y++)
        for (var x = 0; x < 320; x++) ...[(x * 255 ~/ 320), (y * 255 ~/ 240), ((x ~/ 40 + y ~/ 40) % 2) * 120 + 60, 255]
    ]);

void main() {
  setUpAll(() async {
    // Bildvergleiche sind auf Deutsch; die anderen Sprachen prueft l10n_test.dart
    setLang(Lang.de);
    await loadFonts();
    if (haveRust) await RustLib.init(externalLibrary: ExternalLibrary.open(_lib));
  });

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
    await t.scrollUntilVisible(find.text('überspringen'), 300, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('überspringen'));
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
    // erst auf diesem Handy, dann bei einem Nachbarn, dann beim Empfaenger
    expect(find.textContaining('~ wartet'), findsOneWidget);
    store.tick(150);
    await t.pump();
    expect(find.textContaining('> unterwegs'), findsOneWidget);
    store.tick(750);
    await t.pump();
    expect(find.textContaining('>> angekommen'), findsOneWidget);
    store.tick(1200);
    await t.pump();
    expect(find.textContaining('gelesen'), findsOneWidget);
    store.tick(2000);
    await t.pump();
    expect(find.text('ok, verstanden'), findsOneWidget);
    // sticker
    await t.tap(find.text(':)'));
    await t.pump();
    await t.tap(find.text(tr.stickerNames[0]));
    await frames(t, 8);
    // nav bleibt sichtbar
    expect(find.text('2 karte'), findsOneWidget);
    expect(find.text('!sos'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chat.png'));
    done();
  });

  testWidgets('chatliste, ich, mesh, sos', (t) async {
    // Alltag: keine Lage in der Chatliste
    final store = await pumpApp(t, Stage.app, backend: FakeBackend()..calm = true);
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
    expect(find.textContaining('gesendet:'), findsNothing, reason: 'technik ist zugeklappt');
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/mesh.png'));
    await t.dragUntilVisible(find.text('> technik'), find.byType(ListView).first, const Offset(0, -300));
    await t.tap(find.text('> technik'));
    await frames(t, 2);
    expect(find.textContaining('gesendet:'), findsOneWidget);
    expect(find.textContaining('aufwachen:'), findsOneWidget);
    await t.tap(find.text('!sos'));
    await frames(t, 10);
    expect(find.textContaining('S O S'), findsOneWidget);
    await t.longPress(find.textContaining('S O S'));
    await frames(t, 5);
    expect(store.sos.single.mine, isTrue);
    expect(find.textContaining('gesendet an alle'), findsOneWidget);
    await t.tap(find.text('[ zurück ]'));
    await t.pump();
    expect(find.text('[1 chats]'), findsOneWidget);
    done();
  });

  testWidgets('verschuettet-modus: dunkler bildschirm, notruf, akku, beenden', (t) async {
    final fake = FakeBackend();
    final store = await pumpApp(t, Stage.app, backend: fake);
    await t.tap(find.text('!sos'));
    await frames(t, 10);
    await t.tap(find.text('[ verschüttet-modus ]'));
    await frames(t, 3);
    expect(store.buried, isNotNull);
    expect(fake.buried, isTrue, reason: 'bluetooth wirbt mit kennzeichen');
    expect(store.sos.single.attach.num, sosBuriedCode);
    expect(store.sos.single.attach.lat, closeTo(50.1109, 1e-6), reason: 'position vom start');
    expect(find.text('VERSCHÜTTET'), findsOneWidget);
    expect(find.text('nav'), findsNothing);
    expect(find.text('notruf gesendet: 1× · zuletzt 12:40'), findsOneWidget);
    expect(find.text('nächster: 12:50'), findsOneWidget);
    // 81 % bei angenommenen 0,8 %/h
    expect(find.text('akku 81% · reicht ca. 4 tg 5 h (geschätzt)'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/buried.png'));

    await t.tap(find.text('[ jetzt notruf senden ]'));
    await t.pump();
    expect(store.buried!.sent, 2);
    expect(store.sos.length, 1, reason: 'eigene wiederholungen zusammengefasst');
    expect(store.sos.single.count, 2);

    // kurzes tippen beendet nicht, nur langes druecken
    await t.tap(find.text('[ beenden: lange drücken ]'));
    await t.pump();
    expect(store.buried, isNotNull);
    await t.longPress(find.text('[ beenden: lange drücken ]'));
    await frames(t, 3);
    expect(store.buried, isNull);
    expect(fake.buried, isFalse);
    expect(find.textContaining('2× gerufen'), findsOneWidget);
    done();
  });

  test('verschuettet: takt wird seltener, akku wird gemessen', () {
    var now = DateTime(2026, 12, 7, 12);
    final s = ChatStore(FakeBackend(), autoTick: false, clock: () => now);
    s.startBuried(battery: 80);
    expect(s.sos.single.attach.accM, sosNoFixAcc, reason: 'ohne position');
    final sent = <int>[0];
    for (var m = 1; m <= 8 * 60; m++) {
      now = now.add(const Duration(minutes: 1));
      final before = s.buried!.sent;
      s.tick(0);
      if (s.buried!.sent > before) sent.add(m);
    }
    final gaps = [for (var i = 1; i < sent.length; i++) sent[i] - sent[i - 1]];
    expect(gaps.take(6), everyElement(10), reason: 'erste stunde alle 10 min');
    expect(gaps[8], 20);
    expect(gaps.last, 30, reason: 'nach 6 h alle 30 min');
    expect(s.buried!.sent, sent.length);
    expect(s.buried!.measuredDrain, isNull);
    s.buriedBattery(72); // 8 % in 8 h
    expect(s.buried!.measuredDrain, closeTo(1, 1e-9));
    expect(s.buried!.left, const Duration(hours: 72));
  });

  testWidgets('anhaenge: umfrage, position, treffpunkt, sensoren, foto, sos', (t) async {
    final store = await pumpApp(t, Stage.app, backend: haveRust ? RustMediaFake() : FakeBackend());
    final fake = store.backend as FakeBackend;
    await t.tap(find.text('anna#9b6e'));
    await t.pump();
    Finder inDialog(Finder f) => find.descendant(of: find.byType(AlertDialog), matching: f);
    Future<void> menu(String item) async {
      await t.tap(find.text('+'));
      await t.pump();
      await t.tap(find.text(item));
      await t.pumpAndSettle(const Duration(milliseconds: 100));
    }

    // Umfrage ueber den Dialog
    await menu('?  umfrage');
    final fields = inDialog(find.byType(TextField));
    await t.enterText(fields.at(0), 'grillen heute abend?');
    await t.enterText(fields.at(1), 'ja');
    await t.enterText(fields.at(2), 'nein');
    await t.tap(inDialog(find.text('+ antwort')));
    await t.pump();
    await t.enterText(inDialog(find.byType(TextField)).at(3), 'spaeter');
    await t.tap(find.text('senden').last);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    final poll = store.of(2).last;
    expect(poll.attach!.options, ['ja', 'nein', 'spaeter']);
    await t.tap(find.textContaining('a) ja'));
    await t.pump();
    expect(poll.votes[0], 0);
    store.tick(4000); // anna stimmt ab (fake: antwort 2 % 3)
    await t.pump();
    expect(poll.votes[2], 2);

    // Position, Treffpunkt, Sensoren
    await menu('[*] position');
    expect(store.here, isNotNull);
    expect(store.of(2).last.attach!.kind, AttachKind.position);
    await menu('>> treffpunkt');
    await t.enterText(inDialog(find.byType(TextField)), 'nordtor');
    await t.tap(inDialog(find.text('1 h')));
    await t.pump();
    await t.tap(find.text('senden').last);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(store.of(2).last.attach!.text, 'nordtor');
    await menu('~  sensoren');
    expect(store.of(2).last.attach!.battery, 81);
    await frames(t, 4);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/attach_poll.png'));

    // Sprachnachricht (Codec2 nur mit Rust-Bibliothek)
    if (haveRust) {
      await menu(')) sprache');
      await t.tap(find.text('[ aufnahme starten ]'));
      await t.pump(const Duration(seconds: 2));
      expect(find.textContaining('aufnahme  2 s'), findsOneWidget);
      await t.tap(find.text('[ stopp ]'));
      await t.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.textContaining('2.0 s · 330 b'), findsOneWidget);
      await t.tap(find.text('senden').last);
      await t.pumpAndSettle(const Duration(milliseconds: 100));
      expect(store.of(2).last.attach!.kind, AttachKind.voice);
      await t.tap(find.text('[ > ]'));
      await t.pump();
      final dev = (t.state(find.byType(OffGridApp)) as dynamic).widget.session.device as FakeDevice;
      expect(dev.played.single, 44 + 32000);
    }

    // Foto aus der "Galerie"
    await menu('#  foto');
    await t.tap(find.text('[ galerie ]'));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await t.tap(inDialog(find.text('64')));
    await t.pump();
    expect(find.textContaining('64x'), findsOneWidget);
    // kontrast hoch: balken waechst, bild wird haerter; antippen des balkens setzt zurueck
    final soft = b2s(store.backend.photo(fakePhotoPixels(), 320, 240, cols: 64).shades);
    await t.tap(inDialog(find.text('+')).first);
    await t.tap(inDialog(find.text('+')).first);
    await t.pump();
    expect(inDialog(find.text('#####.......')), findsOneWidget);
    final hard = b2s(store.backend.photo(fakePhotoPixels(), 320, 240, cols: 64, contrast: 1.5).shades);
    expect(hard, isNot(soft));
    await t.tap(inDialog(find.text('#####.......')));
    await t.pump();
    expect(inDialog(find.text('##..........')), findsNWidgets(1));
    expect(inDialog(find.text('######......')), findsOneWidget, reason: 'helligkeit in der mitte');
    // ansicht: punkte (standard) oder ascii; das punktbild ist kleiner
    expect(inDialog(find.text('[punkte]')), findsOneWidget);
    final dotBytes = find.textContaining(' b auf dem funk').evaluate().single.widget as Text;
    await t.tap(inDialog(find.text(' ascii ')));
    await t.pump();
    expect(inDialog(find.text('[ascii]')), findsOneWidget);
    final asciiBytes = find.textContaining(' b auf dem funk').evaluate().single.widget as Text;
    int bytesOf(Text w) => int.parse(RegExp(r'(\d+) b auf').firstMatch(w.data!)!.group(1)!);
    expect(bytesOf(dotBytes), lessThan(bytesOf(asciiBytes)));
    await t.tap(inDialog(find.text(' punkte ')));
    await t.pump();
    await t.tap(find.text('senden').last);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    final sent = store.of(2).last.attach!;
    expect((sent.dots, sent.charCols, sent.width, sent.levels), (true, 64, 128, 4));
    await frames(t, 6);
    // echtes Foto-Format nur mit Rust-Bibliothek, sonst nicht vergleichen
    if (haveRust) await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/attach.png'));
    // in der blase auf buchstaben umschalten und zurueck
    await t.tap(find.text(' ascii ').last);
    await t.pump();
    expect(find.text('[ascii]'), findsOneWidget);
    if (haveRust) await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/attach_ascii.png'));
    await t.tap(find.text(' punkte ').last);
    await t.pump();
    store.tick(4000);

    // Notruf von anna kommt an: roter Balken, Entfernung und Richtung
    fake.inject(const MeshEv(EvKind.sos,
        peer: 2, hops: 2, attach: Attach(AttachKind.sos, lat: 50.1201, lon: 8.6950, accM: 12, num: 1)));
    store.tick(100);
    await frames(t, 2);
    expect(find.textContaining('!! SOS  anna#9b6e · verletzt'), findsOneWidget);
    expect(find.textContaining('1.4 km no von dir'), findsOneWidget);
    await t.tap(find.textContaining('!! SOS'));
    await frames(t, 8);
    expect(store.sos.single.seen, isTrue);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/sos.png'));
    done();
  });

  testWidgets('ich bin in sicherheit, personensuche, jemand sucht mich', (t) async {
    final fake = FakeBackend();
    final store = await pumpApp(t, Stage.app, backend: fake);
    expect(store.safes.length, 2, reason: 'anna und camp nordtor sind schon im netz');

    // jemand sucht nach "ich": gelber balken, antippen fuehrt zu "sicher"
    fake.inject(const MeshEv(EvKind.seek, hops: 3, attach: Attach(AttachKind.seek, text: 'Ich')));
    store.tick(100);
    await frames(t, 2);
    expect(store.seekingMe?.query, 'Ich');
    expect(find.textContaining('jemand sucht nach dir ("Ich")'), findsOneWidget);
    await t.tap(find.textContaining('jemand sucht nach dir'));
    await frames(t, 6);
    expect(find.textContaining('geht offen an alle'), findsOneWidget);
    await t.tap(find.text('in einer unterkunft'));
    await t.tap(find.text('+'));
    await t.tap(find.text('+'));
    await t.pump();
    expect(find.text('personen: 3 personen'), findsOneWidget);
    await frames(t, 12);
    expect(find.text('ich bin in sicherheit'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/safe.png'));
    await t.tap(find.text('[ meldung senden ]'));
    await frames(t, 4);
    expect(store.seekingMe, isNull, reason: 'suche ist beantwortet');
    final mine = store.mySafe!;
    expect((mine.text, mine.num, mine.choice), ('ich', 2, 3));
    expect(store.safes.length, 3);
    expect(find.textContaining('gesendet · 12:40'), findsOneWidget);
    expect(find.text('ok ich · in einer unterkunft'), findsOneWidget);

    // personen: alle meldungen, filtern, im netz suchen
    await t.tap(find.text('personen'));
    await frames(t, 2);
    expect(find.text('meldungen im netz (3)'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'an');
    await t.pump();
    expect(find.text('meldungen im netz (1)'), findsOneWidget);
    expect(find.text('ok anna · in sicherheit'), findsOneWidget);
    await t.tap(find.text('[ im netz suchen ]'));
    await t.pump();
    expect(find.textContaining('suche nach "an" gesendet'), findsOneWidget);
    store.tick(1500);
    await frames(t, 2);
    expect(store.safePeer['9b6e4c1a'], 2, reason: 'antwort ordnet anna dem kontakt zu');
    expect(find.text('2 personen · anna#9b6e'), findsOneWidget);
    await t.enterText(find.byType(TextField), '');
    await frames(t, 4);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/people.png'));

    // zu kurz
    await t.enterText(find.byType(TextField), 'a');
    await t.tap(find.text('[ im netz suchen ]'));
    await t.pump();
    expect(find.text('mindestens 2 zeichen'), findsOneWidget);
    done();
  });

  testWidgets('notfallbausteine: waehlen, zahl, antwort, jede sprache', (t) async {
    final store = await pumpApp(t, Stage.app);
    await t.tap(find.text('anna#9b6e'));
    await t.pump();
    Finder inDialog(Finder f) => find.descendant(of: find.byType(AlertDialog), matching: f);
    await t.tap(find.text('+'));
    await t.pump();
    await t.tap(find.text('!  notfall'));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('> notfallbausteine'), findsOneWidget);
    await t.tap(inDialog(find.text('o wir sind 2 personen')));
    await t.pump();
    await t.tap(inDialog(find.text('+')));
    await t.tap(inDialog(find.text('+')));
    await t.pump();
    expect(inDialog(find.text('o wir sind 4 personen')), findsOneWidget);
    await t.tap(inDialog(find.text('brauchen')));
    await t.pump();
    await t.tap(inDialog(find.text('+ brauchen wasser')));
    await t.tap(inDialog(find.text('gefahr')));
    await t.pump();
    await t.tap(inDialog(find.text('x straße gesperrt')));
    await t.pump();
    // 3 bausteine: 2 + 1 + 1 byte, dazu 29 b verwaltung
    expect(inDialog(find.text('3/8 gewählt · 33 b')), findsOneWidget);
    await frames(t, 2);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/phrases.png'));
    await t.tap(find.text('senden').last);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    final x = store.of(2).last.attach!;
    expect(x.phrases, [(2, 4), (20, null), (63, null)]);
    expect(find.text('o wir sind 4 personen'), findsOneWidget);
    store.tick(4000); // anna: "verstanden"
    await t.pump();
    expect(find.text('> verstanden'), findsOneWidget);
    await frames(t, 2);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/phrases_chat.png'));
    // derselbe inhalt, in jeder sprache gelesen
    final back = fromPayload(toPayload(x))!;
    expect(back.phrases, x.phrases);
    expect(Attach.fromJson(x.toJson()).phrases, x.phrases);
    setLang(Lang.tr);
    expect(back.summary, '4 kişiyiz, su lazım, yol kapalı');
    setLang(Lang.pt);
    expect(back.summary, 'somos 4 pessoas, precisamos de água, estrada bloqueada');
    setLang(Lang.de);
    expect(Attach.phrases(const [(120, null)]).summary, '[baustein 120]', reason: 'neuere app');
    done();
  });

  testWidgets('suchmodus fuer retter: signale, waermer, gefunden', (t) async {
    final fake = FakeBackend();
    final store = await pumpApp(t, Stage.app, backend: fake);
    // ein verschuetteter hat gerufen; sein signal kommt naeher
    final key = 'c4a1d3e8${'0' * 56}';
    fake.inject(MeshEv(EvKind.sos,
        hops: 2, attach: Attach(AttachKind.sos, lat: 50.1201, lon: 8.6950, accM: 30, num: sosBuriedCode, key: key)));
    store.tick(100);
    final t0 = store.clock();
    final near = BuriedSignal(fake.buriedAdvName(key)!);
    for (final r in [-84, -82, -80, -77, -75, -72, -70, -68, -66, -64]) {
      near.add(t0, r);
    }
    final far = BuriedSignal('OG77AA01');
    for (final r in [-88, -90, -91, -93]) {
      far.add(t0, r);
    }
    fake.signals.addAll([far, near]);
    await t.tap(find.text('!sos'));
    await frames(t, 4);
    await t.tap(find.text('orten'));
    await frames(t, 20);
    expect(fake.searching, isTrue, reason: 'bluetooth sucht schnell');
    expect(find.text('verschüttete in der nähe: 2'), findsOneWidget);
    expect(find.textContaining('wärmer ++'), findsWidgets);
    expect(find.textContaining('!! unbekannt#c4a1 · verschüttet'), findsOneWidget, reason: 'zum notruf zugeordnet');
    expect(find.text('peilen: unbekannt#c4a1'), findsOneWidget, reason: 'staerkstes signal wird angepeilt');
    expect(find.textContaining('!! OG77AA01'), findsOneWidget);
    expect(find.text('[ gefunden ]'), findsOneWidget, reason: 'nur wer einen schluessel hat');
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/search.png'));

    await t.tap(find.text('[ gefunden ]'));
    await frames(t, 2);
    expect(store.foundOf(key)?.finder, 'me');
    expect(find.text('gefunden von du · ${hhmm(DateTime.fromMillisecondsSinceEpoch(store.founds.first.timeS * 1000))}'),
        findsOneWidget);
    expect(find.text('verschüttete in der nähe: 1'), findsOneWidget);
    // auch beim notruf vermerkt
    await t.tap(find.text('notruf'));
    await frames(t, 4);
    expect(find.textContaining('gefunden von du'), findsOneWidget);
    expect(fake.searching, isFalse, reason: 'suchmodus aus, sobald die seite zu ist');
    done();
  });

  testWidgets('schutzmodus und schnell-loeschen', (t) async {
    await phone(t);
    addTearDown(() => setLang(Lang.de));
    final kv = MemStore(), secret = MemSecret();
    await kv.write('setup', '1');
    await kv.write('chats', '{}');
    secret.v = List.filled(32, 7);
    final fake = FakeBackend();
    final store = ChatStore(fake, autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
    final ses = Session.fixed(store, kv: kv, secret: secret);
    await t.pumpWidget(OffGridApp(session: ses, stage: Stage.app));
    await t.tap(find.text('4 ich'));
    await frames(t, 10);
    await t.dragUntilVisible(find.text(tr.wipeBtn), find.byType(ListView).first, const Offset(0, -300));
    await t.pump();
    expect(find.text(tr.protectInfo[0]), findsOneWidget);
    await t.tap(find.text('leise'));
    await t.pump();
    expect(fake.protect, Protect.quiet);
    expect(find.text(tr.protectInfo[1]), findsOneWidget);
    await t.tap(find.text('unsichtbar'));
    await t.pump();
    expect(store.protect, Protect.hidden);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/protect.png'));

    // schuetteln einschalten (gespeichert)
    await t.tap(find.text('[ ] ${tr.wipeShake}'));
    await t.pump();
    expect(ses.shakeWipe, isTrue);
    expect(await kv.read('shakeWipe'), '1');

    // kurzes tippen loescht nicht, langes druecken schon
    await t.tap(find.text(tr.wipeBtn));
    await t.pump();
    expect(secret.v, isNotNull);
    await t.longPress(find.text(tr.wipeBtn));
    await frames(t, 30);
    expect(secret.v, isNot(equals(List.filled(32, 7))), reason: 'alte identitaet weg, neue angelegt');
    expect(kv.data.keys.where((k) => k != 'chats'), isEmpty);
    expect(kv.data['chats'] ?? '{}', '{}', reason: 'keine chats mehr');
    expect(ses.shakeWipe, isFalse);
    expect(find.text(tr.setupTitle), findsOneWidget, reason: 'wieder bei der einrichtung');
    expect(ses.store, isNot(same(store)), reason: 'frischer zustand');
    // der frische zustand laeuft mit echtem kern und eigenem takt: anhalten
    await t.runAsync(ses.store.backend.dispose);
    ses.store.dispose();
    done();
  });

  test('rechenwerk: wie ein tischrechner, merkt sich die ziffern vor =', () {
    final c = Calculator();
    void keys(String ks) {
      for (final k in ks.split(' ')) {
        c.press(k);
      }
    }

    keys('5 + 2 × 3 =');
    expect(c.display, '11', reason: 'punkt vor strich');
    keys('C 2 × 3 + 4 × 5 −');
    expect(c.display, '26', reason: 'zwischenergebnis beim operator');
    keys('1 =');
    expect(c.display, '25');
    keys('C 1 0 − 6 ÷ 2 × 3 =');
    expect(c.display, '1');
    keys('C 8 + × 2 =');
    expect(c.display, '16', reason: 'zweiter operator ersetzt den ersten');
    keys('C 1 + 2 × 3');
    expect(c.display, '3');
    keys('× 2 =');
    expect(c.display, '13', reason: '1 + 2 x 3 x 2');
    keys('C 5 + 5 = × 3 =');
    expect(c.display, '30', reason: 'mit dem ergebnis weiterrechnen');
    keys('C 7 ÷ 2 =');
    expect(c.display, '3.5');
    keys('C 1 ÷ 3 =');
    expect(c.display, '0.3333333333');
    keys('C 7 ÷ 0 =');
    expect(c.display, 'Error');
    keys('C 5 0 %');
    expect(c.display, '0.5');
    keys('C 4 ± −');
    expect(c.display, '-4');
    keys('C 1 2 + 1 9 8 4');
    expect(c.typed, '1984', reason: 'nur die ziffern seit dem letzten operator');
  });

  testWidgets('taschenrechner-modus: rechnet, zurueck nur mit code, bleibt nach neustart', (t) async {
    await phone(t);
    await t.runAsync(loadRoboto);
    final kv = MemStore();
    await kv.write('setup', '1');
    final store = ChatStore(FakeBackend(), autoTick: false, clock: () => DateTime(2026, 12, 8, 9, 15));
    final ses = Session.fixed(store, kv: kv);
    await t.pumpWidget(OffGridApp(session: ses, stage: Stage.app));
    await t.tap(find.text('4 ich'));
    await frames(t, 10);
    await t.dragUntilVisible(find.text(tr.calcBtn), find.byType(ListView).first, const Offset(0, -300));
    await t.ensureVisible(find.text(tr.calcBtn));
    await t.pump();
    await t.tap(find.text(tr.calcBtn));
    await t.pump();
    await t.dragUntilVisible(find.text(tr.calcStart), find.byType(ListView).first, const Offset(0, -200));
    await t.enterText(find.byType(TextField).last, '12');
    await t.tap(find.text(tr.calcStart));
    await t.pump();
    expect(find.text(tr.calcBadCode), findsOneWidget);
    expect(ses.calc, isFalse);
    await t.enterText(find.byType(TextField).last, '1984');
    await t.tap(find.text(tr.calcStart));
    await frames(t, 3);
    expect(find.byType(CalculatorScreen), findsOneWidget);
    expect(find.text('4 ich'), findsNothing, reason: 'nichts von offgrid zu sehen');
    expect(await kv.read('calc'), '1');

    Future<void> keys(String ks) async {
      for (final k in ks.split(' ')) {
        await t.tap(find.descendant(of: find.byType(CalculatorScreen), matching: find.text(k)).last);
        await t.pump();
        await t.pump();
      }
    }

    String shown() => (t.widget<Text>(find.byKey(const ValueKey('calc-display')))).data!;
    await keys('1 9 8 5 =');
    expect(shown(), '1985', reason: 'falscher code: einfach eine zahl');
    expect(ses.calc, isTrue);
    await keys('C 2 4 × 1 2 =');
    expect(shown(), '288');
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/calc.png'));

    // neustart: der rechner bleibt (braucht den echten kern)
    if (haveRust) {
      final again = Session(kv: kv, secret: MemSecret(), ble: null, device: FakeDevice());
      await t.runAsync(again.init);
      setLang(Lang.de); // init nimmt die sprache des geraets
      expect(again.calc, isTrue);
      expect(await again.tryUnlock('1985'), isFalse);
      expect(again.store.backend.radioIssue, RadioIssue.browser, reason: 'ohne bluetooth: ehrlich angesagt');
      again.store.dispose();
    }

    await keys('C 1 9 8 4 =');
    await frames(t, 10);
    expect(ses.calc, isFalse);
    expect(find.byType(CalculatorScreen), findsNothing);
    expect(find.text(tr.calcBtn, skipOffstage: false), findsOneWidget, reason: 'wieder da, wo man war (unter ich)');
    expect(await kv.read('calc'), '');
    done();
  });

  test('hintergrund: benachrichtigung nur mit echtem funk, zeigt nachbarn, im rechner neutral', () async {
    final bg = FakeBackground();
    final fake = _LiveFake();
    final store = ChatStore(fake, autoTick: false);
    final ses = Session.fixed(store, background: bg);
    expect(bg.on, isTrue);
    expect(bg.title, 'OffGrid');
    expect(bg.text, tr.bgText(0));
    fake.n = 3;
    store.tick(50);
    expect(bg.text, tr.bgText(3));
    final calls = bg.calls;
    store.tick(50);
    expect(bg.calls, calls, reason: 'nur bei aenderung');
    await ses.startCalc('2468');
    expect((bg.title, bg.text), (tr.calcTitle, ''));
    await ses.tryUnlock('2468');
    expect(bg.text, tr.bgText(3));
    await ses.setBgFunk(false);
    expect(bg.on, isFalse);
    // ohne echten funk (test-ersatz): nie
    final off = FakeBackground();
    Session.fixed(ChatStore(FakeBackend(), autoTick: false), background: off);
    expect(off.on, isFalse);
  });

  test('schuetteln: 5 kraeftige spitzen in 3 s', () {
    final c = ShakeCounter();
    final t0 = DateTime(2026);
    DateTime at(int ms) => t0.add(Duration(milliseconds: ms));
    expect(c.add(at(0), 10), isFalse, reason: 'zu schwach');
    for (var i = 0; i < 4; i++) {
      expect(c.add(at(i * 300), 30), isFalse);
    }
    expect(c.add(at(1000), 30), isFalse, reason: 'zu dicht an der letzten spitze');
    expect(c.add(at(1500), 30), isTrue);
    // langsames schuetteln zaehlt nicht
    for (var i = 0; i < 6; i++) {
      expect(c.add(at(10000 + i * 1000), 30), isFalse);
    }
  });

  testWidgets('lagekarte: punkte, gefahrenflaeche, setzen, abstimmen', (t) async {
    await t.runAsync(() => BaseMap.load());
    final fake = FakeBackend();
    final store = await pumpApp(t, Stage.app, backend: fake);
    store.here = (lat: 50.1109, lon: 8.6821, acc: 8.0);
    expect(store.points.length, 4);
    // die wasserstelle direkt anwaehlen
    store.showOnMap(50.1150, 8.6950);
    await t.pump();
    await frames(t, 4);
    expect(find.text('~ wasser'), findsOneWidget);
    expect(find.textContaining('von 4 bestätigt · zuletzt vor 20 min'), findsOneWidget);
    await t.tap(find.text('[ stimmt nicht mehr ]'));
    await t.pump();
    final w = store.points.firstWhere((p) => p.id == 0x51);
    expect((w.yes, w.no, w.mine), (4, 1, 0));
    expect(find.textContaining('1: stimmt nicht mehr'), findsOneWidget);
    await t.tap(find.text('x').last);
    await t.pump();
    // weiter heraus: ueberflutung als gerasterte flaeche sichtbar
    await t.tap(find.text('-'));
    await frames(t, 2);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map_points.png'));

    // lange druecken: art waehlen, punkt geht raus
    await t.longPress(find.byType(MapView));
    await t.pump();
    expect(find.text(tr.markAddTitle), findsOneWidget);
    await t.tap(find.text('** feuer'));
    await t.pump();
    expect(store.points.length, 5);
    expect(store.points.first.kind, MarkKinds.fire);
    expect(store.points.first.mine, 1);
    expect(find.text(tr.markSent('feuer')), findsOneWidget);
    done();
  });

  testWidgets('karte: kontakt, treffpunkt, sos, europa, aus dem chat', (t) async {
    await t.runAsync(() => BaseMap.load());
    final store = await pumpApp(t, Stage.app);
    final fake = store.backend as FakeBackend;
    store.here = (lat: 50.1109, lon: 8.6821, acc: 8.0);
    fake
      ..inject(MeshEv(EvKind.message, peer: 1, msgId: 901, hops: 1, attach: Attach.position(50.1180, 8.6460, 15)))
      ..inject(MeshEv(EvKind.message, peer: 2, msgId: 902, hops: 2, attach: Attach.meet(50.1155, 8.7030, DateTime(2026, 12, 7, 13, 30), 'nordtor')))
      ..inject(const MeshEv(EvKind.sos, peer: 3, hops: 1, attach: Attach(AttachKind.sos, lat: 50.0950, lon: 8.6650, accM: 20, num: 3)));
    store.tick(100);
    await t.pump();
    await t.tap(find.text('2 karte'));
    await frames(t, 4);
    expect(find.textContaining('z 1'), findsOneWidget); // eingepasst auf die Marker
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map.png'));

    // Antippen der Mitte waehlt den naechsten Marker; Europa-Ansicht
    for (var i = 0; i < 12 && find.textContaining('z 5 ').evaluate().isEmpty; i++) {
      await t.tap(find.text('-'));
      await t.pump();
    }
    await frames(t, 2);
    expect(find.textContaining('z 5'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/map_europe.png'));

    // aus der Chat-Blase auf die Karte
    await t.tap(find.text('1 chats'));
    await t.pump();
    await t.tap(find.text('anna#9b6e'));
    await t.pump();
    await t.tap(find.text('nordtor'));
    await frames(t, 3);
    expect(find.text('>> nordtor 13:30'), findsOneWidget, reason: 'info-leiste');
    expect(find.textContaining('km o von dir'), findsOneWidget);
    await t.tap(find.text('chat'));
    await t.pump();
    expect(store.open, 2);
    done();
  });

  testWidgets('sprachen: tuerkisch und englisch in der app', (t) async {
    addTearDown(() => setLang(Lang.de));
    setLang(Lang.tr);
    final store = await pumpApp(t, Stage.app, backend: FakeBackend()..calm = true);
    await frames(t, 10);
    store.send(1, 'merhaba, neredesin?');
    for (var i = 0; i < 10; i++) {
      store.tick(500);
      await frames(t, 2);
    }
    expect(find.text('[1 sohbet]'), findsOneWidget);
    expect(find.text('2 harita'), findsOneWidget);
    expect(find.text('ok, verstanden'), findsOneWidget, reason: 'antwort des test-ersatzes');
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chats_tr.png'));

    setLang(Lang.en);
    await t.tap(find.text('3 ağ'));
    await frames(t, 10);
    expect(find.text('[3 mesh]'), findsOneWidget);
    expect(find.textContaining(tr.statusTitle), findsWidgets);
    done();
  });

  testWidgets('funk aus: warnleiste ueberall, SOS wartet ehrlich, geht raus sobald jemand da ist', (t) async {
    final fake = FakeBackend()
      ..issue = RadioIssue.off
      ..link = false
      ..calm = true
      ..setNetOn(false);
    final store = await pumpApp(t, Stage.app, backend: fake);
    await frames(t, 10);
    expect(find.text(tr.radioIssues[RadioIssue.off.index]), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/radio_off.png'));
    await t.tap(find.text(tr.radioFixes[RadioIssue.off.index]));
    await t.pump();
    expect(fake.fixes, 1, reason: 'knopf fuehrt zur abhilfe');

    await t.tap(find.text('3 mesh'));
    await frames(t, 5);
    expect(find.text(tr.radioIssues[RadioIssue.off.index]), findsNWidgets(2), reason: 'leiste und zustand');

    await t.tap(find.text('!sos'));
    await frames(t, 10);
    await t.longPress(find.textContaining('S O S'));
    await frames(t, 5);
    expect(store.sos.single.mine, isTrue);
    expect(find.text(tr.sosWaiting), findsOneWidget, reason: 'nicht "gesendet", solange niemand da ist');
    expect(find.textContaining(tr.sosQueued(null).substring(0, 12)), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/sos_waiting.png'));

    // bluetooth wieder an, ein nachbar kommt
    fake.setRadio(issue: null, link: true);
    store.tick(100);
    await frames(t, 5);
    expect(find.text(tr.radioIssues[RadioIssue.off.index]), findsNothing);
    expect(find.text(tr.sosWaiting), findsNothing);
    expect(find.text(tr.sosSent), findsOneWidget);

    // browser: noch kein geraet gewaehlt -> gelbe leiste mit "verbinden"
    fake.setRadio(issue: RadioIssue.pick, link: false);
    store.tick(100);
    await frames(t, 5);
    await t.tap(find.text(tr.radioFixes[RadioIssue.pick.index]));
    await t.pump();
    expect(fake.fixes, 2);
    done();
  });

  test('eigener notruf wiederholt sich alle 5 min, nach der entwarnung nicht mehr', () async {
    var now = DateTime(2026, 12, 7, 12);
    final fake = FakeBackend();
    final st = ChatStore(fake, autoTick: false, clock: () => now)
      ..locate = (() async => (lat: 50.2, lon: 8.7, acc: 5.0))
      ..battery = (() async => 33);
    st.sendSos(50.1, 8.6, 10, 1, battery: 80);
    expect(fake.sosSent.single.battery, 80);
    now = now.add(const Duration(minutes: 4));
    st.tick(100);
    await Future<void>.delayed(Duration.zero);
    expect(fake.sosSent.length, 1);
    now = now.add(const Duration(minutes: 1));
    st.tick(100);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(fake.sosSent.length, 2);
    expect(fake.sosSent.last, (lat: 50.2, lon: 8.7, battery: 33));
    expect(st.sos.single.count, 2, reason: 'eine Kachel');

    // Entwarnung: der Kern kennt sie, die Wiederholung hoert auf
    final t0 = now.millisecondsSinceEpoch ~/ 1000;
    fake.sosInfos.add(SosInfo(key: '', mine: true, lat: 50.2, lon: 8.7, accM: 5, code: 1, timeS: t0 - 1, endedS: t0, count: 2));
    st.endSos();
    expect(st.sosActive, isFalse);
    now = now.add(const Duration(minutes: 11));
    st.tick(100);
    await Future<void>.delayed(Duration.zero);
    expect(fake.sosSent.length, 2);
  });

  testWidgets('notruf mit rueckkanal: wer unterwegs ist, ich komme, akku', (t) async {
    final fake = FakeBackend();
    final store = await pumpApp(t, Stage.app, backend: fake);
    final key = 'ab12' * 16, cara = 'cd34' * 16;
    final t0 = DateTime(2026, 12, 7, 12, 40).millisecondsSinceEpoch ~/ 1000;
    fake.sosInfos.add(SosInfo(
        key: key,
        mine: false,
        lat: 50.1201,
        lon: 8.6950,
        accM: 12,
        code: 1,
        timeS: t0 - 300,
        firstS: t0 - 900,
        battery: 41,
        count: 3,
        hops: 3,
        coming: [SosHelper(key: cara, name: 'cara', etaMin: 10, timeS: t0 - 120)]));
    fake.inject(MeshEv(EvKind.sos,
        hops: 3, attach: Attach(AttachKind.sos, lat: 50.1201, lon: 8.6950, accM: 12, num: 1, key: key, timeS: t0 - 300)));
    store.tick(100);
    await frames(t, 2);
    await t.tap(find.text('!sos'));
    await frames(t, 10);
    expect(find.text(tr.sosOnTheWay(1)), findsOneWidget);
    expect(find.textContaining('cara · ${tr.sosEta(10)}'), findsOneWidget);
    expect(find.textContaining(tr.sosBattery(41)), findsOneWidget);
    expect(find.textContaining(tr.sosRepeats(3)), findsOneWidget);
    await t.ensureVisible(find.text(tr.sosComeBtn));
    await frames(t, 2);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/sos_help.png'));

    await t.tap(find.text(tr.sosComeBtn));
    await frames(t, 3);
    expect(find.text(tr.sosComeTitle), findsOneWidget);
    await t.tap(find.text(tr.sosEta(15)));
    await frames(t, 3);
    expect(fake.comings, [(key, 15)]);
    done();
  });
}

/// Ersatz-Backend, das sich als Funk ausgibt (fuer den Hintergrund-Dienst).
class _LiveFake extends FakeBackend {
  int _n = 0;
  bool _moved = false;
  int get n => _n;
  set n(int v) {
    _n = v;
    _moved = true;
  }

  @override
  List<MeshEv> step(int ms) {
    final ev = super.step(ms);
    if (!_moved) return ev;
    _moved = false;
    return [...ev, const MeshEv(EvKind.changed)];
  }

  @override
  bool get live => true;

  @override
  List<Nearby> get nearby => [for (var i = 0; i < _n; i++) Nearby(link: i, key: '', name: 'p$i', handle: 'p$i', fingerprint: '', logoStyle: 0, logoVariant: 0)];
}

