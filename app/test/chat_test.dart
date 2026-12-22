// Antworten, loeschen, suchen, stumm, selbst loeschen: im ChatStore und in der
// Oberflaeche.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/device.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';

import 'app_test.dart' show done, frames, loadFonts, phone, tapSeen;
import 'fake_backend.dart';
import 'finders.dart';

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    await loadFonts();
  });

  var now = DateTime(2026, 12, 7, 12, 40);
  DateTime clock() => now;
  setUp(() => now = DateTime(2026, 12, 7, 12, 40));
  ChatStore store(FakeBackend b, {KeyValueStore? kv}) => ChatStore(b, autoTick: false, clock: clock, store: kv);

  /// Kontakte mit Schluessel, sonst werden ihre Chats nicht gesichert.
  FakeBackend keyed() {
    final b = FakeBackend();
    for (final (i, c) in List.of(b.contacts).indexed) {
      b.contacts[i] = Contact(
        index: i,
        key: 'k$i',
        name: c.name,
        handle: c.handle,
        fingerprint: c.fingerprint,
        logoStyle: c.logoStyle,
        logoVariant: c.logoVariant,
        hops: c.hops,
      );
    }
    return b;
  }

  MeshEv msg(int peer, int id, String t, {Extra wrap = const Extra(), int? timer}) =>
      MeshEv(EvKind.message, peer: peer, msgId: id, text: t, hops: 1, wrap: wrap, timer: timer);

  test('antworten: nur die nummer geht raus, der text kommt aus dem eigenen verlauf', () {
    final b = FakeBackend()..deliver = false, s = store(b);
    b.inject(msg(1, 7, 'kommst du?'));
    s.tick(10);
    s.send(1, 'ja', reply: s.of(1).single);
    expect((b.wraps.last.reply, b.wraps.last.replyKey, b.wraps.last.ttl), (7, '', null));
    expect(s.quoted(1, s.of(1).last)!.text, 'kommst du?');
    // er antwortet auf meine; eine unbekannte nummer bleibt leer
    b.inject(msg(1, 8, 'gut', wrap: Extra(reply: s.of(1).last.msgId)));
    b.inject(msg(1, 9, 'hm', wrap: const Extra(reply: 999)));
    s.tick(10);
    expect(s.quoted(1, s.of(1)[2])!.text, 'ja');
    expect(s.quoted(1, s.of(1)[3]), isNull);
    // geloescht: auch das zitat zeigt nichts mehr
    s.deleteMsg(1, s.of(1).first);
    expect(s.quoted(1, s.of(1).first), isNull);
  });

  test('antworten in der gruppe: gleiche nummer von zweien, der absender entscheidet', () {
    final b = FakeBackend(), id = b.addGroup('zelt', [1, 0, 3]), s = store(b);
    final p = s.groupPeer(id), t = now.millisecondsSinceEpoch ~/ 1000;
    for (final (k, x) in [('k1', 'von ben'), ('k3', 'von cara')]) {
      b.inject(MeshEv(EvKind.message, group: id, from: k, msgId: 1, text: x, timeS: t));
    }
    s.tick(10);
    s.send(p, 'antwort', reply: s.of(p).firstWhere((m) => m.from == 'k3'));
    expect(b.wraps.last.replyKey, 'k3');
    expect(s.quoted(p, s.of(p).last)!.text, 'von cara');
    // nach einem umzug bekommt meine nachricht eine neue nummer
    final mine = s.of(p).last;
    b.inject(MeshEv(EvKind.renumbered, group: id, msgId: mine.msgId, hops: 40));
    s.tick(10);
    expect(mine.msgId, 40);
  });

  test('loeschen: bleibt weg, auch wenn sie noch einmal ankommt; wartendes wird nicht gesendet', () async {
    final kv = MemStore();
    var b = keyed()..deliver = false, s = store(b, kv: kv);
    await s.load();
    b.inject(msg(1, 7, 'peinlich'));
    b.inject(msg(1, 8, 'bleibt'));
    s.tick(10);
    s.deleteMsg(1, s.of(1).first);
    b.inject(msg(1, 7, 'peinlich'));
    s.tick(10);
    expect(s.of(1).map((m) => m.text), ['bleibt']);
    s.send(1, 'doch nicht');
    final id = s.of(1).last.msgId;
    s.deleteMsg(1, s.of(1).last);
    expect(b.cancelled, [id]);
    await s.flush();
    expect(kv.data.values.any((v) => v.contains('peinlich') || v.contains('doch nicht')), isFalse);
    // nach neustart
    b = keyed();
    s = store(b, kv: kv);
    await s.load();
    b.inject(msg(1, 7, 'peinlich'));
    s.tick(10);
    expect(s.of(1).map((m) => m.text), ['bleibt']);
  });

  test('selbst loeschen: beide seiten, ab senden bzw. ab lesen, auch nach neustart', () async {
    final kv = MemStore();
    var b = keyed(), s = store(b, kv: kv);
    await s.load();
    expect(s.setTtl(1, 60), isTrue);
    expect((s.of(1).single.timer, s.ttlOf(1), s.ttlOf(2)), (60, 60, 0));
    s.send(1, 'geheim');
    expect(b.wraps.last.ttl, 60);
    s.tick(500);
    // angekommen, aber ungelesen: laeuft bei mir noch nicht
    b.inject(msg(1, 50, 'auch geheim', wrap: const Extra(ttl: 60)));
    s.tick(10);
    now = now.add(const Duration(minutes: 61));
    s.tick(10);
    expect(s.of(1).where((m) => m.timer == null).map((m) => m.text), ['auch geheim']);
    s.openChat(1);
    s.openChat(null);
    expect(s.nextWake().isAfter(now.add(const Duration(minutes: 60))), isFalse);
    await s.flush();
    // die app war zu, waehrend die zeit ablief
    now = now.add(const Duration(minutes: 61));
    b = keyed();
    s = store(b, kv: kv);
    await s.load();
    await s.flush();
    expect(s.of(1).where((m) => m.timer == null), isEmpty);
    expect(kv.data.values.any((v) => v.contains('geheim')), isFalse);
    b.inject(msg(1, 50, 'auch geheim', wrap: const Extra(ttl: 60)));
    s.tick(10);
    expect(s.of(1).where((m) => m.timer == null), isEmpty, reason: 'kommt nicht wieder');
  });

  test('selbst loeschen: der andere stellt um; in der gruppe lernt man es von der ersten nachricht', () {
    final b = FakeBackend(), id = b.addGroup('zelt', [1, 0, 3]), s = store(b);
    b.inject(msg(1, 7, '', timer: 1440));
    s.tick(10);
    expect(s.ttlOf(1), 1440);
    expect(s.last(1)!.summary, tr.timerSet(1440));
    b.inject(msg(1, 8, '', timer: 0));
    b.inject(msg(1, 9, 'spaet', wrap: const Extra(ttl: 1440)));
    s.tick(10);
    expect(s.ttlOf(1), 0, reason: 'eine verspaetete nachricht schaltet es nicht wieder ein');
    final p = s.groupPeer(id);
    b.inject(MeshEv(EvKind.message, group: id, from: 'k1', msgId: 1, text: 'x', timeS: 1, wrap: const Extra(ttl: 60)));
    s.tick(10);
    expect(s.ttlOf(p), 60);
  });

  test('selbst loeschen: eigene, die noch unterwegs ist, bleibt bis klar ist, ob sie ankam', () {
    final b = FakeBackend()..deliver = false, s = store(b);
    s.setTtl(1, 60);
    s.send(1, 'geheim');
    s.tick(200);
    now = now.add(const Duration(hours: 2));
    s.tick(10);
    expect(s.of(1).last.text, 'geheim');
    now = now.add(const Duration(hours: 23));
    s.tick(10);
    expect(s.of(1).where((m) => m.text == 'geheim'), isEmpty);
  });

  test('suche: alle woerter, akzente und gross/klein egal, keine von blockierten', () {
    final b = FakeBackend(), id = b.addGroup('Müllers Zelt', [1, 0, 3]), s = store(b);
    b.inject(msg(1, 1, 'Treffpunkt ist die Straße am Café'));
    b.inject(msg(2, 2, 'am bahnhof'));
    b.inject(MeshEv(EvKind.message, group: id, from: 'k3', msgId: 1, text: 'cafe hat zu', timeS: 1));
    s.tick(10);
    expect(s.search('  ').msgs, isEmpty);
    expect(s.search('CAFE').msgs.map((x) => x.$1), [1, s.groupPeer(id)]);
    expect(s.search('strasse cafe').msgs.map((x) => x.$1), [1]);
    expect(s.search('cafe bahnhof').msgs, isEmpty);
    expect(s.search('muller').chats, [s.groupPeer(id)]);
    expect(s.search('ann').chats, [2]);
  });

  test('stumm: keine mitteilung, notruf trotzdem; bleibt nach neustart; weg mit dem kontakt', () async {
    final kv = MemStore();
    final b = keyed()..calm = true;
    var s = store(b, kv: kv);
    await s.load();
    final notes = <String>[];
    s
      ..onNotify = ((_, t, _) async => notes.add(t))
      ..foreground = false
      ..setMuted(1, true);
    b.inject(msg(1, 1, 'hallo'));
    b.inject(
      const MeshEv(EvKind.sos, peer: 1, msgId: 9, hops: 1, attach: Attach(AttachKind.sos, lat: 50.1, lon: 8.6, accM: 10, key: 'c4a1')),
    );
    s.tick(10);
    expect(notes, ['S O S']);
    s = store(keyed(), kv: kv);
    await s.load();
    expect(s.muted(1), isTrue);
    s.removeContact(1);
    expect(jsonDecode(kv.data['chatset']!), isEmpty);
  });

  test('sicherung: chats ohne nachrichten, die sich selbst loeschen', () {
    final b = keyed(), s = store(b, kv: MemStore());
    s.send(1, 'bleibt');
    s.setTtl(1, 60);
    s.send(1, 'geheim');
    final id = b.addGroup('zelt', [1, 0]);
    s.send(s.groupPeer(id), 'offen');
    s.setTtl(s.groupPeer(id), 60);
    s.send(s.groupPeer(id), 'geheim');
    final f = s.backupFiles();
    expect(f.values.join(), allOf(contains('offen'), contains('bleibt')));
    expect(f.values.join(), isNot(contains('geheim')));
  });

  // ------------------------------------------------------------- oberflaeche

  Future<(FakeBackend, ChatStore)> app(WidgetTester t) async {
    await phone(t);
    final b = FakeBackend(), s = store(b);
    await t.pumpWidget(
      OffGridApp(
        session: Session.fixed(s, device: FakeDevice()),
        stage: Stage.app,
      ),
    );
    await t.pump();
    return (b, s);
  }

  testWidgets('chat: zitat, selbst loeschen, menue, antworten, kopieren, loeschen', (t) async {
    final copied = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') copied.add((c.arguments as Map)['text'] as String);
      return null;
    });
    final (b, s) = await app(t);
    b.deliver = false;
    b.inject(msg(2, 7, 'wer bringt wasser mit?'));
    s.tick(10);
    s.setTtl(2, 1440);
    s.send(2, 'ich, zwei kanister', reply: s.of(2).first);
    b.inject(msg(2, 8, 'super', wrap: Extra(reply: s.of(2).last.msgId, ttl: 1440)));
    s.tick(10);
    s.openChat(2);
    await frames(t, 14);
    expect(findTextContaining('löscht nach 1 tag'), findsOneWidget);
    // antworten: das zitat steht ueber der eingabe
    await t.longPress(findText('super'));
    await frames(t, 4);
    await t.tap(findText(tr.reply));
    await frames(t, 14);
    expect(findText(tr.replyTo('anna#9b6e')), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chat_reply.png'));
    await t.enterText(find.byType(TextField), 'bis gleich');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await frames(t, 4);
    expect(b.wraps.last.reply, 8);
    expect(findText(tr.replyTo('anna#9b6e')), findsNothing);

    // eigene antippen: verlauf und aktionen
    await t.tap(findText('bis gleich'));
    await frames(t, 4);
    await t.tap(findText(tr.copyText));
    await frames(t, 4);
    expect(copied, ['bis gleich']);
    await t.tap(findText('super').first);
    await frames(t, 4);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chat_menu.png'));
    await t.tap(findText(tr.delete));
    await frames(t, 2);
    expect(findText(tr.deleteInfo), findsOneWidget);
    await t.tap(findTextContaining(ogUpperText(tr.delete)).last);
    await frames(t, 4);
    expect(s.of(2).map((m) => m.text), isNot(contains('super')));
    expect(findText(tr.replyGone), findsOneWidget);
    done();
  });

  testWidgets('suche: treffer oeffnet den chat an der stelle', (t) async {
    final (b, s) = await app(t);
    for (var i = 0; i < 40; i++) {
      b.inject(msg(1, 100 + i, i == 3 ? 'der schluessel liegt unter dem stein' : 'nachricht $i'));
    }
    s.tick(10);
    await frames(t, 2);
    await t.tap(find.bySemanticsLabel(RegExp(tr.searchChats)));
    await frames(t, 14);
    await t.enterText(find.byType(TextField), 'schluessel');
    await frames(t, 2);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/find.png'));
    await t.tap(findTextContaining('unter dem stein'));
    await frames(t, 4);
    expect(s.open, 1);
    final at = t.getCenter(findTextContaining('unter dem stein'));
    expect(at.dy, inInclusiveRange(120, 600), reason: 'zu sehen');
    expect(findText('nachricht 39').hitTestable(), findsNothing);
    // schreiben fuehrt wieder ans ende
    await t.enterText(find.byType(TextField), 'danke');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await frames(t, 4);
    expect(findText('danke').hitTestable(), findsOneWidget);
    done();
  });

  testWidgets('stumm und selbst loeschen auf der kontaktseite; zeichen in der liste', (t) async {
    final (_, s) = await app(t);
    await t.tap(findText('anna#9b6e'));
    await frames(t, 4);
    await t.tap(find.bySemanticsLabel(RegExp(tr.pageContact)).first);
    await frames(t, 4);
    await tapSeen(t, findTextContaining(tr.muteToggle));
    await tapSeen(t, findTextContaining(tr.ttlAfter(tr.ttlSpan(10080))));
    await frames(t, 4);
    expect((s.muted(2), s.ttlOf(2)), (true, 10080));
    await tapSeen(t, findText(tr.backBtn));
    await frames(t, 2);
    s.openChat(null);
    await frames(t, 4);
    expect(findTextContaining(' · ${tr.muted}'), findsOneWidget);
    done();
  });
}

String ogUpperText(String t) => t.toUpperCase();
