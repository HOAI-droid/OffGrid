// Unterseiten nach den Bildvorlagen: oeffnen, Aussehen, "zurueck".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';

import 'app_test.dart' show done, frames, hold, loadFonts, phone, tapSeen;
import 'fake_backend.dart';
import 'finders.dart';

Nearby near(int link, String handle, int rssi, {String key = '', LoraState? lora, int trust = 0}) => Nearby(
  link: link,
  key: key,
  name: handle.split('#').first,
  handle: handle,
  fingerprint: '0e4a 92f1',
  logoStyle: 0,
  logoVariant: 0,
  rssi: rssi,
  lora: lora,
  trust: trust,
);

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    await loadFonts();
  });

  Future<Session> app(WidgetTester t, {List<Nearby> around = const []}) async {
    await phone(t);
    final store = ChatStore(FakeBackend()..around = around, autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
    final ses = Session.fixed(store);
    await t.pumpWidget(OffGridApp(session: ses, stage: Stage.app));
    await t.pump();
    return ses;
  }

  for (final (name, title) in [
    ('power', () => tr.pagePower),
    ('audio', () => tr.pageLogo),
    ('lora', () => tr.pageLora),
    ('share', () => tr.pageShare),
  ]) {
    testWidgets('unterseite $name', (t) async {
      await app(t, around: [near(1, 'lora-2df4', -64, lora: LoraState.packed(23 | 2 << 8 | 5 << 16))]);
      await t.tap(findText('[4:ich]'));
      await frames(t, 4);
      await tapSeen(t, findTextContaining(title()));
      await frames(t, 14);
      await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/page_$name.png'));
      await tapSeen(t, findText(tr.backBtn));
      await frames(t, 4);
      expect(findTextContaining('fingerprint:'), findsOneWidget, reason: 'wieder auf ich');
      done();
    });
  }

  testWidgets('kontakt & schluessel aus dem chat', (t) async {
    await app(t);
    await t.tap(findText('anna#9b6e'));
    await frames(t, 4);
    await t.tap(find.bySemanticsLabel(RegExp(tr.pageContact)).first);
    await frames(t, 14);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/page_contact.png'));
    await tapSeen(t, findText(tr.backBtn));
    await frames(t, 4);
    expect(findTextContaining('anna#9b6e'), findsWidgets);
    done();
  });

  testWidgets('aeltere version daneben: hinweis auf mesh und unter der wartenden nachricht', (t) async {
    final key = FakeBackend().contacts[2].key;
    final ses = await app(
      t,
      around: [
        near(1, 'anna#9b6e', -52, key: key, trust: 2),
        near(2, 'cem#11aa', -60, key: 'ff'),
      ],
    );
    ses.store.of(2).add(Msg(out: true, text: 'bist du da?', at: DateTime(2026, 12, 7, 12, 30), msgId: 77));
    await t.tap(findText('[3:mesh]'));
    await frames(t, 14);
    expect(findText(tr.outdated), findsOneWidget, reason: 'nur bei anna');
    await t.tap(findText('[1:chats]'));
    await frames(t, 4);
    await tapSeen(t, findText('anna#9b6e'));
    await frames(t, 8);
    expect(findTextContaining('anna: ${tr.outdated}'), findsOneWidget);
    done();
  });

  testWidgets('kontakt blockieren, zulassen, loeschen', (t) async {
    final ses = await app(t), s = ses.store;
    s.of(2).add(Msg(out: false, text: 'bin am brunnen', at: DateTime(2026, 12, 7, 12, 30), msgId: 3));
    Future<void> contact() async {
      await t.tap(findText('anna#9b6e').first);
      await frames(t, 4);
      await t.tap(find.bySemanticsLabel(RegExp(tr.pageContact)).first);
      await frames(t, 14);
    }

    await contact();
    await t.ensureVisible(findText(tr.blockContact));
    await hold(t, findText(tr.blockContact));
    await frames(t, 4);
    expect(s.backend.contacts[2].blocked, isTrue);
    expect(findTextContaining(tr.blocked), findsOneWidget);
    expect(findText(tr.unblockContact), findsOneWidget);
    await tapSeen(t, findText(tr.backBtn));
    await frames(t, 4);
    expect(findText(tr.blockedNote), findsOneWidget);
    expect(find.byType(TextField), findsNothing, reason: 'antworten kaemen nicht an');
    expect(findTextContaining('bin am brunnen'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chat_blocked.png'));
    await t.tap(findText(tr.unblock));
    await frames(t, 2);
    expect(s.backend.contacts[2].blocked, isFalse);
    expect(find.byType(TextField), findsOneWidget);

    await t.tap(find.bySemanticsLabel(RegExp(tr.pageContact)).first);
    await frames(t, 14);
    await t.ensureVisible(findText(tr.deleteContact));
    await hold(t, findText(tr.deleteContact));
    await frames(t, 6);
    expect(findTextContaining('anna#9b6e'), findsNothing);
    expect(findTextContaining('cara#2e77'), findsOneWidget);
    expect(s.open, isNull);
    done();
  });

  testWidgets('mesh mit geraeten in reichweite: netzbild und balken', (t) async {
    await app(
      t,
      around: [
        near(1, 'dora#7c10', -58),
        near(2, 'emil#04aa', -82),
        near(3, 'lora-2df4', -64, lora: LoraState.packed(23 | 2 << 8 | 5 << 16)),
      ],
    );
    await t.tap(findText('[3:mesh]'));
    await frames(t, 14);
    expect(findText(tr.addContact), findsNWidgets(2), reason: 'zwei handys sind noch keine kontakte');
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/mesh_near.png'));
    done();
  });
}
