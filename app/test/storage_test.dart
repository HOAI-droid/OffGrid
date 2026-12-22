// Speicher: gleichzeitige Schreibvorgaenge, unlesbare Dateien, Schnell-Loeschen
// auch wenn der Funk haengt, Start ohne leeren Bildschirm.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show ExternalLibrary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/ascii/theme.dart' show OgClock;
import 'package:offgrid/backend/background.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/device.dart';
import 'package:offgrid/backend/live_backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';
import 'package:offgrid/net/no_radio.dart';
import 'package:offgrid/screens/boot.dart';
import 'package:offgrid/screens/calc.dart';
import 'package:offgrid/src/rust/api/radio.dart' as rs;
import 'package:offgrid/src/rust/frb_generated.dart';

import 'fake_backend.dart';
import 'finders.dart';

/// Funk, der sich nicht anhalten laesst.
class HangingBle extends NoRadio {
  int stops = 0;

  @override
  Future<void> stop() {
    stops++;
    return stops == 1 ? Completer<void>().future : Future.value();
  }
}

/// Merkt sich, in welcher Reihenfolge geloescht wird.
class LogStore extends MemStore {
  LogStore(this.log);
  final List<String> log;

  @override
  Future<void> clear() {
    log.add('daten');
    return super.clear();
  }
}

Map<String, Object?> msg(String text) => Msg(out: false, text: text, at: DateTime(2026, 12, 20), msgId: 7, bytes: 40).toJson();

const _lib = 'rust/target/debug/libog_bridge.so';
final _have = File(_lib).existsSync();

Future<void> phone(WidgetTester t) async {
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    if (_have) await RustLib.init(externalLibrary: ExternalLibrary.open(_lib));
  });

  test('dateien: viele schreibvorgaenge zugleich, der letzte gilt', () async {
    final dir = await Directory.systemTemp.createTemp('og-store');
    addTearDown(() => dir.delete(recursive: true));
    final s = FileStore(base: () async => dir);
    await Future.wait([for (var i = 0; i < 60; i++) s.write('chats', '$i' * 5000)]);
    expect(await s.read('chats'), '59' * 5000);
    // schreiben, loeschen, lesen: genau in dieser Reihenfolge
    final w = s.write('chats', 'alt');
    final c = s.clear();
    expect(await s.read('chats'), isNull);
    await Future.wait([w, c]);
    await s.write('chats', 'neu');
    expect(await FileStore(base: () async => dir).read('chats'), 'neu');
    // kaputte Zeichen: lesbar, damit der Start sie beiseite legen kann
    await File('${dir.path}/offgrid/chats.json').writeAsBytes([0xff, 0xfe, 0x7b]);
    expect(await readJson(s, 'chats', 'leer'), 'leer');
    expect(await s.read('chats.broken'), isNotNull);
  });

  test('ein fehler beim schreiben haelt die naechsten nicht auf', () async {
    final dir = await Directory.systemTemp.createTemp('og-store');
    addTearDown(() => dir.delete(recursive: true));
    final s = FileStore(base: () async => dir);
    await expectLater(s.write('gibt/es/nicht', 'x'), throwsA(isA<FileSystemException>()));
    await s.write('chats', 'ok');
    expect(await s.read('chats'), 'ok');
  });

  test('unlesbare chats und kontakte: startet trotzdem, rohdaten bleiben', () async {
    final ben = rs.Radio(secret: rs.newSecret(), name: 'ben', logoStyle: 1, logoVariant: 1);
    final contact = {'key': ben.key(), 'name': 'ben', 'handle': ben.handle(), 'fp': ben.fingerprint(), 'ls': 1, 'lv': 1};
    final kv = MemStore(), secret = MemSecret();
    secret.v = rs.newSecret();
    await kv.write('profile', '{"name":');
    await kv.write('contacts', jsonEncode([contact, {'key': 5}]));
    await kv.write(
      'chats',
      jsonEncode({
        ben.key(): [msg('eins'), {'o': 'kaputt'}, msg('zwei')],
        'g:abc': 'kein verlauf',
        'gnames': 3,
      }),
    );
    final rawChats = kv.data['chats'], rawContacts = kv.data['contacts'];
    final b = await LiveBackend.open(ble: NoRadio(), kv: kv, secret: secret);
    final s = ChatStore(b, store: kv, autoTick: false);
    await s.load();
    expect(b.contacts.map((c) => c.name), ['nomade', 'ben']);
    expect(s.of(1).map((m) => m.text), ['eins', 'zwei'], reason: 'nur die kaputte nachricht fehlt');
    expect(kv.data['profile.broken'], '{"name":');
    expect(kv.data['contacts.broken'], rawContacts);
    expect(kv.data['chats.broken'], rawChats);
    s.dispose();
    await b.dispose();

    await kv.write('chats', '{"abc');
    final b2 = await LiveBackend.open(ble: NoRadio(), kv: kv, secret: secret);
    final s2 = ChatStore(b2, store: kv, autoTick: false);
    await s2.load();
    expect(s2.of(1), isEmpty);
    expect(kv.data['chats.broken'], '{"abc');
    s2.dispose();
    await b2.dispose();
  }, skip: !_have);

  test('schluessel fehlt, daten sind da: keine neue identitaet', () async {
    final kv = MemStore(), secret = MemSecret();
    await kv.write('profile', '{"name":"anna"}');
    await expectLater(LiveBackend.open(ble: NoRadio(), kv: kv, secret: secret), throwsA(isA<IdentityLost>()));
    expect(secret.v, isNull);
    expect(kv.data['profile'], '{"name":"anna"}');
  });

  test('schnell-loeschen: schluessel und daten zuerst, haengender funk haelt nichts auf', () async {
    Session.wipeStep = const Duration(milliseconds: 100);
    addTearDown(() => Session.wipeStep = const Duration(seconds: 3));
    final log = <String>[];
    final kv = LogStore(log), secret = MemSecret(), ble = HangingBle();
    final ses = Session(kv: kv, secret: secret, ble: ble, device: FakeDevice());
    await ses.init();
    await ses.finishSetup('anna');
    await ses.store.backend.persist();
    final oldSecret = secret.v, old = ses.store;
    expect(kv.data['state'], isNotNull);
    var hidden = false;
    ses.addListener(() => hidden = hidden || !ses.ready);

    final w = ses.wipe();
    expect(identical(ses.wipe(), w), isTrue, reason: 'zweimal ausgeloest ist einmal');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(log, ['daten']);
    expect(ble.stops, 1, reason: 'haengt gerade');
    expect(secret.v, isNull, reason: 'schluessel ist schon weg');
    expect(kv.data, isEmpty);
    expect(hidden, isTrue, reason: 'nichts mehr zu sehen');
    // der alte zustand kann nichts zurueckschreiben
    await old.backend.persist();
    expect(kv.data.containsKey('state'), isFalse);

    await w;
    expect(secret.v, isNot(oldSecret));
    expect(ses.wiped, isTrue);
    expect(ses.store.backend.contacts.single.name, 'nomade');
    expect(kv.data.containsKey('wiping'), isFalse);
    await ses.store.backend.dispose();
    ses.store.dispose();
    ses.dispose();
  }, skip: !_have);

  test('beim loeschen beendet: der naechste start bringt es zu ende', () async {
    final kv = MemStore(), secret = MemSecret();
    secret.v = List.filled(32, 7);
    await kv.write('profile', '{"name":"anna"}');
    await kv.write('wiping', '1');
    final ses = Session(kv: kv, secret: secret, ble: null, device: FakeDevice());
    await ses.init();
    expect(secret.v, isNot(List.filled(32, 7)));
    expect(ses.store.backend.contacts.single.name, 'nomade');
    expect(await ses.setupDone, isFalse);
    await ses.store.backend.dispose();
    ses.store.dispose();
    ses.dispose();
  }, skip: !_have);

  test('als taschenrechner getarnt: keine mitteilungen', () async {
    final bg = FakeBackground(), kv = MemStore();
    final ses = Session(kv: kv, secret: MemSecret(), ble: null, device: FakeDevice(), background: bg);
    await ses.init();
    final n = ses.store.onNotify!;
    await n('c:1', 'ben#b31c', 'hallo');
    expect(bg.notes, hasLength(1));
    final cleared = bg.cleared;
    await ses.startCalc('1984');
    expect(bg.cleared, cleared + 1, reason: 'was schon zu sehen war, verschwindet');
    await n('c:1', 'ben#b31c', 'geheim');
    await n('sos', 'S O S', 'ben#b31c');
    expect(bg.notes, hasLength(1));
    await ses.tryUnlock('1984');
    await n('c:1', 'ben#b31c', 'wieder da');
    expect(bg.notes, hasLength(2));
    await ses.store.backend.dispose();
    ses.store.dispose();
    ses.dispose();
  }, skip: !_have);

  testWidgets('start: sofort etwas zu sehen, geladen wird dahinter', (t) async {
    await phone(t);
    final ready = Completer<void>();
    final ses = Session.fixed(ChatStore(FakeBackend(), autoTick: false), kv: MemStore());
    await t.pumpWidget(OffGridApp(session: ses, load: () => ready.future));
    await t.pump();
    setLang(Lang.de);
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(BootScreen), findsOneWidget);
    expect(findText('[ enter ]'), findsNothing, reason: 'erst wenn alles geladen ist');
    ready.complete();
    for (var i = 0; i < 60; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(findText('[ enter ]'), findsOneWidget);
    OgClock.instance.stop();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('start als taschenrechner: nie etwas von offgrid zu sehen', (t) async {
    await phone(t);
    final kv = MemStore();
    await kv.write('calcCode', '1984');
    await kv.write('calc', '1');
    final ready = Completer<void>();
    final ses = Session.fixed(ChatStore(FakeBackend(), autoTick: false), kv: kv);
    await t.pumpWidget(OffGridApp(session: ses, load: () => ready.future));
    expect(find.byType(BootScreen), findsNothing, reason: 'erstes bild: noch unbekannt');
    await t.pump();
    await t.pump();
    expect(find.byType(CalculatorScreen), findsOneWidget);
    expect(find.byType(BootScreen), findsNothing);
    // auch ein fehler beim laden verraet nichts
    ready.completeError(StateError('kaputt'));
    await t.pump();
    await t.pump();
    expect(find.byType(CalculatorScreen), findsOneWidget);
    expect(find.byType(StartFailed), findsNothing);
    OgClock.instance.stop();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('start misslingt: fehler zu sehen, beim oeffnen neuer versuch', (t) async {
    await phone(t);
    var tries = 0;
    final ses = Session.fixed(ChatStore(FakeBackend(), autoTick: false), kv: MemStore());
    await t.pumpWidget(OffGridApp(
      session: ses,
      load: () async {
        if (++tries == 1) throw StateError('gesperrt');
      },
    ));
    await t.pump();
    await t.pump();
    expect(find.byType(StartFailed), findsOneWidget);
    expect(findText(tr.wipeBtn), findsNothing, reason: 'loeschen nur, wenn der schluessel fehlt');
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump();
    await t.pump();
    expect(tries, 2);
    expect(find.byType(StartFailed), findsNothing);
    expect(find.byType(BootScreen), findsOneWidget);
    ses.store.dispose();
    OgClock.instance.stop();
    await t.pumpWidget(const SizedBox());
  });
}
