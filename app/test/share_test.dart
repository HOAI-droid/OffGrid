// App weitergeben: Webserver auf dem Handy (Startseite, APK, Gast-Seite) und
// ein echter Browser-Gast, der ueber WebSocket ins Mesh kommt.
//
// Teil 2 braucht die Rust-Bibliothek (cd rust && cargo build), den Gast-Kern
// (tools/build_guest.sh) und node mit playwright; sonst wird er uebersprungen.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/live_backend.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/net/share_server.dart';
import 'package:offgrid/net/wlan.dart';
import 'package:offgrid/src/rust/frb_generated.dart';

const _lib = 'rust/target/debug/libog_bridge.so';

Future<Uint8List?> diskAsset(String name) async {
  final f = File('assets/guest/$name');
  return f.existsSync() ? f.readAsBytes() : null;
}

Future<(HttpClientResponse, List<int>)> get(int port, String path, {bool gzip = true}) async {
  final c = HttpClient()..autoUncompress = false;
  final rq = await c.get('127.0.0.1', port, path);
  if (!gzip) rq.headers.removeAll(HttpHeaders.acceptEncodingHeader);
  final rs = await rq.close();
  final body = await rs.fold<List<int>>([], (a, b) => a..addAll(b));
  c.close();
  return (rs, body);
}

void main() {
  final haveRust = File(_lib).existsSync();
  final haveWasm = File('assets/guest/og_web_bg.wasm').existsSync();

  setUpAll(() async {
    setLang(Lang.de);
    if (haveRust) await RustLib.init(externalLibrary: ExternalLibrary.open(_lib));
  });

  test('adressen: mobilfunk weg, hotspot zuerst', () {
    expect(sortAddresses([('rmnet_data0', '10.12.0.7'), ('wlan0', '192.168.1.23'), ('swlan0', '192.168.43.1'), ('tun0', '10.8.0.2')]), [
      '192.168.43.1',
      '192.168.1.23',
    ]);
  });

  test('startseite, apk, gast-seite mit texten, gzip, 404', () async {
    final dir = await Directory.systemTemp.createTemp('og');
    final apk = File('${dir.path}/app.apk')..writeAsBytesSync(List.generate(5000, (i) => i & 0xff));
    final s = ShareServer(asset: diskAsset, apk: () async => apk.path, port: 0, loopback: true);
    await s.start();
    final port = s.boundPort!;

    var (r, b) = await get(port, '/');
    final home = utf8.decode(b);
    expect(r.headers.contentType?.mimeType, 'text/html');
    expect(home, contains('href="/offgrid.apk"'));
    expect(home, contains('app für android laden'));
    expect(home.contains('href="/guest/"'), haveWasm);

    (r, b) = await get(port, '/offgrid.apk');
    expect(r.headers.contentType.toString(), 'application/vnd.android.package-archive');
    expect(b, apk.readAsBytesSync());
    expect(s.apkLoads, 1);

    (r, b) = await get(port, '/guest/');
    final page = utf8.decode(b);
    final m = RegExp(r'window\.OG=(\{.*?\})</script>').firstMatch(page)!;
    final og = jsonDecode(m.group(1)!) as Map<String, dynamic>;
    expect(og['tabSos'], 'notruf');
    expect(og['sosInNet'], 'notrufe im netz (%s)');
    expect(og['connected'], 'verbunden über %s');
    expect((og['phrases'] as Map)['20'], 'brauchen wasser');
    expect((og['catalog'] as List).first, [1, 0, null]);
    expect(og['peopleN'], '%s personen');
    expect(s.webLoads, 1);

    (r, b) = await get(port, '/guest/geheim.txt');
    expect(r.statusCode, 404);
    (r, b) = await get(port, '/etc/passwd');
    expect(r.statusCode, 404);

    if (haveWasm) {
      final raw = File('assets/guest/og_web_bg.wasm').readAsBytesSync();
      (r, b) = await get(port, '/guest/og_web_bg.wasm');
      expect(r.headers.value('content-encoding'), 'gzip');
      expect(r.headers.contentType?.mimeType, 'application/wasm');
      expect(gzip.decode(b), raw);
      expect(b.length, lessThan(raw.length ~/ 2), reason: 'komprimiert');
      (r, b) = await get(port, '/guest/og_web_bg.wasm', gzip: false);
      expect(r.headers.value('content-encoding'), isNull);
      expect(b, raw);
    }
    await s.stop();

    // ohne apk (iphone) und ohne gast-kern: nur ein hinweis
    final bare = ShareServer(asset: (_) async => null, port: 0, loopback: true);
    await bare.start();
    (r, b) = await get(bare.boundPort!, '/');
    expect(utf8.decode(b), allOf(isNot(contains('offgrid.apk')), contains('nichts zu laden')));
    await bare.stop();
  });

  test(
    'browser-gast kommt ueber websocket ins mesh: chat, gelesen, sicher',
    () async {
      // echte uhrzeit: der gast im browser verschluesselt mit dem tagesschluessel von heute
      var now = DateTime.now();
      DateTime clock() => now;
      final wlan = WlanTransport(port: 0, loopback: true);
      final anna = await LiveBackend.open(
        ble: LoopbackAir().device(),
        wlan: wlan,
        kv: MemStore(),
        secret: MemSecret(),
        defaultName: 'anna',
        clock: clock,
      );
      final store = ChatStore(anna, autoTick: false, clock: clock);
      final s = ShareServer(
        asset: diskAsset,
        port: 0,
        loopback: true,
        onGuest: (ws, from) => wlan.attachWebSocket(ws, from: from),
      );
      await s.start();

      final out = Directory('test/failures')..createSync(recursive: true);
      final p = await Process.start('node', ['test/guest_e2e.js', 'http://127.0.0.1:${s.boundPort}/guest/', out.path]);
      final stdout = p.stdout.transform(utf8.decoder).join();
      final stderr = p.stderr.transform(utf8.decoder).join();
      var exit = -1;
      unawaited(p.exitCode.then((c) => exit = c));
      var replied = false;
      final end = DateTime.now().add(const Duration(seconds: 60));
      while (exit < 0 && DateTime.now().isBefore(end)) {
        now = now.add(const Duration(milliseconds: 50));
        store.tick(50);
        if (!replied && anna.contacts.length == 2 && store.of(1).any((m) => !m.out)) {
          store.openChat(1); // gelesen
          store.send(1, 'hallo gast');
          replied = true;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final res = await stdout;
      printOnFailure('browser: $res\n${await stderr}\nanna: ${anna.log.join('\n')}');
      expect(exit, 0);
      final j = jsonDecode(res.trim().split('\n').last) as Map<String, dynamic>;
      expect(j['ok'], isTrue);
      expect(j['errors'], isEmpty);
      expect(j['status'], 'verbunden über anna#${anna.contacts.first.handle.split('#').last}');
      expect(anna.contacts[1].name, 'gast', reason: 'gast automatisch als kontakt');
      expect(store.of(1).first.text, 'hallo vom browser');
      // nach der meldung des gasts: noch kurz laufen lassen
      for (var i = 0; i < 40 && store.safes.isEmpty; i++) {
        now = now.add(const Duration(milliseconds: 50));
        store.tick(50);
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(store.safes.single.text, 'gast');
      expect(s.guests, 1);
      printOnFailure('bereit nach ${j['ready']} ms');
      store.dispose();
      await s.stop();
      await anna.dispose();
    },
    timeout: const Timeout(Duration(seconds: 90)),
    skip: !haveRust
        ? 'rust-bibliothek fehlt ($_lib)'
        : !haveWasm
        ? 'gast-kern fehlt (tools/build_guest.sh)'
        : Process.runSync('node', ['-e', 'require("playwright")']).exitCode != 0
        ? 'node/playwright fehlt'
        : false,
  );
}
