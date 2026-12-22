import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/device.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';
import 'package:offgrid/map/maps.dart';
import 'package:offgrid/map/regions.dart';
import 'package:offgrid/screens/shell.dart' show NavBar;

import 'app_test.dart' show loadFonts, phone, frames, done;
import 'fake_backend.dart';
import 'fake_tiles.dart';
import 'finders.dart';

/// Luisenplatz in Darmstadt.
const lat = 49.8725, lon = 8.6512;
const here = (lat: lat, lon: lon, acc: 8.0);

void main() {
  setUpAll(() async {
    await loadFonts();
    setLang(Lang.de);
  });
  tearDown(() => setLang(Lang.de));

  late DateTime now;
  late FakeBackend b;
  late StreamController<({double lat, double lon, double acc})> gps;
  late ChatStore s;
  ({double lat, double lon, double acc})? fix;
  setUp(() => now = DateTime(2026, 12, 7, 12, 40));

  ChatStore make({KeyValueStore? kv, FakeBackend? on}) {
    b = on ?? FakeBackend();
    gps = StreamController.broadcast(sync: true);
    fix = here;
    s = ChatStore(b, autoTick: false, store: kv, clock: () => now)
      ..locate = (() async => fix)
      ..live.track = () => gps.stream;
    return s;
  }

  /// [sec] Sekunden vergehen.
  void pass(int sec) {
    now = now.add(Duration(seconds: sec));
    s.tick(sec * 1000);
  }

  /// [m] Meter noerdlich vom Anfang.
  void walk(double m) => gps.add((lat: lat + m / 111195, lon: lon, acc: 8.0));

  List<Attach> live() => [
    for (final (_, _, a) in b.attached)
      if (a.kind == AttachKind.live) a,
  ];

  test('anfang, neue staende hoechstens jede minute und nur mit bewegung, ende', () {
    make();
    expect(s.live.start(1, 60, here), isTrue);
    expect(gps.hasListener, isTrue);
    final m = s.of(1).single;
    expect(m.attach!.time, DateTime(2026, 12, 7, 13, 40));
    expect(m.attach!.liveAt, now);
    walk(100);
    expect(live(), hasLength(1), reason: 'noch keine minute');
    pass(5);
    pass(60);
    expect(m.attach!.mode, 1, reason: 'der andere versteht es');
    expect(s.of(1), hasLength(1), reason: 'die antwort ist keine nachricht');
    walk(10);
    expect(live(), hasLength(1), reason: 'kaum bewegt');
    walk(100);
    walk(200);
    expect(live(), hasLength(2));
    expect(live().last.mode, 1, reason: 'zwischenstand, nicht ueber lora');
    expect(b.cancelled, hasLength(1), reason: 'der alte stand ist ueberholt');
    expect(m.attach!.lat, closeTo(lat + 100 / 111195, 1e-9));
    expect(m.attach!.liveAt, now);
    for (var i = 2; i < 8; i++) {
      pass(60);
      walk(i * 100);
    }
    expect([for (final a in live()) a.mode], [0, 1, 1, 1, 1, 2, 1, 1], reason: 'alle 5 min auch ueber lora');
    s.live.end(m);
    expect((live().last.choice, live().last.lat), (1, 0));
    expect((m.attach!.choice, m.attach!.lat, m.attach!.time), (1, 0, now), reason: 'position ist weg');
    expect(gps.hasListener, isFalse);
    walk(5000);
    pass(3600);
    expect(live().last.choice, 1);
  });

  test('endet von selbst, auch ohne ende-nachricht', () {
    make();
    s.live.start(1, 15, here);
    pass(899);
    expect(s.live.running(), hasLength(1));
    expect(s.nextWake().difference(now).inSeconds, 1);
    pass(1);
    expect(s.live.running(), isEmpty);
    expect(gps.hasListener, isFalse);
    expect(live().where((a) => a.choice == 1), isEmpty);
  });

  test('ohne bewegung alle 10 min neu messen; ohne empfang nichts behaupten', () async {
    make();
    s.live.start(1, 60, here);
    pass(5);
    pass(594);
    await pumpEventQueue();
    expect(live(), hasLength(1));
    pass(1);
    await pumpEventQueue();
    expect(live(), hasLength(2));
    fix = null;
    final m = s.of(1).single, at = m.attach!.liveAt;
    pass(660);
    await pumpEventQueue();
    expect(live(), hasLength(2));
    expect(m.attach!.liveAt, at, reason: 'das alter bleibt ehrlich');
  });

  test('aeltere version: nur der anfang, nichts nachschieben', () async {
    make();
    b.knowsLive = false;
    s.live.start(1, 60, here);
    for (var i = 1; i < 30; i++) {
      pass(60);
      walk(i * 100);
      await pumpEventQueue();
    }
    expect(live(), hasLength(1));
    expect(s.live.unanswered(1, s.of(1).single), isTrue);
  });

  test('noch nicht angekommen: der anfang wird selten aufgefrischt', () {
    make();
    b.deliver = false;
    s.live.start(1, 60, here);
    final first = s.of(1).single.msgId;
    for (var i = 1; i <= 11; i++) {
      pass(60);
      walk(i * 100);
    }
    expect([for (final a in live()) a.mode], [0, 0]);
    expect(b.cancelled, [first]);
    expect(s.of(1), hasLength(1));
  });

  test('gruppe: jeder stand sofort, anfang und ende mit nummer', () {
    make();
    final g = s.createGroup('tour', const [])!;
    s.live.start(g, 60, here);
    pass(61);
    walk(100);
    pass(61);
    walk(200);
    s.live.end(s.of(g).single);
    expect([for (final a in live()) (a.mode, a.choice)], [(0, 0), (1, 0), (1, 0), (0, 1)]);
    expect(s.of(g).single.msgId, greaterThan(0));
  });

  Attach state(int id, double m, {int left = 3000, int minutes = 60, int mode = 0}) => Attach(
    AttachKind.live,
    num: id,
    lat: lat + m / 111195,
    lon: lon,
    accM: 8,
    timeS: DateTime(2026, 12, 7, 12, 40 + minutes).millisecondsSinceEpoch ~/ 1000,
    nums: [left],
    mode: mode,
  );
  void got(Attach a, {int id = 900}) {
    b.inject(MeshEv(EvKind.message, peer: 1, msgId: id, hops: 1, attach: a));
    s.tick(0);
  }

  test('empfangen: eine karte, immer der neueste stand, danach keine position mehr', () {
    make();
    got(state(7, 100, left: 3000));
    final m = s.of(1).single;
    expect((live().single.num, live().single.choice), (7, 2), reason: 'verstanden');
    got(state(7, 300, left: 2900), id: 901);
    got(state(7, 200, left: 2950), id: 902);
    expect(s.of(1), hasLength(1));
    expect(m.attach!.lat, closeTo(lat + 300 / 111195, 1e-9), reason: 'aelteres kommt zu spaet');
    expect(live(), hasLength(1), reason: 'nur einmal antworten');
    // ein neues teilen loest das alte ab
    got(state(8, 0), id: 903);
    expect(m.attach!.choice, 1);
    expect(s.live.running().single.$2.attach!.num, 8);
    got(const Attach(AttachKind.live, num: 8, choice: 1), id: 904);
    expect(s.live.running(), isEmpty);
    got(state(8, 500, left: 10), id: 905);
    expect(s.live.running(), isEmpty, reason: 'beendet bleibt beendet');
    expect(s.of(1), hasLength(2));
    // abgelaufen oder aus einer falsch gehenden uhr
    got(state(9, 0, minutes: 0), id: 906);
    got(state(10, 0, minutes: 60 * 48), id: 907);
    expect(s.of(1), hasLength(2));
  });

  test('geloescht heisst geloescht, auch wenn noch staende kommen', () {
    make();
    got(state(7, 100));
    s.deleteMsg(1, s.of(1).single);
    got(state(7, 200, left: 2000), id: 901);
    expect(s.of(1), isEmpty);
    expect(s.live.running(), isEmpty);
  });

  test('unsichtbar, blockieren, loeschen: teilen hoert sofort auf', () {
    for (final (what, act) in <(String, void Function())>[
      ('unsichtbar', () => s.setProtect(Protect.hidden)),
      ('blockiert', () => s.setBlocked(1, true)),
      ('nachricht', () => s.deleteMsg(1, s.of(1).single)),
      ('chat', () => s.clearChat(1)),
      ('kontakt', () => s.removeContact(1)),
    ]) {
      make();
      s.live.start(1, 60, here);
      pass(5);
      act();
      expect(s.live.running(), isEmpty, reason: what);
      expect(live().last.choice, 1, reason: what);
      expect(gps.hasListener, isFalse, reason: what);
    }
  });

  test('unsichtbar kann man nicht anfangen', () {
    make(on: _Hidden());
    expect(s.live.start(1, 60, here), isFalse);
    expect(b.attached, isEmpty);
  });

  test('neustart: laeuft weiter; aus einer sicherung nicht', () async {
    final kv = MemStore();
    make(kv: kv, on: _Keyed());
    s.live.start(1, 60, here);
    s.live.start(2, 15, here);
    await s.flush();
    await pumpEventQueue();
    final files = s.backupFiles();
    now = now.add(const Duration(minutes: 20));
    make(kv: kv, on: _Keyed());
    await s.load();
    expect([for (final (p, _) in s.live.running()) p], [1]);
    expect(gps.hasListener, isTrue);
    expect(s.of(2).single.attach!.choice, 1, reason: 'inzwischen abgelaufen');
    // anderes handy: nur die chats
    final other = MemStore();
    for (final e in files.entries) {
      await other.write(e.key, e.value);
    }
    make(kv: other, on: _Keyed());
    await s.load();
    expect(s.live.running(), isEmpty);
    expect(gps.hasListener, isFalse);
    expect(live(), isEmpty);
    expect(s.of(1).single.attach!.choice, 1);
  });

  test('nachrichten, die sich loeschen: die zeit laeuft erst nach dem ende', () {
    make();
    s.setTtl(1, 60);
    s.live.start(1, 240, here);
    pass(5);
    pass(7200);
    expect(s.live.running(), hasLength(1));
    s.live.end(s.live.running().single.$2);
    final m = s.of(1).last;
    expect(m.until, now.millisecondsSinceEpoch + 3600000);
  });

  // ------------------------------------------------------------ oberflaeche

  final bytes = File('test/fixtures/darmstadt.ogk').readAsBytesSync();

  Future<FakeDevice> app(WidgetTester t, {double scale = 1}) async {
    await phone(t);
    final maps = MapsService(store: MemPackStore(), source: FakeTiles(), kv: MemStore());
    await t.runAsync(() async {
      await Regions.load();
      await maps.init();
      await maps.import(Stream.value(bytes));
    });
    make();
    s.here = here;
    final d = FakeDevice(fix: const Fix(lat, lon, 8));
    s.live.track = () => d.track(title: 'OffGrid', text: tr.liveTitle).map((f) => (lat: f.lat, lon: f.lon, acc: f.accM));
    await t.pumpWidget(
      OffGridApp(
        session: Session.fixed(s, maps: maps, device: d),
        stage: Stage.app,
      ),
    );
    await t.pump();
    return d;
  }

  testWidgets('chat: fuer 1 stunde teilen; karte: balken und ben', (t) async {
    await app(t);
    s.openChat(1);
    await frames(t, 24);
    await t.tap(findText('[+]'));
    await frames(t, 4);
    await t.tap(findText('[*] position'));
    await frames(t, 24);
    expect(findTextContaining('Endet von selbst um 13:40'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/live_ask.png'));
    await t.tap(findText('[ TEILEN ]'));
    await frames(t, 4);
    pass(5);
    got(state(7, 210, left: 2570, minutes: 42));
    now = now.add(const Duration(seconds: 55));
    s.tick(0);
    await frames(t, 24);
    expect(findText('noch 59 min · bis 13:40'), findsOneWidget);
    expect(findText('noch 41 min'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/live_chat.png'));

    await t.tap(findText('> auf der karte'));
    await frames(t, 24);
    expect(findText('[*] live an ben · 59 min'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/live_map.png'));
    await t.tap(findText('[beenden]'));
    await frames(t, 4);
    expect(findText('[beenden]'), findsNothing);
    expect(s.live.running(mine: true), isEmpty);
    // auch ben hoert auf: kein zeichen mehr auf der karte
    got(const Attach(AttachKind.live, num: 7, choice: 1), id: 902);
    await frames(t, 4);
    expect(findTextContaining('ben · '), findsNothing);
    done();
  });

  testWidgets('passt in jeder sprache, auch mit grosser schrift', (t) async {
    await app(t);
    t.platformDispatcher.textScaleFactorTestValue = 1.25;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final l in Lang.values) {
      setLang(l);
      s.openChat(1);
      await frames(t, 4);
      await t.tap(findText('[+]'));
      await frames(t, 4);
      await t.tap(findText(tr.position));
      await frames(t, 4);
      expect(findTextContaining(tr.liveShare), findsWidgets);
      expect(t.takeException(), isNull, reason: l.name);
      await t.tap(findText('[ ${tr.liveShare} ]'));
      await frames(t, 4);
      s.openChat(null);
      await frames(t, 2);
      await t.tap(findText(NavBar.label(tr.tabs[1])));
      await frames(t, 4);
      expect(findTextContaining('[*] ${tr.liveTo('ben')}'), findsOneWidget);
      expect(t.takeException(), isNull, reason: l.name);
    }
    done();
  });
}

/// Gespeichert wird nur, wer einen Schluessel hat.
class _Keyed extends FakeBackend {
  _Keyed() {
    for (final c in [...contacts]) {
      contacts[c.index] = Contact(
        index: c.index,
        key: 'k${c.index}',
        name: c.name,
        handle: c.handle,
        fingerprint: c.fingerprint,
        logoStyle: c.logoStyle,
        logoVariant: c.logoVariant,
        hops: c.hops,
      );
    }
  }
}

class _Hidden extends FakeBackend {
  @override
  int get protect => Protect.hidden;
}
