// Browser per Web Bluetooth an einem Handy: die Transportschicht allein und
// ein echter Austausch mit zwei Rust-Kernen (Browser als Zentrale, Handy als
// Gegenstelle). Web Bluetooth selbst ist durch einen Ersatz nachgebildet.
//
// Braucht fuer den zweiten Teil die Rust-Bibliothek:  cd rust && cargo build
import 'dart:async';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/live_backend.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/net/web_ble.dart';
import 'package:offgrid/src/rust/frb_generated.dart';
import 'package:og_ble/og_ble.dart';

const _lib = 'rust/target/debug/libog_bridge.so';

/// Web Bluetooth nachgebildet: [next] ist das Geraet, das die Auswahl liefert.
class _FakeGatt implements GattApi {
  _FakeGatt({this.present = true, this.on = true});
  @override
  final bool present;
  bool on;
  _FakeLink? next;
  int asked = 0;

  @override
  Future<bool> availability() async => on;

  @override
  Future<GattLink?> request() async {
    asked++;
    return next;
  }
}

/// Ein Geraet am anderen Ende. Ohne [phone] werden Schreibvorgaenge nur gesammelt.
class _FakeLink implements GattLink {
  _FakeLink(this.id, {this.phone});
  @override
  final String id;
  @override
  String get name => id;
  final _PeriphBle? phone;
  final written = <Uint8List>[];
  void Function(Uint8List)? _onData;
  void Function()? _closed;
  int opens = 0;
  bool fail = false;
  int? _plink;

  @override
  set onClosed(void Function() f) => _closed = f;

  @override
  Future<void> open(void Function(Uint8List data) onData) async {
    if (fail) throw StateError('nicht erreichbar');
    opens++;
    _onData = onData;
    _plink = phone?.accept(this);
  }

  @override
  Future<void> write(Uint8List data) async {
    written.add(data);
    final p = phone, l = _plink;
    if (p != null && l != null) p.ctl.add(BleData(l, data));
  }

  /// Daten vom Geraet an den Browser.
  void notify(Uint8List d) => _onData?.call(d);

  /// Verbindung reisst ab.
  void drop() {
    final p = phone, l = _plink;
    if (p != null && l != null) p.ctl.add(BleLinkDown(l));
    _plink = null;
    _closed?.call();
  }

  @override
  Future<void> close() async => drop();
}

/// Handy als Gegenstelle: nimmt Verbindungen an, sendet per Benachrichtigung.
class _PeriphBle implements BleTransport {
  final ctl = StreamController<BleEvent>.broadcast();
  final _links = <int, _FakeLink>{};
  var _next = 100;

  int accept(_FakeLink l) {
    final id = _next++;
    _links[id] = l;
    // wie Android: Handy-seitig grosse Stuecke (MTU ausgehandelt)
    ctl.add(BleLinkUp(id, 182));
    return id;
  }

  @override
  Stream<BleEvent> get events => ctl.stream;
  @override
  Future<void> start(String name) async => ctl.add(const BleStateChanged(BleState.on));
  @override
  Future<void> send(int link, Uint8List data) async => _links[link]?.notify(data);
  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false}) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> connect(String device) async {}
  @override
  Future<void> disconnect(int link) async => _links.remove(link)?.drop();
}

void main() {
  group('transport', () {
    test('ohne web bluetooth: nicht vorhanden, keine auswahl', () async {
      final t = WebBleTransport(_FakeGatt(present: false));
      final ev = <BleEvent>[];
      t.events.listen(ev.add);
      await t.start('x');
      await pumpEventQueue();
      expect((ev.single as BleStateChanged).state, BleState.unsupported);
      expect(t.canPick, isFalse);
    });

    test('bluetooth aus: off', () async {
      final t = WebBleTransport(_FakeGatt(on: false));
      final ev = <BleEvent>[];
      t.events.listen(ev.add);
      await t.start('x');
      await pumpEventQueue();
      expect((ev.single as BleStateChanged).state, BleState.off);
    });

    test('auswahl, verbindung, daten, reihenfolge, abbruch und neuer versuch', () async {
      final api = _FakeGatt();
      final t = WebBleTransport(api, retryEvery: Duration.zero, retries: 3);
      final ev = <BleEvent>[];
      t.events.listen(ev.add);
      await t.start('x');
      expect(t.canPick, isTrue);

      // abgebrochen: nichts passiert
      await t.pick();
      expect(api.asked, 1);

      final dev = _FakeLink('handy');
      api.next = dev;
      await t.pick();
      await pumpEventQueue();
      final up = ev.whereType<BleLinkUp>().single;
      expect((up.chunk, up.central, up.device), (WebBleTransport.writeChunk, true, 'handy'));

      // nochmal dasselbe geraet: keine zweite verbindung
      await t.pick();
      expect(ev.whereType<BleLinkUp>().length, 1);

      dev.notify(Uint8List.fromList([1, 2, 3]));
      await pumpEventQueue();
      expect(ev.whereType<BleData>().single.data, [1, 2, 3]);

      // schreiben der reihe nach
      unawaited(t.send(up.link, Uint8List.fromList([1])));
      unawaited(t.send(up.link, Uint8List.fromList([2])));
      await t.send(up.link, Uint8List.fromList([3]));
      expect(dev.written.map((w) => w.single), [1, 2, 3]);

      // abriss: down, dann von selbst wieder verbunden (gleiche verbindungsnummer)
      dev.drop();
      await pumpEventQueue();
      expect(ev.whereType<BleLinkDown>().single.link, up.link);
      expect(ev.whereType<BleLinkUp>().length, 2);
      expect(ev.whereType<BleLinkUp>().last.link, up.link);
      expect(dev.opens, 2);

      // geraet bleibt weg: nach den versuchen aufgegeben, neue auswahl moeglich
      dev.fail = true;
      dev.drop();
      await pumpEventQueue(times: 50);
      expect(ev.whereType<BleLinkUp>().length, 2);
      dev.fail = false;
      await t.pick();
      await pumpEventQueue();
      expect(ev.whereType<BleLinkUp>().length, 3);
    });
  });

  group('browser und handy mit echtem kern', () {
    final have = File(_lib).existsSync();
    setUpAll(() async {
      if (have) await RustLib.init(externalLibrary: ExternalLibrary.open(_lib));
    });

    var now = DateTime(2026, 12, 9, 12);
    DateTime clock() => now;

    Future<void> run(List<LiveBackend> ps, int ms, [List<List<MeshEv>>? ev]) async {
      for (var t = 0; t < ms; t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        for (var i = 0; i < ps.length; i++) {
          final e = ps[i].step(50);
          ev?[i].addAll(e);
        }
        await Future<void>.delayed(Duration.zero);
      }
    }

    test('verbinden, kontakt, nachricht hin, SOS zurueck', () async {
      final phoneBle = _PeriphBle();
      final api = _FakeGatt();
      final web = await LiveBackend.open(
        ble: WebBleTransport(api, retryEvery: Duration.zero),
        kv: MemStore(),
        secret: MemSecret(),
        defaultName: 'web',
        clock: clock,
      );
      final phone = await LiveBackend.open(ble: phoneBle, kv: MemStore(), secret: MemSecret(), defaultName: 'handy', clock: clock);
      await run([web, phone], 200);
      expect(web.radioIssue, RadioIssue.pick, reason: 'browser: erst ein geraet waehlen');
      expect(web.connected, isFalse);

      final dev = _FakeLink('handy', phone: phoneBle);
      api.next = dev;
      await web.fixRadio();
      await run([web, phone], 1500);
      printOnFailure('web: ${web.log.join("\n")}\nhandy: ${phone.log.join("\n")}');
      expect(web.radioIssue, isNull);
      expect(web.connected, isTrue);
      expect(web.nearby.map((n) => n.name), ['handy']);
      expect(phone.nearby.map((n) => n.name), ['web']);
      expect(
        // die Vorstellung (bis zum Ende-Bit) in kleinen Stuecken; danach kennt der
        // Browser die Paketgroesse aus dem HELLO des Handys
        dev.written.take(dev.written.indexWhere((w) => w[0] & 0x80 != 0) + 1).every((w) => w.length <= WebBleTransport.writeChunk) &&
            dev.written.every((w) => w.length <= 182),
        isTrue,
        reason: 'browser schreibt anfangs hoechstens 20 bytes am stueck',
      );

      web.addContact(web.nearby.single.key);
      phone.addContact(phone.nearby.single.key);
      final ev = [<MeshEv>[], <MeshEv>[]];
      final s = web.sendText(1, 'hallo aus dem browser, alles gut bei euch?');
      await run([web, phone], 3000, ev);
      expect(ev[1].where((e) => e.kind == EvKind.message).single.text, 'hallo aus dem browser, alles gut bei euch?');
      expect(ev[0].any((e) => e.kind == EvKind.delivered && e.msgId == s.msgId), isTrue);

      phone.sendSos(50.11, 8.68, 12, 1);
      await run([web, phone], 3000, ev);
      expect(ev[0].any((e) => e.kind == EvKind.sos), isTrue, reason: 'notruf erreicht den browser');

      dev.drop();
      await run([web, phone], 500);
      expect(web.connected, isTrue, reason: 'nach abriss von selbst wieder verbunden');
      await web.dispose();
      await phone.dispose();
    }, skip: File(_lib).existsSync() ? false : 'rust-bibliothek fehlt');
  });
}
