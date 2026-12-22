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

/// Merkt sich, was geschrieben wird; [full]: Speicher voll.
class CountStore extends MemStore {
  CountStore(this.log);
  final List<String> log;
  bool full = false;

  @override
  Future<void> write(String key, String value) async {
    if (full) throw StateError('voll');
    log.add(key);
    await super.write(key, value);
  }
}

/// Schluesselbund, der gerade gesperrt ist.
class LockedSecret extends MemSecret {
  bool locked = false;

  @override
  Future<String?> readCode() async => locked ? throw StateError('gesperrt') : code;

  @override
  Future<void> writeCode(String c) async => locked ? throw StateError('gesperrt') : code = c;
}

Contact _keyed(Contact c, String key) => Contact(
    index: c.index,
    name: c.name,
    handle: c.handle,
    fingerprint: c.fingerprint,
    logoStyle: c.logoStyle,
    logoVariant: c.logoVariant,
    hops: c.hops,
    key: key);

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
    final s = ChatStore(b, store: b.kv, autoTick: false);
    await s.load();
    expect(b.contacts.map((c) => c.name), ['nomade', 'ben']);
    expect(s.of(1).map((m) => m.text), ['eins', 'zwei'], reason: 'nur die kaputte nachricht fehlt');
    expect(await b.kv.read('profile.broken'), '{"name":');
    expect(await b.kv.read('contacts.broken'), rawContacts);
    expect(await b.kv.read('chats.broken'), rawChats);
    expect(kv.data['chats.broken'], startsWith(SealedStore.mark));
    s.dispose();
    await b.dispose();

    final file = kv.data.keys.singleWhere((k) => k.startsWith('chat.') && !k.endsWith('.broken'));
    kv.data[file] = '${SealedStore.mark}AAAA';
    await kv.write('chats', '{"abc');
    final b2 = await LiveBackend.open(ble: NoRadio(), kv: kv, secret: secret);
    final s2 = ChatStore(b2, store: b2.kv, autoTick: false);
    await s2.load();
    expect(s2.of(1), isEmpty);
    expect(await b2.kv.read('chats.broken'), '{"abc');
    expect(kv.data['$file.broken'], '${SealedStore.mark}AAAA', reason: 'unlesbare datei bleibt aufgehoben');
    s2.dispose();
    await b2.dispose();
  }, skip: !_have);

  test('alte daten: beim ersten start verschluesselt, je chat eine datei', () async {
    final ben = rs.Radio(secret: rs.newSecret(), name: 'ben', logoStyle: 1, logoVariant: 1);
    final cara = rs.Radio(secret: rs.newSecret(), name: 'cara', logoStyle: 1, logoVariant: 1);
    Map<String, Object> contact(rs.Radio r, String n) =>
        {'key': r.key(), 'name': n, 'handle': r.handle(), 'fp': r.fingerprint(), 'ls': 1, 'lv': 1};
    final log = <String>[];
    final kv = CountStore(log), secret = MemSecret()..v = rs.newSecret();
    await kv.write('profile', '{"name":"anna","ls":3,"lv":5}');
    await kv.write('contacts', jsonEncode([contact(ben, 'ben'), contact(cara, 'cara')]));
    await kv.write('verified', jsonEncode([ben.key()]));
    await kv.write(
      'chats',
      jsonEncode({
        ben.key(): [msg('geheim eins')],
        cara.key(): [msg('geheim zwei')],
        'g:abc': [msg('geheim drei')],
        'gnames': {'abc': 'wandern'},
      }),
    );
    Future<(LiveBackend, ChatStore)> start() async {
      final b = await LiveBackend.open(ble: NoRadio(), kv: kv, secret: secret);
      final s = ChatStore(b, store: b.kv, autoTick: false);
      await s.load();
      return (b, s);
    }

    var (b, s) = await start();
    void check() {
      expect(b.contacts.map((c) => c.name), ['anna', 'ben', 'cara']);
      expect(s.verified, {ben.key()});
      expect([for (final p in [1, 2, ...s.groupChats]) s.of(p).single.text], ['geheim eins', 'geheim zwei', 'geheim drei']);
      expect(s.groupName(s.groupChats.single), 'wandern');
    }

    check();
    expect(kv.data.containsKey('chats'), isFalse, reason: 'die alte datei ist weg');
    expect(kv.data.keys.where((k) => k.startsWith('chat.')), hasLength(3));
    for (final e in kv.data.entries) {
      for (final word in ['geheim', 'anna', 'ben', 'cara', 'wandern', ben.key(), 'abc']) {
        expect('${e.key} ${e.value}', isNot(contains(word)), reason: e.key);
      }
    }

    // nur der geaenderte chat wird geschrieben, ohne aenderung gar nichts
    log.clear();
    await s.flush();
    expect(log, isEmpty);
    s.of(1).add(Msg(out: false, text: 'neu', at: DateTime(2026), msgId: 7));
    await s.flush();
    expect(log.single, startsWith('chat.'));
    s.of(1).removeLast();
    await s.flush();
    s.dispose();
    await b.dispose();
    (b, s) = await start();
    check();

    // ein geleerter chat hinterlaesst keine datei
    s.clearChat(1);
    await s.flush();
    expect(kv.data.keys.where((k) => k.startsWith('chat.')), hasLength(2));
    s.dispose();
    await b.dispose();
  }, skip: !_have);

  test('voller speicher: spaeter noch einmal, nichts geht verloren', () async {
    final log = <String>[];
    final kv = CountStore(log);
    final s = ChatStore(FakeBackend(), store: kv, autoTick: false);
    s.backend.contacts[1] = _keyed(s.backend.contacts[1], 'aa');
    s.of(1).add(Msg(out: true, text: 'hallo', at: DateTime(2026), msgId: 1));
    kv.full = true;
    await s.flush();
    expect(kv.data, isEmpty);
    kv.full = false;
    await s.flush();
    expect(kv.data['chat.c_aa'], contains('hallo'));
    s.dispose();
  });

  test('kontakt loeschen: verlauf weg, alle anderen behalten ihren platz', () async {
    final kv = MemStore();
    final b = FakeBackend();
    for (var i = 1; i < b.contacts.length; i++) {
      b.contacts[i] = _keyed(b.contacts[i], 'k$i');
    }
    final s = ChatStore(b, store: kv, autoTick: false);
    for (var i = 1; i < b.contacts.length; i++) {
      s.of(i).add(Msg(out: false, text: 'von ${b.contacts[i].name}', at: DateTime(2026), msgId: i));
      s.setVerified('k$i');
    }
    s.of(4).single.votes.addAll({0: 1, 2: 0, 4: 1});
    s.typing.addAll([2, 3]);
    s.safePeer.addAll({'x': 2, 'y': 3});
    s.sos.addAll([
      for (final p in [2, 3]) SosAlert(mine: false, peer: p, hops: 1, at: DateTime(2026), attach: Attach(AttachKind.sos, key: 'k$p')),
    ]);
    s.openChat(4);
    await s.flush();
    expect(kv.data.keys.where((k) => k.startsWith('chat.')), hasLength(4));

    s.removeContact(2);
    await s.flush();
    expect(b.contacts.map((c) => c.name), ['ich', 'ben', 'cara', 'camp']);
    for (var i = 1; i < b.contacts.length; i++) {
      expect(b.contacts[i].index, i);
      expect(s.of(i).single.text, 'von ${b.contacts[i].name}');
    }
    expect(s.open, 3, reason: 'derselbe chat bleibt offen');
    expect(s.of(3).single.votes.keys.where((k) => k < 1000), unorderedEquals([0, 3]));
    expect(s.of(3).single.votes, hasLength(3), reason: 'die stimme zaehlt weiter');
    expect(s.typing, {2});
    expect(s.safePeer, {'y': 2});
    expect(s.sos.map((a) => a.peer), [0, 2], reason: 'der notruf bleibt, jetzt ohne namen');
    expect(s.verified, {'k1', 'k3', 'k4'});
    expect(kv.data.containsKey('chat.c_k2'), isFalse);
    expect(kv.data.values.join(), isNot(contains('von anna')));
    s.removeContact(3);
    expect(s.open, isNull, reason: 'der offene chat ist weg');
    s.dispose();
  });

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
    secret.code = '1984';
    ses.addListener(() => hidden = hidden || !ses.ready);

    final w = ses.wipe();
    expect(identical(ses.wipe(), w), isTrue, reason: 'zweimal ausgeloest ist einmal');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(log, ['daten']);
    expect(ble.stops, 1, reason: 'haengt gerade');
    expect(secret.v, isNull, reason: 'schluessel ist schon weg');
    expect(secret.code, isNull, reason: 'der code des taschenrechners auch');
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

  test('code des taschenrechners liegt im schluesselbund', () async {
    final kv = MemStore(), secret = LockedSecret();
    Session session() => Session(kv: kv, secret: secret, ble: null, device: FakeDevice());
    // aeltere version: der code stand in einer datei
    await kv.write('calcCode', '1984');
    await kv.write('calc', '1');
    var ses = session();
    await ses.prepare();
    expect(ses.calc, isTrue);
    expect(secret.code, '1984');
    expect(kv.data.values, isNot(contains('1984')));
    ses.dispose();

    // schluesselbund beim start gesperrt: getarnt bleiben, danach geht der code
    secret.locked = true;
    ses = session();
    await ses.prepare();
    expect(ses.calc, isTrue);
    expect(await ses.tryUnlock('1984'), isFalse);
    secret.locked = false;
    expect(await ses.tryUnlock('1111'), isFalse);
    expect(await ses.tryUnlock('1984'), isTrue);
    ses.dispose();

    // schreiben geht nicht: lieber in der datei als ausgesperrt
    secret.locked = true;
    ses = session();
    await ses.prepare();
    await ses.startCalc('2222');
    expect(await ses.tryUnlock('2222'), isTrue);
    expect(kv.data['calcCode'], '2222');
    ses.dispose();
  });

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
