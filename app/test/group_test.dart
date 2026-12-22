// Gruppen (Punkt 10): gruenden, einladen, beitreten, Gruppen-Chat mit Namen
// ueber den Blasen, "angekommen bei x von n", wer hat es, Admins, austreten.
import 'package:flutter_test/flutter_test.dart';

import 'finders.dart';

import 'package:material_ui/material_ui.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';

import 'app_test.dart' show done, frames, loadFonts, phone;
import 'fake_backend.dart';

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    await loadFonts();
  });

  final now = DateTime(2026, 12, 7, 12, 40);

  test('gruenden, einladen, senden, zustellstand x von n', () {
    final b = FakeBackend()..calm = true;
    final s = ChatStore(b, autoTick: false, clock: () => now);
    final g = s.createGroup('festival', [1, 2])!;
    expect(ChatStore.isGroup(g), isTrue);
    expect(s.groupName(g), 'festival');
    // Einladungen stehen in den 1:1-Chats
    expect(s.of(1).single.attach?.kind, AttachKind.invite);
    expect(s.of(2).single.attach?.text, 'festival');
    s.tick(2000);
    expect(s.groupOf(g)!.members.length, 3, reason: 'ben und anna sind beigetreten');
    expect(s.groupChats, [g]);

    s.send(g, 'treffen am nordtor');
    final m = s.of(g).single;
    expect(m.msgId, 1, reason: 'laufende nummer je absender');
    expect(m.receipt, Receipt.inMesh);
    s.tick(500);
    expect(m.receipt, Receipt.delivered);
    expect(s.groupReceipts(g, m).where((r) => r.delivered).length, 2);
    s.tick(2000);
    expect(s.groupReceipts(g, m).where((r) => r.read).length, 1);
    expect(m.receipt, Receipt.delivered, reason: 'gelesen erst, wenn alle gelesen haben');
    // Gruppen-Nachrichten verfallen nicht nach 24 h (Nachholen bis 7 Tage)
    final later = ChatStore(b, autoTick: false, clock: () => now.add(const Duration(hours: 30)));
    later.chats[g] = [Msg(out: true, text: 'x', at: now)..advance(Receipt.inMesh, now)];
    later.tick(10);
    expect(later.chats[g]!.single.receipt, Receipt.inMesh);
  });

  test('empfangen: absender, nachgeholte nachricht einsortiert, gelesen bis nummer', () {
    final b = FakeBackend()..calm = true;
    final id = b.addGroup('familie', [1, 0, 2]);
    final s = ChatStore(b, autoTick: false, clock: () => now);
    final g = s.groupPeer(id);
    final t0 = now.millisecondsSinceEpoch ~/ 1000;
    b
      ..inject(MeshEv(EvKind.message, group: id, from: 'k2', msgId: 3, text: 'bin da', hops: 2, timeS: t0 - 60))
      // nachgeholt: aelter, kommt aber spaeter an
      ..inject(MeshEv(EvKind.message, group: id, from: 'k1', msgId: 1, text: 'wer kommt?', hops: 1, timeS: t0 - 3600), afterMs: 50);
    s.tick(100);
    expect([for (final m in s.of(g)) m.text], ['wer kommt?', 'bin da']);
    expect(s.memberName(g, 'k2'), 'anna#9b6e');
    expect(s.unread(g), 2);
    s.openChat(g);
    expect(s.unread(g), 0);
    expect(b.groupReads, containsAll([(id, 'k1', 1), (id, 'k2', 3)]));
    // Umfrage in der Gruppe: Stimmen von mehreren
    s.sendAttach(g, Attach.poll(7, 'pizza?', ['ja', 'nein']));
    b
      ..inject(MeshEv(EvKind.message, group: id, from: 'k1', msgId: 2, attach: Attach.vote(7, 0)))
      ..inject(MeshEv(EvKind.message, group: id, from: 'k2', msgId: 4, attach: Attach.vote(7, 1)));
    s.tick(10);
    expect(s.of(g).last.votes.length, 2);
  });

  test('einladung annehmen, entfernt werden, austreten, verlauf gespeichert', () async {
    final b = FakeBackend()..calm = true;
    final kv = MemStore();
    final s = ChatStore(b, autoTick: false, clock: () => now, store: kv);
    const inv = Attach(AttachKind.invite, text: 'kletterclub', num: 4, key: 'abcdef0123456789abcdef0123456789', data: [1, 2, 3]);
    b.inject(const MeshEv(EvKind.message, peer: 1, msgId: 0x9001, attach: inv));
    s.tick(10);
    expect(s.of(1).single.attach?.kind, AttachKind.invite);
    expect(s.joinedGroup(inv), isNull);
    final g = s.joinGroup(inv)!;
    expect(s.joinedGroup(inv), g);
    expect(s.groupOf(g)!.name, 'kletterclub');
    b.inject(MeshEv(EvKind.message, group: inv.key, from: 'k1', msgId: 1, text: 'willkommen', timeS: now.millisecondsSinceEpoch ~/ 1000));
    s.tick(10);
    // entfernt: Verlauf bleibt, Gruppe weg
    b.groupLeave(inv.key);
    b.inject(MeshEv(EvKind.groupRemoved, group: inv.key, from: 'k1'));
    s.tick(10);
    expect(s.groupOf(g), isNull);
    expect(s.groupName(g), 'kletterclub');
    expect(s.groupChats, [g]);
    // gespeichert und neu geladen
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final s2 = ChatStore(b, autoTick: false, clock: () => now, store: kv);
    await s2.load();
    final g2 = s2.groupChats.single;
    expect(s2.of(g2).single.text, 'willkommen');
    expect(s2.of(g2).single.from, 'k1');
    expect(s2.groupName(g2), 'kletterclub');
    // Chat loeschen
    s2.leaveGroup(g2);
    expect(s2.groupChats, isEmpty);
  });

  testWidgets('gruppen-chat: namen, x von n, wer hat es, mitglieder', (t) async {
    await phone(t);
    final b = FakeBackend()..calm = true;
    final s = ChatStore(b, autoTick: false, clock: () => now);
    await t.pumpWidget(OffGridApp(session: Session.fixed(s), stage: Stage.app));
    // gruenden ueber die Chatliste
    await t.tap(findText('+gruppe'));
    await t.pump();
    await t.enterText(find.byType(TextField).last, 'festival');
    await t.tap(findText('ben#b31c').last);
    await t.tap(findText('cara#2e77').last);
    await t.pump();
    await t.tap(findText('gründen'));
    await frames(t, 3);
    s.tick(2000);
    final g = s.groupChats.single;
    final id = s.groupOf(g)!.id;
    final t0 = now.millisecondsSinceEpoch ~/ 1000;
    b.inject(MeshEv(EvKind.message, group: id, from: 'k1', msgId: 1, text: 'wer bringt das zelt mit?', hops: 1, timeS: t0));
    s.tick(10);
    await frames(t, 3);
    expect(findTextContaining('festival'), findsOneWidget);
    expect(findText('ben#b31c'), findsOneWidget, reason: 'name ueber der blase');
    await t.enterText(find.byType(TextField), 'ich, und cara die lampen');
    await t.pump();
    await t.tap(findText('senden'));
    s.tick(500);
    await t.pump();
    printOnFailure([for (final w in t.widgetList<Text>(find.byType(Text))) w.data].join(' | '));
    expect(findTextContaining('angekommen bei 2 von 2'), findsOneWidget);
    s.tick(2000);
    await frames(t, 4);
    expect(findTextContaining('gelesen von 1 von 2'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/group_chat.png'));
    // antippen: wer hat sie
    await t.tap(findText('ich, und cara die lampen'));
    await frames(t, 3);
    expect(findText('ben#b31c'), findsWidgets);
    expect(findTextContaining('>>> gelesen'), findsOneWidget);
    expect(findTextContaining('>> angekommen'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/group_receipts.png'));
    await t.tap(findText('schließen'));
    await frames(t, 3);
    // Mitglieder: ich bin Admin, ben zum Admin machen, cara entfernen
    await t.tap(findText('[gruppe]').last);
    await frames(t, 3);
    expect(findText('du'), findsOneWidget);
    expect(findText('[admin]'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/group_info.png'));
    await t.tap(findText('ben#b31c').last);
    await frames(t, 2);
    await t.tap(findText('zum admin machen'));
    s.tick(10);
    await frames(t, 3);
    expect(s.groupOf(g)!.member('k1')!.admin, isTrue);
    expect(findText('[admin]'), findsNWidgets(2));
    await t.tap(findText('cara#2e77').last);
    await frames(t, 2);
    await t.tap(findText('entfernen'));
    await frames(t, 2);
    await t.tap(findText('entfernen').last);
    s.tick(10);
    await frames(t, 3);
    expect(s.groupOf(g)!.members.length, 2);
    // austreten
    await t.tap(findText('austreten'));
    await frames(t, 2);
    await t.tap(findText('austreten').last);
    await frames(t, 3);
    expect(s.groupChats, isEmpty);
    expect(s.open, isNull);
    done();
  });

  testWidgets('einladung im 1:1-chat: beitreten oeffnet die gruppe', (t) async {
    await phone(t);
    final b = FakeBackend()..calm = true;
    final s = ChatStore(b, autoTick: false, clock: () => now);
    await t.pumpWidget(OffGridApp(session: Session.fixed(s), stage: Stage.app));
    b.inject(
      const MeshEv(
        EvKind.message,
        peer: 1,
        msgId: 0x9001,
        attach: Attach(AttachKind.invite, text: 'kletterclub', num: 4, key: 'abcdef0123456789abcdef0123456789'),
      ),
    );
    s.tick(10);
    await t.pump();
    expect(findText('ben: [gruppe] kletterclub'), findsNothing);
    await t.tap(findText('ben#b31c'));
    await frames(t, 3);
    expect(findText('einladung in eine gruppe'), findsOneWidget);
    expect(findText('4 mitglieder'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/group_invite.png'));
    await t.tap(findText('beitreten'));
    await frames(t, 3);
    expect(ChatStore.isGroup(s.open!), isTrue);
    expect(findTextContaining('kletterclub'), findsWidgets);
    done();
  });

  testWidgets('chatliste: gruppe oben mit absender und ungelesenen', (t) async {
    await phone(t);
    final b = FakeBackend()..calm = true;
    final id = b.addGroup('festival', [1, 0, 2, 3]);
    final s = ChatStore(b, autoTick: false, clock: () => now);
    await t.pumpWidget(OffGridApp(session: Session.fixed(s), stage: Stage.app));
    final t0 = now.millisecondsSinceEpoch ~/ 1000;
    b
      ..inject(MeshEv(EvKind.message, group: id, from: 'k1', msgId: 1, text: 'wer bringt das zelt mit?', timeS: t0 - 120))
      ..inject(MeshEv(EvKind.message, group: id, from: 'k3', msgId: 1, text: 'ich hab die lampen', timeS: t0 - 60));
    s.send(2, 'hallo anna');
    s.tick(4000);
    await frames(t, 6);
    expect(findText('festival'), findsOneWidget);
    expect(findText('cara#2e77: ich hab die lampen'), findsOneWidget);
    expect(findText('[gruppe] 4 mitglieder'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/group_list.png'));
    done();
  });
}
