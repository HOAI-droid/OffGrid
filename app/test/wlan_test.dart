// WLAN von Handy zu Handy: echte TCP-Verbindungen ueber 127.0.0.1.
// Teil 1 ohne Rust (nur Transport), Teil 2 mit zwei echten Knoten.
//
// Braucht fuer Teil 2 die Rust-Bibliothek fuer den Rechner:  cd rust && cargo build
import 'dart:async';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/live_backend.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/net/wlan.dart';
import 'package:offgrid/src/rust/frb_generated.dart';
import 'package:og_ble/og_ble.dart';

const _lib = 'rust/target/debug/libog_bridge.so';

Future<void> _until(bool Function() ok, {int ms = 3000}) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (!ok()) {
    if (DateTime.now().isAfter(end)) throw TimeoutException('zu lange');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  final have = File(_lib).existsSync();

  setUpAll(() async {
    if (have) await RustLib.init(externalLibrary: ExternalLibrary.open(_lib));
  });

  test('adressen lesen', () {
    expect(WlanTransport.parseAddress('192.168.1.5'), ('192.168.1.5', WlanTransport.defaultPort));
    expect(WlanTransport.parseAddress(' 10.0.0.2:5000 '), ('10.0.0.2', 5000));
    expect(WlanTransport.parseAddress('[fe80::1]:6000'), ('fe80::1', 6000));
    expect(WlanTransport.parseAddress('fe80::1'), ('fe80::1', WlanTransport.defaultPort));
  });

  test('finden, verbinden, stuecke in beide richtungen, trennen', () async {
    final hub = LocalDiscovery();
    final a = WlanTransport(port: 0, loopback: true, discovery: hub.member());
    final b = WlanTransport(port: 0, loopback: true, discovery: hub.member());
    final ea = <BleEvent>[], eb = <BleEvent>[];
    a.events.listen(ea.add);
    b.events.listen(eb.add);
    await a.start('og000001');
    await b.start('og000002');

    final found = ea.whereType<BleFound>().single;
    expect(found.name, 'og000002');
    expect(found.device, 'wlan:127.0.0.1:${b.boundPort}');
    expect(await a.addresses(), ['127.0.0.1:${a.boundPort}']);

    await a.connect(found.device);
    await _until(() => eb.whereType<BleLinkUp>().isNotEmpty);
    final la = ea.whereType<BleLinkUp>().single, lb = eb.whereType<BleLinkUp>().single;
    expect(la.central, isTrue);
    expect(lb.central, isFalse);
    expect(la.link, greaterThanOrEqualTo(WlanTransport.linkBase));
    expect(la.chunk, 512);

    // viele Stuecke am Stueck: TCP fasst zusammen oder teilt, die Grenzen bleiben
    final sent = [for (var i = 1; i <= 300; i++) Uint8List.fromList(List.generate(i % 512 + 1, (j) => (i + j) & 0xff))];
    for (final s in sent) {
      await a.send(la.link, s);
    }
    await b.send(lb.link, Uint8List.fromList([1, 2, 3]));
    await _until(() => eb.whereType<BleData>().length == sent.length && ea.whereType<BleData>().isNotEmpty);
    final got = eb.whereType<BleData>().toList();
    for (var i = 0; i < sent.length; i++) {
      expect(got[i].link, lb.link);
      expect(got[i].data, sent[i]);
    }
    expect(ea.whereType<BleData>().single.data, [1, 2, 3]);

    await a.disconnect(la.link);
    await _until(() => eb.whereType<BleLinkDown>().isNotEmpty);
    await a.stop();
    await b.stop();
  });

  test('nicht erreichbar: fehler, kein link', () async {
    final a = WlanTransport(port: 0, loopback: true);
    final ev = <BleEvent>[];
    a.events.listen(ev.add);
    await a.start('og000001');
    final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final dead = s.port;
    await s.close();
    await expectLater(a.connect('127.0.0.1:$dead'), throwsStateError);
    expect(ev.whereType<BleLinkUp>(), isEmpty);
    await a.stop();
  });

  test('zwei handys nur ueber wlan: kontakt, foto, sprache', () async {
    var now = DateTime(2026, 12, 7, 12);
    DateTime clock() => now;
    final air = LoopbackAir(); // Bluetooth-Ersatz, aber niemand wirbt: nur WLAN
    final hub = LocalDiscovery();
    Future<LiveBackend> phone(String name) => LiveBackend.open(
        ble: air.device(),
        wlan: WlanTransport(port: 0, loopback: true, discovery: hub.member()),
        kv: MemStore(),
        secret: MemSecret(),
        defaultName: name,
        clock: clock);
    final anna = await phone('anna');
    final ben = await phone('ben');
    expect(anna.engine, 'og-core · ble+wlan');
    expect(anna.wlanAddresses.single, startsWith('127.0.0.1:'));
    expect(anna.status, contains('wlan 127.0.0.1:'));

    final sa = ChatStore(anna, autoTick: false, clock: clock);
    final sb = ChatStore(ben, autoTick: false, clock: clock);
    Future<int> go(int ms, [bool Function()? done]) async {
      for (var t = 0; t < ms; t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        sa.tick(50);
        sb.tick(50);
        await Future<void>.delayed(const Duration(milliseconds: 2));
        if (done != null && done()) return t + 50;
      }
      return ms;
    }

    await go(3000, () => anna.nearby.isNotEmpty && ben.nearby.isNotEmpty);
    printOnFailure('anna: ${anna.log.join("\n")}\nben: ${ben.log.join("\n")}');
    expect(anna.nearby.single.name, 'ben');
    expect(WlanTransport.isLink(anna.nearby.single.link), isTrue);
    anna.addContact(anna.nearby.single.key);
    ben.addContact(ben.nearby.single.key);

    final rgba = Uint8List.fromList([for (var i = 0; i < 320 * 240; i++) ...[i % 320, i ~/ 320, 80, 255]]);
    final foto = anna.photo(rgba, 320, 240, cols: 96);
    sa.sendAttach(1, foto);
    final pcm = Int16List.fromList([for (var i = 0; i < 8000 * 5; i++) (9000 * ((i % 57) / 57 - .5)).round()]);
    sa.sendAttach(1, anna.voice(pcm, 8000));
    final ms = await go(20000, () => sb.of(1).length == 2);
    final got = sb.of(1);
    expect(got.map((m) => m.attach?.kind), [AttachKind.image, AttachKind.voice]);
    expect(got[0].attach!.shades, foto.shades);
    // ueber WLAN: Foto (96 spalten) + 5 s sprache in wenigen sekunden
    printOnFailure('dauer $ms ms');
    expect(ms, lessThan(8000));

    // von Hand verbinden (ohne Suche): drittes Handy kennt nur die Adresse
    final cara = await LiveBackend.open(
        ble: air.device(),
        wlan: WlanTransport(port: 0, loopback: true),
        kv: MemStore(),
        secret: MemSecret(),
        defaultName: 'cara',
        clock: clock);
    expect(await cara.wlanConnect(anna.wlanAddresses.single), isTrue);
    for (var t = 0; t < 2000 && cara.nearby.isEmpty; t += 50) {
      now = now.add(const Duration(milliseconds: 50));
      cara.step(50);
      sa.tick(50);
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(cara.nearby.single.name, 'anna');
    expect(await cara.wlanConnect('127.0.0.1:1'), isFalse);

    sa.dispose();
    sb.dispose();
    await anna.dispose();
    await ben.dispose();
    await cara.dispose();
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');
}
