// Zwei bzw. drei Handys mit echtem Rust-Kern, verbunden ueber ein Bluetooth-Ersatz
// im Speicher (LoopbackAir). Prueft: finden, verbinden, HELLO, Kontakt,
// Nachricht, Quittungen, Sticker, Speichern.
//
// Braucht die Rust-Bibliothek fuer den Rechner:  cd rust && cargo build
import 'dart:convert';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/live_backend.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/src/rust/frb_generated.dart';
import 'package:og_ble/og_ble.dart';

const _lib = 'rust/target/debug/libog_bridge.so';

void main() {
  final have = File(_lib).existsSync();

  setUpAll(() async {
    if (have) await RustLib.init(externalLibrary: ExternalLibrary.open(_lib));
  });

  // gemeinsame, simulierte Uhr
  var now = DateTime(2026, 12, 7, 12);
  DateTime clock() => now;

  Future<LiveBackend> phone(LoopbackAir air, String name, {KeyValueStore? kv, SecretStore? secret}) =>
      LiveBackend.open(ble: air.device(), kv: kv ?? MemStore(), secret: secret ?? MemSecret(), defaultName: name, clock: clock);

  /// Simulation laufen lassen, Ereignisse je Handy sammeln.
  Future<List<List<MeshEv>>> run(LoopbackAir air, List<LiveBackend> ps, int ms) async {
    final ev = [for (final _ in ps) <MeshEv>[]];
    for (var t = 0; t < ms; t += 50) {
      now = now.add(const Duration(milliseconds: 50));
      if (t % 1000 == 0) air.announceAll();
      for (var i = 0; i < ps.length; i++) {
        ev[i].addAll(ps[i].step(50));
      }
      await Future<void>.delayed(Duration.zero);
    }
    return ev;
  }

  test('zwei handys: finden, kontakt, nachricht, zugestellt, gelesen', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final ben = await phone(air, 'ben');
    await run(air, [anna, ben], 1500);

    printOnFailure('anna: ${anna.log.join("\n")}\nben: ${ben.log.join("\n")}');
    // HELLO: beide sehen sich, genau eine Verbindung
    expect(anna.nearby.map((n) => n.name), ['ben']);
    expect(ben.nearby.map((n) => n.name), ['anna']);
    expect(anna.nearby.single.key, ben.contacts.first.key);

    // Kontakt beidseitig
    anna.addContact(anna.nearby.single.key);
    ben.addContact(ben.nearby.single.key);
    expect(anna.contacts.length, 2);
    expect(anna.contacts[1].handle, ben.contacts.first.handle);

    final s = anna.sendText(1, 'hallo ben, hoerst du mich?');
    var ev = await run(air, [anna, ben], 2000);
    final m = ev[1].where((e) => e.kind == EvKind.message).single;
    expect(m.text, 'hallo ben, hoerst du mich?');
    expect(m.peer, 1);
    expect(m.hops, 1);
    expect(ev[0].any((e) => e.kind == EvKind.delivered && e.msgId == s.msgId), isTrue);

    ben.markRead(m.msgId);
    ev = await run(air, [anna, ben], 2000);
    expect(ev[0].any((e) => e.kind == EvKind.read && e.msgId == s.msgId), isTrue);

    // Sticker: 1 Byte Inhalt
    final st = ben.sendSticker(1, 7);
    expect(st.wireBytes, 36); // kopf 10, schloss 8, tag 16, art 1, nummer 1
    ev = await run(air, [anna, ben], 2000);
    expect(ev[0].any((e) => e.kind == EvKind.message && e.text == '[sticker:7]'), isTrue);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('drei handys in reihe: ben leitet weiter, liest aber nicht mit', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final ben = await phone(air, 'ben');
    final cara = await phone(air, 'cara');
    await run(air, [anna, ben, cara], 1500);
    // anna und cara kennen sich (vorher getroffen), dann getrennt
    anna.addContact(anna.nearby.firstWhere((n) => n.name == 'cara').key);
    cara.addContact(cara.nearby.firstWhere((n) => n.name == 'anna').key);
    air.separate(anna, cara);
    await run(air, [anna, ben, cara], 500);
    expect(anna.nearby.map((n) => n.name), ['ben']);

    anna.sendText(1, 'treffpunkt nordtor');
    final ev = await run(air, [anna, ben, cara], 3000);
    final m = ev[2].where((e) => e.kind == EvKind.message).single;
    expect(m.text, 'treffpunkt nordtor');
    expect(m.hops, 2);
    expect(ev[1].where((e) => e.kind == EvKind.message), isEmpty);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('umfrage, stimme, foto, sprache, sos', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final ben = await phone(air, 'ben');
    await run(air, [anna, ben], 1500);
    anna.addContact(anna.nearby.single.key);
    ben.addContact(ben.nearby.single.key);
    final sa = ChatStore(anna, autoTick: false, clock: clock);
    final sb = ChatStore(ben, autoTick: false, clock: clock);
    Future<void> go(int ms) async {
      for (var t = 0; t < ms; t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        if (t % 1000 == 0) air.announceAll();
        sa.tick(50);
        sb.tick(50);
        await Future<void>.delayed(Duration.zero);
      }
    }

    sb.openChat(1);
    final poll = sa.sendAttach(1, Attach.poll(77, 'grillen heute?', ['ja', 'nein', 'spaeter']))!;
    final rgba = Uint8List.fromList([
      for (var i = 0; i < 320 * 240; i++) ...[i % 320, i ~/ 320, 80, 255],
    ]);
    final foto = anna.photo(rgba, 320, 240, cols: 64);
    expect(foto.width, 64);
    sa.sendAttach(1, foto);
    final pcm = Int16List.fromList([for (var i = 0; i < 8000; i++) (9000 * ((i % 57) / 57 - .5)).round()]);
    sa.sendAttach(1, anna.voice(pcm, 8000));
    await go(8000);
    final got = sb.of(1);
    expect(got.map((m) => m.attach?.kind), [AttachKind.poll, AttachKind.image, AttachKind.voice]);
    expect(got[1].attach!.shades, foto.shades);
    expect(got[2].attach!.num, 1000);
    expect(ben.voiceWav(got[2].attach!).length, 44 + 16000);
    expect(poll.receipt, Receipt.read);

    sb.vote(1, got[0], 2);
    await go(3000);
    expect(poll.votes, {1: 2});

    sb.sendSos(50.11, 8.68, 20, 1);
    await go(2000);
    expect(sa.sos.single.peer, 1);
    expect(sa.sos.single.attach.lat, closeTo(50.11, 1e-6));

    // gespeichert und wieder geladen
    final j = got[1].toJson();
    expect(Msg.fromJson(Map<String, dynamic>.from(j)).attach!.shades, foto.shades);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('identitaet und kontakte bleiben nach neustart', () async {
    final air = LoopbackAir();
    final kv = MemStore(), secret = MemSecret();
    final anna = await phone(air, 'anna', kv: kv, secret: secret);
    final ben = await phone(air, 'ben');
    await run(air, [anna, ben], 1500);
    anna.addContact(anna.nearby.single.key);
    anna.setProfile('anna', 6, 0x9b6);
    await anna.dispose();

    final again = await LiveBackend.open(ble: LoopbackAir().device(), kv: kv, secret: secret);
    expect(again.contacts.first.key, anna.contacts.first.key);
    expect(again.contacts.first.logoStyle, 6);
    expect(again.contacts.map((c) => c.name), ['anna', 'ben']);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('verschuettet: kennzeichen in der werbung, retter verbindet, notruf wiederholt', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final ben = await phone(air, 'ben');
    final sa = ChatStore(anna, autoTick: false, clock: clock);
    final sb = ChatStore(ben, autoTick: false, clock: clock);
    Future<void> go(int ms) async {
      for (var t = 0; t < ms; t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        if (t % 1000 == 0) air.announceAll();
        sa.tick(50);
        sb.tick(50);
        await Future<void>.delayed(Duration.zero);
      }
    }

    // anna ist verschuettet, bevor jemand in der naehe ist
    sa.startBuried(lat: 50.11, lon: 8.68, accM: 30, battery: 60);
    expect(anna.advertisedName, anna.advertisedName!.toUpperCase());
    expect(anna.lowPower, isTrue);
    expect(isBuriedAdv(anna.advertisedName!), isTrue);
    await go(3000);
    printOnFailure('anna: ${anna.log.join("\n")}\nben: ${ben.log.join("\n")}');
    // ben (retter) verbindet sich, egal welche node-id kleiner ist
    expect(ben.log.any((l) => l.endsWith(tr.logBuriedSeen(anna.advertisedName!, -60))), isTrue);
    expect(anna.log.any((l) => l.contains(tr.logConnecting(''))), isFalse, reason: 'verschuettete bauen selbst nicht auf');
    expect(ben.nearby.map((n) => n.name), ['anna']);

    // der erste notruf lief, bevor ben da war: der kern reicht ihn nach
    final al = sb.sos.single;
    expect(al.attach.num, sosBuriedCode);
    expect(al.attach.lat, closeTo(50.11, 1e-6));
    expect(sa.buried!.sent, 1);
    // nach 10 und 20 minuten wiederholt
    for (var i = 0; i < 2; i++) {
      now = now.add(const Duration(minutes: 10));
      await go(2000);
    }
    expect(sa.buried!.sent, 3);
    expect(sb.sos.length, 1, reason: 'wiederholungen werden zusammengefasst');
    expect(sb.sos.single.count, 3);
    expect(sa.sos.single.count, 3);

    sa.stopBuried();
    expect(anna.advertisedName, anna.advertisedName!.toLowerCase());
    expect(anna.lowPower, isFalse);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('suchmodus: signal wird waermer, gefunden erreicht alle; lagekarte; unsichtbar', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna'); // dev0, verschuettet
    final ben = await phone(air, 'ben'); // dev1, retter
    final carla = await phone(air, 'carla'); // dev2
    final st = [
      for (final p in [anna, ben, carla]) ChatStore(p, autoTick: false, clock: clock),
    ];
    final sa = st[0], sb = st[1], sc = st[2];
    var dbm = -90;
    air.rssiOf = (from, to) => from == 'dev1' && to == 'dev0' ? dbm : -60;
    Future<void> go(int ms) async {
      for (var t = 0; t < ms; t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        if (t % 500 == 0) air.announceAll();
        for (final x in st) {
          x.tick(50);
        }
        await Future<void>.delayed(Duration.zero);
      }
    }

    // carla ist unsichtbar: wirbt nicht, verbindet sich aber selbst
    sc.setProtect(Protect.hidden);
    expect((carla.ble as dynamic).hidden, isTrue);
    sa.startBuried(lat: 50.11, lon: 8.68, accM: 30, battery: 60);
    sb.setSearching(true);
    expect((ben.ble as dynamic).fast, isTrue, reason: 'schnelle suche, solange die seite offen ist');
    await go(2000);
    printOnFailure('anna: ${anna.log.join("\n")}\nben: ${ben.log.join("\n")}\ncarla: ${carla.log.join("\n")}');
    final sig = ben.buriedNearby.single;
    expect(sig.adv, anna.advertisedName);
    expect(sig.key, anna.contacts.first.key, reason: 'nach HELLO kennt der retter den schluessel');
    expect(sig.name, startsWith('anna'));
    // naeher kommen: waermer
    for (dbm = -85; dbm <= -55; dbm += 5) {
      await go(600);
    }
    expect(sig.trend, 1);
    expect(sig.rssi!, greaterThan(-65));
    expect(ben.nearby.map((n) => n.name), isNot(contains('carla')), reason: 'carla wirbt nicht');
    expect(carla.nearby, isNotEmpty, reason: 'carla verbindet sich selbst');

    // gefunden: carla (und anna) erfahren es
    sb.markFound(sb.keyOf(sig)!);
    await go(2000);
    expect(sc.foundOf(anna.contacts.first.key)?.finder, ben.contacts.first.key);
    expect(sa.foundOf(anna.contacts.first.key), isNotNull);
    sb.setSearching(false);
    expect((ben.ble as dynamic).fast, isFalse);

    // lagekarte: ben setzt wasser, anna bestaetigt, carla sieht beides
    expect(sb.addPoint(MarkKinds.water, 50.12, 8.69), isNull);
    await go(2000);
    final pa = sa.points.single;
    expect(pa.kind, MarkKinds.water);
    expect(pa.lat, closeTo(50.12, 1e-4));
    sa.votePoint(pa, true);
    await go(2000);
    expect(sc.points.single.yes, 2);
    expect(sb.points.single.mine, 1);
    // carla stimmt "stimmt nicht mehr" ab: sie leitet nichts weiter, sendet aber eigenes
    sc.votePoint(sc.points.single, false);
    await go(2000);
    expect(sb.points.single.no, 1);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('neuer werbe-name jede stunde: verbindung bleibt, keine doppelten, chat laeuft weiter', () async {
    final air = LoopbackAir();
    final ps = [for (final n in ['anna', 'ben', 'cara']) await phone(air, n)];
    await run(air, ps, 2000);
    final [anna, ben, _] = ps;
    anna.addContact(anna.nearby.firstWhere((n) => n.name == 'ben').key);
    ben.addContact(ben.nearby.firstWhere((n) => n.name == 'anna').key);
    final names = {anna.advertisedName};
    for (var h = 0; h < 6; h++) {
      now = now.add(const Duration(minutes: 59));
      // die Uhr springt: auch getrennte und neu verbundene Handys sind danach einmal verbunden
      if (h == 3) air.separate(anna, ben);
      await run(air, ps, 1000);
      now = now.add(const Duration(minutes: 1));
      await run(air, ps, 3000);
      names.add(anna.advertisedName);
      printOnFailure('anna: ${anna.log.join("\n")}\nben: ${ben.log.join("\n")}');
      expect(anna.nearby.map((n) => n.name).toSet(), h < 3 ? {'ben', 'cara'} : {'cara'});
      expect(anna.nearby.length, h < 3 ? 2 : 1, reason: 'stunde $h: keine zweite verbindung');
    }
    expect(names.length, 7, reason: 'jede stunde ein anderer name: $names');
    // verschuettet: fest und gross geschrieben, danach wieder wechselnd
    anna.setBuried(true);
    final fixed = anna.advertisedName;
    expect(fixed, anna.buriedAdvName(anna.contacts.first.key));
    now = now.add(const Duration(hours: 1));
    await run(air, ps, 1000);
    expect(anna.advertisedName, fixed);
    anna.setBuried(false);
    expect(names.contains(anna.advertisedName), isFalse);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('aeltere version daneben: gekennzeichnet, aendert keinen kontakt, nachricht wartet', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final benKv = MemStore(), benSecret = MemSecret();
    final ben = await phone(air, 'ben', kv: benKv, secret: benSecret);
    await run(air, [anna, ben], 1500);
    anna.addContact(anna.nearby.single.key);
    air.separate(anna, ben);
    await run(air, [anna], 200);
    expect(anna.nearby, isEmpty);
    // bens Schluessel mit altem HELLO (ohne Funkformat und Nachweis) und anderem Namen
    final key = [for (var i = 0; i < 64; i += 2) int.parse(ben.contacts.first.key.substring(i, i + 2), radix: 16)];
    final old = air.device();
    final up = old.events.firstWhere((e) => e is BleLinkUp);
    await old.start('og000001');
    await old.connect('dev0');
    final link = (await up as BleLinkUp).link;
    await old.send(link, Uint8List.fromList([0x80, 1, 1, ...key, 0x10, 0, 1, 5, ...'boese'.codeUnits]));
    final s = anna.sendText(1, 'hallo');
    final ev = await run(air, [anna], 3000);
    expect(anna.nearby.single.outdated, isTrue);
    expect(anna.contacts[1].name, 'ben', reason: 'ohne nachweis kein neuer name');
    expect(ev[0].any((e) => e.kind == EvKind.handed && e.msgId == s.msgId), isFalse, reason: 'nicht unterwegs');
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('leise: zwei finden sich nur mit "kurz sichtbar", unter zufaelligem namen', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final ben = await phone(air, 'ben');
    anna.setProtect(Protect.quiet);
    ben.setProtect(Protect.quiet);
    await run(air, [anna, ben], 70000);
    expect(anna.nearby, isEmpty, reason: 'zwei leise sehen sich nicht');
    expect(ben.nearby, isEmpty);

    anna.setQuietBlink(true);
    expect(anna.quietBlink, isTrue);
    final names = <String?>{};
    for (var i = 0; i < 140; i++) {
      await run(air, [anna, ben], 500);
      final l = anna.ble as dynamic;
      if (l.hidden == false) names.add(l.name as String?);
    }
    // ein gerade offenes Fenster (alle 50-70 s, 3 s lang) erst zugehen lassen
    for (var i = 0; i < 10 && (anna.ble as dynamic).hidden == false; i++) {
      await run(air, [anna, ben], 500);
    }
    printOnFailure('anna: ${anna.log.join("\n")}\nben: ${ben.log.join("\n")}');
    expect(ben.nearby.map((n) => n.name), ['anna'], reason: 'ben hat anna im fenster gesehen und verbunden');
    expect(names, isNotEmpty);
    expect(names.contains(anna.radio.advName(nowMs: BigInt.from(now.millisecondsSinceEpoch))), isFalse, reason: 'nie unter dem echten namen');
    expect(names.every((n) => n != null && RegExp(r'^og[0-9a-f]{6}$').hasMatch(n)), isTrue);
    expect((anna.ble as dynamic).hidden, isTrue, reason: 'nach dem fenster wieder unsichtbar');
    // ausschalten
    anna.setQuietBlink(false);
    expect(anna.quietBlink, isFalse);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');
  test('neustart: getragene nachricht kommt trotzdem an', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final benKv = MemStore(), benSecret = MemSecret();
    final ben = await phone(air, 'ben', kv: benKv, secret: benSecret);
    final cara = await phone(air, 'cara');
    await run(air, [anna, ben, cara], 1500);
    anna.addContact(anna.nearby.firstWhere((n) => n.name == 'cara').key);
    cara.addContact(cara.nearby.firstWhere((n) => n.name == 'anna').key);
    air.separate(anna, cara);
    air.separate(ben, cara);
    await run(air, [anna, ben, cara], 500);

    // ben traegt die nachricht, dann wird seine app beendet
    anna.sendText(1, 'wasser am rathaus');
    await run(air, [anna, ben, cara], 2000);
    expect(ben.stats.stored, 1);
    await ben.persist();
    air.separate(anna, ben);
    await ben.dispose();

    // neu gestartet trifft ben auf cara
    final ben2 = await LiveBackend.open(ble: air.device(), kv: benKv, secret: benSecret, clock: clock);
    expect(ben2.stats.stored, 1);
    air.separate(anna, ben2);
    final ev = await run(air, [anna, ben2, cara], 3000);
    printOnFailure('ben2: ${ben2.log.join("\n")}');
    expect(ev[2].where((e) => e.kind == EvKind.message).single.text, 'wasser am rathaus');
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('neustart: eigene warteschlange und notruf gehen nicht verloren', () async {
    final air = LoopbackAir();
    final kv = MemStore(), secret = MemSecret();
    final anna = await phone(air, 'anna', kv: kv, secret: secret);
    final ben = await phone(air, 'ben');
    await run(air, [anna, ben], 1500);
    anna.addContact(anna.nearby.single.key);
    ben.addContact(ben.nearby.single.key);
    air.separate(anna, ben);
    await run(air, [anna, ben], 500);

    // allein: nachricht und notruf warten; der notruf sichert sofort
    final s = anna.sendText(1, 'bin im keller');
    anna.sendSos(50.11, 8.68, 20, 1);
    await anna.dispose();

    final again = await LiveBackend.open(ble: air.device(), kv: kv, secret: secret, clock: clock);
    final ev = await run(air, [again, ben], 3000);
    expect(ev[1].where((e) => e.kind == EvKind.message).single.text, 'bin im keller');
    expect(ev[1].any((e) => e.kind == EvKind.sos), isTrue);
    expect(ev[0].any((e) => e.kind == EvKind.delivered && e.msgId == s.msgId), isTrue);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('zustand wird nach aenderungen von selbst gesichert; kaputter zustand = sauberer start', () async {
    final air = LoopbackAir();
    final kv = MemStore(), secret = MemSecret();
    final anna = await phone(air, 'anna', kv: kv, secret: secret);
    final ben = await phone(air, 'ben');
    await run(air, [anna, ben], 1500 + LiveBackend.saveEvery.inMilliseconds);
    final before = kv.data['state'];
    anna.sendMark(MarkKinds.water, 50.1, 8.6);
    await run(air, [anna, ben], LiveBackend.saveEvery.inMilliseconds + 200);
    final saved = kv.data['state']!;
    expect(saved, isNot(before));
    // ohne neue aenderung wird nicht erneut geschrieben
    await run(air, [anna, ben], 2 * LiveBackend.saveEvery.inMilliseconds);
    expect(kv.data['state'], saved);
    await anna.dispose();

    kv.data['state'] = 'kaputt';
    final a2 = await LiveBackend.open(ble: LoopbackAir().device(), kv: kv, secret: secret, clock: clock);
    expect(a2.stats.stored, 0);
    kv.data['state'] = base64Encode(List.filled(80, 7));
    final a3 = await LiveBackend.open(ble: LoopbackAir().device(), kv: kv, secret: secret, clock: clock);
    expect(a3.contacts.first.key, anna.contacts.first.key);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('loeschen und blockieren: privates kommt nicht an, der andere merkt nichts, notrufe schon', () async {
    final air = LoopbackAir();
    final kv = MemStore(), secret = MemSecret();
    var anna = await phone(air, 'anna', kv: kv, secret: secret);
    final ben = await phone(air, 'ben');
    final sa = ChatStore(anna, store: anna.kv, autoTick: false, clock: clock);
    final sb = ChatStore(ben, autoTick: false, clock: clock);
    Future<void> go(int ms) async {
      for (var t = 0; t < ms; t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        if (t % 1000 == 0) air.announceAll();
        sa.tick(50);
        sb.tick(50);
        await Future<void>.delayed(Duration.zero);
      }
    }

    await go(1500);
    sa.addContact(anna.nearby.single.key);
    sb.addContact(ben.nearby.single.key);
    final g = sb.createGroup('wandern', [1])!;
    await go(3000);
    final ga = sa.joinGroup(sa.of(1).single.attach!)!;
    await go(3000);
    sb.send(1, 'eins');
    await go(2000);
    expect(sa.of(1).last.text, 'eins');
    expect(sb.of(1).last.receipt, Receipt.delivered);

    // blockiert
    sa.setBlocked(1, true);
    sa.openChat(1);
    sb.send(1, 'zwei');
    sb.send(g, 'an alle');
    await go(60000);
    expect(sa.of(1).last.text, 'eins');
    expect(sb.of(1).last.receipt, Receipt.inMesh, reason: 'fuer ben sieht es aus wie unterwegs');
    expect(sb.of(1)[1].receipt, Receipt.delivered, reason: 'nicht verraten, dass ich den alten chat oeffne');
    expect(sa.of(ga).single.text, 'an alle');
    expect(sa.shown(ga), isEmpty);
    expect(sa.unread(ga), 0);
    sb.sendSos(50.11, 8.68, 20, 1);
    await go(2000);
    expect(sa.sos.single.peer, 1, reason: 'der notruf kommt durch');

    // bleibt nach einem neustart, und laesst sich aufheben
    await sa.flush();
    await anna.persist();
    air.separate(anna, ben);
    await anna.dispose();
    anna = await LiveBackend.open(ble: air.device(), kv: kv, secret: secret, clock: clock);
    expect(anna.contacts[1].blocked, isTrue);
    final s2 = ChatStore(anna, store: anna.kv, autoTick: false, clock: clock);
    await s2.load();
    Future<void> go2(int ms) async {
      for (var t = 0; t < ms; t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        if (t % 1000 == 0) air.announceAll();
        s2.tick(50);
        sb.tick(50);
        await Future<void>.delayed(Duration.zero);
      }
    }

    await go2(1500);
    sb.send(1, 'drei');
    await go2(2000);
    expect(s2.of(1).last.text, 'eins');
    s2.setBlocked(1, false);
    expect(s2.shown(s2.groupChats.single).single.text, 'an alle');
    sb.send(1, 'vier');
    await go2(2000);
    expect(s2.of(1).last.text, 'vier');
    expect(sb.of(1).last.receipt, Receipt.delivered);

    // geloescht: weg, und neu hinzugefuegt beginnt er von vorn
    s2.removeContact(1);
    expect(anna.contacts, hasLength(1));
    sb.send(1, 'fuenf');
    await go2(3000);
    expect(anna.contacts, hasLength(1));
    expect(sb.of(1).last.receipt, Receipt.inMesh);
    sb.send(g, 'noch da');
    await go2(2000);
    expect(s2.shown(s2.groupChats.single).last.text, 'noch da', reason: 'in gruppen weiter zu sehen');
    s2.addContact(anna.nearby.firstWhere((n) => n.name == 'ben').key);
    expect(s2.of(1), isEmpty);
    sb.send(1, 'sechs');
    await go2(2000);
    expect(s2.of(1).single.text, 'sechs');
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('notruf mit rueckkanal: gehoert, ich komme, antworten ohne kontakt, entwarnung', () async {
    final air = LoopbackAir();
    final kvA = MemStore(), secA = MemSecret();
    final anna = await phone(air, 'anna', kv: kvA, secret: secA);
    final ben = await phone(air, 'ben');
    final sa = ChatStore(anna, autoTick: false, clock: clock);
    final sb = ChatStore(ben, autoTick: false, clock: clock);
    Future<void> go(int ms) async {
      for (var t = 0; t < ms; t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        if (t % 1000 == 0) air.announceAll();
        sa.tick(50);
        sb.tick(50);
        await Future<void>.delayed(Duration.zero);
      }
    }

    await go(1500);
    // keine Kontakte: anna ruft um Hilfe
    sa.sendSos(50.11, 8.68, 20, 1, battery: 64);
    await go(2000);
    final al = sb.sos.single;
    expect(al.peer, 0);
    expect(al.attach.battery, 64);
    expect(sa.mySos!.heard, 1, reason: 'ben hat ihn angezeigt');

    // ben kommt (15 min) und schreibt, ohne Kontakt zu sein
    sb.comeTo(al, 15);
    final i = sb.replyTo(al);
    expect(i, greaterThan(0));
    expect(ben.contacts[i].fromSos, isTrue);
    sb.send(i, 'bin unterwegs, bleib wo du bist');
    await go(3000);
    expect(sa.mySos!.coming.single.etaMin, 15);
    expect(sa.mySos!.coming.single.name, 'ben');
    final helper = anna.contacts.indexWhere((c) => c.key == ben.contacts.first.key);
    expect(helper, greaterThan(0));
    expect(anna.contacts[helper].fromSos, isTrue);
    expect(sa.of(helper).single.text, 'bin unterwegs, bleib wo du bist');

    // anna antwortet ganz normal
    sa.send(helper, 'keller, hinterhof');
    await go(3000);
    expect(sb.of(i).where((m) => !m.out).single.text, 'keller, hinterhof');

    // neustart: der vorlaeufige Kontakt bleibt, solange der Notruf laeuft
    await anna.persist();
    await anna.dispose();
    final a2 = await LiveBackend.open(ble: LoopbackAir().device(), kv: kvA, secret: secA, clock: clock);
    expect(a2.contacts.any((c) => c.key == ben.contacts.first.key && c.fromSos), isTrue);
    final sa2 = ChatStore(a2, autoTick: false, clock: clock);
    await sa2.load();
    expect(sa2.mySos!.coming.single.etaMin, 15);
    expect(sa2.sosActive, isTrue);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('notruf wiederholt sich alle 5 min und endet mit der entwarnung', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final ben = await phone(air, 'ben');
    final sa = ChatStore(anna, autoTick: false, clock: clock)
      ..locate = (() async => (lat: 50.2, lon: 8.7, acc: 15.0))
      ..battery = (() async => 58);
    final sb = ChatStore(ben, autoTick: false, clock: clock);
    Future<void> go(int ms, {int step = 50}) async {
      for (var t = 0; t < ms; t += step) {
        now = now.add(Duration(milliseconds: step));
        if (t % 1000 < step) air.announceAll();
        sa.tick(step);
        sb.tick(step);
        await Future<void>.delayed(Duration.zero);
      }
    }

    await go(1500);
    sa.sendSos(50.11, 8.68, 20, 1, battery: 60);
    await go(2000);
    expect(sb.sos.single.count, 1);
    // 5 min spaeter: neue Fassung mit frischer Position und Akku
    await go(ChatStore.sosRepeat.inMilliseconds + 2000, step: 500);
    final al = sb.sos.single;
    expect(al.count, 2);
    expect(al.attach.battery, 58);
    expect(al.attach.lat, closeTo(50.2, 1e-4));

    // Entwarnung: bei beiden erledigt, keine Wiederholung mehr
    now = now.add(const Duration(seconds: 2));
    sa.endSos();
    await go(3000);
    expect(sa.sosActive, isFalse);
    expect(sb.sos.single.ended, isTrue);
    await go(ChatStore.sosRepeat.inMilliseconds + 2000, step: 500);
    expect(sb.sos.single.count, 2);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');

  test('gruppe: einladen, beitreten, ben traegt mit ohne mitzulesen, x von n, entfernen', () async {
    final air = LoopbackAir();
    final anna = await phone(air, 'anna');
    final ben = await phone(air, 'ben');
    final cara = await phone(air, 'cara');
    await run(air, [anna, ben, cara], 1500);
    // anna und cara kennen sich (Code verglichen), dann nur noch ueber ben
    anna.addContact(anna.nearby.firstWhere((n) => n.name == 'cara').key);
    cara.addContact(cara.nearby.firstWhere((n) => n.name == 'anna').key);
    air.separate(anna, cara);
    await run(air, [anna, ben, cara], 500);

    final g = anna.groupCreate('festival');
    expect(anna.groups.single.admin, isTrue);
    anna.groupInvite(g, 1);
    var ev = await run(air, [anna, ben, cara], 3000);
    final inv = ev[2].where((e) => e.kind == EvKind.message && e.attach?.kind == AttachKind.invite).single;
    expect(inv.attach!.text, 'festival');
    expect(inv.attach!.key, g);
    expect(cara.groupJoin(inv.attach!), g);
    ev = await run(air, [anna, ben, cara], 6000);
    expect(anna.groups.single.members.length, 2, reason: 'caras beitritt kommt bei anna an');

    final s = anna.groupSendText(g, 'wer bringt das zelt mit?');
    expect(s.msgId, 1);
    ev = await run(air, [anna, ben, cara], 6000);
    final m = ev[2].where((e) => e.kind == EvKind.message && e.group == g).single;
    expect(m.text, 'wer bringt das zelt mit?');
    expect(m.from, anna.contacts.first.key);
    expect(m.hops, 2);
    expect(ev[1].where((e) => e.kind == EvKind.message), isEmpty, reason: 'ben ist nicht in der gruppe');
    expect(anna.groupReceipts(g, 1).single.delivered, isTrue);
    cara.groupMarkRead(g, m.from, m.msgId);
    await run(air, [anna, ben, cara], 12000);
    expect(anna.groupReceipts(g, 1).single.read, isTrue);

    // anna entfernt cara: cara bekommt nichts mehr
    anna.groupRemove(g, cara.contacts.first.key);
    ev = await run(air, [anna, ben, cara], 6000);
    expect(ev[2].any((e) => e.kind == EvKind.groupRemoved && e.group == g), isTrue);
    expect(cara.groups, isEmpty);
    anna.groupSendText(g, 'ohne cara');
    ev = await run(air, [anna, ben, cara], 4000);
    expect(ev[2].where((e) => e.kind == EvKind.message && e.group == g), isEmpty);
  }, skip: have ? false : 'rust-bibliothek fehlt ($_lib)');
}
