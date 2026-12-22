// Internet-Weg (Punkt 14b): Relay-Pool gegen ein nachgebautes Nostr-Relay im
// Speicher, dann zwei Handys mit echtem Rust-Kern, die sich nur uebers
// Internet erreichen (kein Bluetooth dazwischen).
//
// Braucht die Rust-Bibliothek fuer den Rechner:  cd rust && cargo build
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/live_backend.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/net/relays.dart';
import 'package:offgrid/src/rust/frb_generated.dart';
import 'package:qr/qr.dart';

const _lib = 'rust/target/debug/libog_bridge.so';

/// Ein Nostr-Relay im Speicher: speichert Ereignisse, beantwortet REQ mit
/// passenden gespeicherten (Filter `kinds`, `#x`, `since`) und schickt neue
/// an passende Abos weiter.
class FakeRelay {
  final events = <Map<String, dynamic>>[];
  final _socks = <_FakeSock>[];
  bool online = true;
  int connects = 0;

  Future<RelaySocket> connect(String url) async {
    if (!online) throw const SocketException('offline');
    connects++;
    final s = _FakeSock(this);
    _socks.add(s);
    return s;
  }

  /// Alle Verbindungen trennen und keine neuen annehmen.
  void goOffline() {
    online = false;
    for (final s in List.of(_socks)) {
      s.drop();
    }
  }

  static bool _match(Map<String, dynamic> f, Map<String, dynamic> ev) {
    final kinds = f['kinds'] as List<dynamic>?;
    if (kinds != null && !kinds.contains(ev['kind'])) return false;
    final since = f['since'] as int?;
    if (since != null && (ev['created_at'] as int) < since) return false;
    final xs = f['#x'] as List<dynamic>?;
    if (xs != null) {
      final tags = [
        for (final t in ev['tags'] as List<dynamic>)
          if ((t as List)[0] == 'x') t[1],
      ];
      if (!tags.any(xs.contains)) return false;
    }
    return true;
  }

  void _onMessage(_FakeSock s, String m) {
    final j = jsonDecode(m) as List<dynamic>;
    switch (j[0]) {
      case 'EVENT':
        final ev = j[1] as Map<String, dynamic>;
        s.push(jsonEncode(['OK', ev['id'], true, '']));
        if (events.any((e) => e['id'] == ev['id'])) return;
        events.add(ev);
        for (final o in _socks) {
          for (final MapEntry(key: sub, value: f) in o.subs.entries) {
            if (_match(f, ev)) o.push(jsonEncode(['EVENT', sub, ev]));
          }
        }
      case 'REQ':
        final sub = j[1] as String;
        final f = j[2] as Map<String, dynamic>;
        s.subs[sub] = f;
        for (final ev in events) {
          if (_match(f, ev)) s.push(jsonEncode(['EVENT', sub, ev]));
        }
        s.push(jsonEncode(['EOSE', sub]));
    }
  }
}

class _FakeSock implements RelaySocket {
  _FakeSock(this.relay);
  final FakeRelay relay;
  final _ctl = StreamController<String>();
  final subs = <String, Map<String, dynamic>>{};

  void push(String m) {
    if (!_ctl.isClosed) _ctl.add(m);
  }

  void drop() {
    relay._socks.remove(this);
    _ctl.close();
  }

  @override
  Stream<String> get messages => _ctl.stream;

  @override
  void send(String text) {
    if (_ctl.isClosed) return;
    scheduleMicrotask(() => relay._onMessage(this, text));
  }

  @override
  Future<void> close() async => drop();
}

Future<void> settle([int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

String event(String x, String id, int created) => jsonEncode([
  'EVENT',
  {
    'id': id,
    'pubkey': '00',
    'created_at': created,
    'kind': ogKind,
    'tags': [
      ['x', x],
      ['r', 'aaaabbbbccccdddd'],
    ],
    'content': 'Zm9v',
    'sig': '00',
  },
]);

void main() {
  final have = File(_lib).existsSync();

  setUpAll(() async {
    if (have) await RustLib.init(externalLibrary: ExternalLibrary.open(_lib));
  });

  group('relay-pool', () {
    test('abo, senden, empfangen; doppelt ueber zwei relays nur einmal', () async {
      final r1 = FakeRelay(), r2 = FakeRelay();
      Future<RelaySocket> con(String u) => (u.contains('one') ? r1 : r2).connect(u);
      final a = RelayPool(['wss://one', 'wss://two'], connect: con);
      final b = RelayPool(['wss://one', 'wss://two'], connect: con);
      final got = <(String, String, int)>[];
      var changes = 0;
      b.onEvent = (c, r, t) => got.add((c, r, t));
      b.onChange = () => changes++;
      a.start();
      b.start();
      await settle();
      expect(a.up, 2);
      expect(b.up, 2);
      expect(changes, greaterThanOrEqualTo(2));
      b.subscribe(['tag1'], 1000);
      await settle();

      a.publish(event('tag1', 'e1', 2000));
      a.publish(event('other', 'e2', 2000));
      await settle();
      expect(r1.events.length, 2);
      expect(r2.events.length, 2);
      // nur die abonnierte Marke, und nur einmal, obwohl beide Relays sie haben
      expect(got, [('Zm9v', 'aaaabbbbccccdddd', 2000)]);
      await a.stop();
      await b.stop();
      expect(b.up, 0);
    });

    test('ohne relay vorgemerkt, beim verbinden nachgereicht; aeltere als since nicht', () async {
      final r = FakeRelay()..online = false;
      final a = RelayPool(['wss://one'], connect: r.connect);
      a.start();
      await settle();
      expect(a.up, 0);
      expect(a.relays.single.$2, RelayState.failed);
      a.publish(event('t', 'q1', 5000));
      r.online = true;
      a.kick();
      await settle();
      expect(a.up, 1);
      expect(r.events.map((e) => e['id']), ['q1']);

      r.events.add((jsonDecode(event('t', 'old', 100)) as List)[1] as Map<String, dynamic>);
      final b = RelayPool(['wss://one'], connect: r.connect);
      final got = <String>[];
      b.onEvent = (c, rep, t) => got.add('$t');
      b.start();
      b.subscribe(['t'], 1000);
      await settle();
      expect(got, ['5000']);
      await a.stop();
      await b.stop();
    });

    test('relay faellt aus: verbunden-zahl sinkt, neuer versuch nach pause', () async {
      final r = FakeRelay();
      final a = RelayPool(['wss://one'], connect: r.connect);
      a.start();
      await settle();
      expect(a.up, 1);
      r.goOffline();
      await settle();
      expect(a.up, 0);
      r.online = true;
      a.kick();
      await settle();
      expect(a.up, 1);
      expect(r.connects, 2);
      await a.stop();
    });
  });

  group('zwei handys nur uebers internet', skip: have ? false : 'Rust-Bibliothek fehlt (cd rust && cargo build)', () {
    var now = DateTime(2026, 12, 10, 12);
    DateTime clock() => now;

    Future<LiveBackend> phone(FakeRelay relay, String name, {KeyValueStore? kv, LoopbackAir? air}) => LiveBackend.open(
      ble: (air ?? LoopbackAir()).device(),
      kv: kv ?? MemStore(),
      secret: MemSecret(),
      defaultName: name,
      clock: clock,
      relayConnect: relay.connect,
      relayUrls: const ['wss://fake'],
    );

    LoopbackAir? air;

    Future<List<List<MeshEv>>> run(List<LiveBackend> ps, int ms) async {
      final ev = [for (final _ in ps) <MeshEv>[]];
      for (var t = 0; t < ms; t += 100) {
        now = now.add(const Duration(milliseconds: 100));
        if (t % 1000 == 0) air?.announceAll();
        for (var i = 0; i < ps.length; i++) {
          ev[i].addAll(ps[i].step(100));
        }
        await settle(5);
      }
      return ev;
    }

    test('nachricht, zugestellt, gelesen ohne funk; relay haelt sie, bis der andere online ist', () async {
      final relay = FakeRelay();
      // kennengelernt auf dem Festival (Bluetooth), dann getrennt
      air = LoopbackAir();
      final anna = await phone(relay, 'anna', air: air);
      final ben = await phone(relay, 'ben', air: air);
      await run([anna, ben], 1500);
      printOnFailure('anna: ${anna.log.join("\n")}\nben: ${ben.log.join("\n")}');
      expect(anna.netOn, isTrue);
      expect(anna.netState, (up: 1, total: 1));
      anna.addContact(ben.contacts.first.key);
      ben.addContact(anna.contacts.first.key);
      expect(anna.contacts.length, 2);
      air!.separate(anna, ben);
      await run([anna, ben], 500);
      expect(anna.nearby, isEmpty);
      final before = relay.events.length;

      final s = anna.sendText(1, 'bin am bahnhof');
      var ev = await run([anna, ben], 1500);
      final m = ev[1].where((e) => e.kind == EvKind.message).single;
      expect(m.text, 'bin am bahnhof');
      expect(relay.events.length, greaterThan(before));
      expect(ev[0].any((e) => e.kind == EvKind.handed && e.msgId == s.msgId), isTrue);
      expect(ev[0].any((e) => e.kind == EvKind.delivered && e.msgId == s.msgId), isTrue);
      ben.markRead(m.msgId);
      ev = await run([anna, ben], 1500);
      expect(ev[0].any((e) => e.kind == EvKind.read && e.msgId == s.msgId), isTrue);

      // ben ist offline (internet aus), anna schreibt; spaeter holt ben es vom relay
      ben.setNetOn(false);
      await run([anna, ben], 300);
      expect(ben.netState?.up, 0);
      anna.sendText(1, 'wo bist du?');
      ev = await run([anna, ben], 1000);
      expect(ev[1].where((e) => e.kind == EvKind.message), isEmpty);
      ben.setNetOn(true);
      ev = await run([anna, ben], 1500);
      expect(ev[1].where((e) => e.kind == EvKind.message).map((e) => e.text), ['wo bist du?']);
      // nur verschluesselte, zufaellig signierte Ereignisse, kein Klartext beim Relay
      expect(relay.events.every((e) => !jsonEncode(e).contains('bahnhof')), isTrue);
      await anna.dispose();
      await ben.dispose();
      air = null;
    });

    test('kontakt-link: nie getroffen, nur der link; antwort, selbst loeschen, neuer link', () async {
      final relay = FakeRelay();
      air = null;
      final anna = await phone(relay, 'anna'), ben = await phone(relay, 'ben'), eve = await phone(relay, 'eve');
      anna.setProfile('anna', 4, 77);
      await run([anna, ben, eve], 1000);
      final link = 'schau: https://hoai-droid.github.io/OffGrid/k/#${anna.myCard()} bis dann';
      final c = ben.readCard(link)!;
      expect((c.name, c.key, c.fingerprint, c.logoStyle, c.logoVariant), ('anna', anna.contacts.first.key, anna.contacts.first.fingerprint, 4, 77));
      expect(ben.readCard('offgrid://k/${anna.myCard()}')!.key, c.key);
      expect(ben.readCard(link.replaceFirst('#', '#x')), isNull, reason: 'verstuemmelt');
      expect(anna.linkContact(anna.readCard(link)!), -1, reason: 'eigener link');

      expect(ben.linkContact(c), 1);
      expect(ben.linkWaiting, {c.key});
      final sent = ben.sendText(1, 'hallo anna');
      var ev = await run([anna, ben, eve], 3000);
      expect(anna.contacts[1].handle, ben.contacts.first.handle, reason: 'name aus der vorstellung');
      expect(anna.contacts[1].viaLink, isTrue);
      expect(ev[0].where((e) => e.kind == EvKind.linked).single.peer, 1);
      expect(ev[0].where((e) => e.kind == EvKind.message).map((e) => e.text), ['hallo anna'], reason: 'die vorstellung ist keine nachricht');
      expect(ev[1].any((e) => e.kind == EvKind.delivered && e.msgId == sent.msgId), isTrue);
      expect(ben.linkWaiting, isEmpty);
      anna.keepContact(1);
      expect(anna.contacts[1].viaLink, isFalse);

      // antwort und selbst loeschen kommen so an, wie sie gesendet wurden
      anna.sendText(1, 'hallo ben', wrap: Extra(reply: sent.msgId, ttl: 60));
      anna.sendSticker(1, 7, wrap: Extra(reply: sent.msgId));
      anna.sendTimer(1, 1440);
      ev = await run([anna, ben, eve], 3000);
      final got = ev[1].where((e) => e.kind == EvKind.message).toList();
      expect(got.map((e) => (e.text, e.wrap.reply, e.wrap.ttl, e.timer)), [
        ('hallo ben', sent.msgId, 60, null),
        ('[sticker:7]', sent.msgId, null, null),
        ('[loescht sich nach 1440 min]', null, null, 1440),
      ]);

      // neuer link: der alte nuetzt nichts mehr
      final old = anna.myCard();
      final fresh = anna.myCard(renew: true);
      expect(fresh, isNot(old));
      eve.linkContact(eve.readCard(old)!);
      ev = await run([anna, ben, eve], 3000);
      expect(anna.contacts.length, 2);
      expect(eve.linkWaiting, isNotEmpty);
      eve.linkContact(eve.readCard(fresh)!);
      await run([anna, ben, eve], 3000);
      expect(anna.contacts.last.name, 'eve');
      expect(relay.events.every((e) => !jsonEncode(e).contains(anna.contacts.first.key)), isTrue);
      for (final p in [anna, ben, eve]) {
        await p.dispose();
      }
    });

    test('qr-code: vom bildschirm abfotografiert wieder lesbar', () async {
      final p = await phone(FakeRelay(), 'anna');
      final text = 'https://hoai-droid.github.io/OffGrid/k/#${p.myCard()}';
      final q = QrImage(QrCode(payload: QrPayload.fromString(text)));
      const s = 6;
      final n = (q.moduleCount + 8) * s, px = Uint8List(n * n * 4);
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final (mx, my) = (x ~/ s - 4, y ~/ s - 4);
          final dark = mx >= 0 && my >= 0 && mx < q.moduleCount && my < q.moduleCount && q.isDark(my, mx);
          px.setRange((y * n + x) * 4, (y * n + x) * 4 + 4, dark ? const [9, 11, 10, 255] : const [238, 242, 238, 255]);
        }
      }
      expect(await p.readQr(px, n, n), text);
      await p.dispose();
    });

    test('schutzmodus trennt das internet; einstellungen bleiben gespeichert', () async {
      final relay = FakeRelay();
      final kv = MemStore();
      final anna = await phone(relay, 'anna', kv: kv);
      await run([anna], 300);
      expect(anna.netState?.up, 1);
      anna.setProtect(Protect.quiet);
      await run([anna], 300);
      expect(anna.netState?.up, 0);
      expect(anna.relays.single.$2, RelayState.off);
      anna.setProtect(Protect.normal);
      await run([anna], 300);
      expect(anna.netState?.up, 1);

      anna.setNetMobile(false);
      anna.setNetOn(false);
      await run([anna], 300);
      expect(anna.netState?.up, 0);
      await anna.persist();
      await anna.dispose();
      expect(await kv.read('net'), '0');
      expect(await kv.read('netMobile'), '0');

      final again = await phone(relay, 'anna', kv: kv);
      await run([again], 300);
      expect(again.netOn, isFalse);
      expect(again.netMobile, isFalse);
      expect(again.netState?.up, 0);
      await again.dispose();
    });

    test('ohne relay-anbindung gibt es den internet-weg nicht', () async {
      final b = await LiveBackend.open(ble: LoopbackAir().device(), kv: MemStore(), secret: MemSecret(), clock: clock);
      expect(b.netState, isNull);
      expect(b.relays, isEmpty);
      await b.dispose();
    });
  });
}
