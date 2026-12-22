// Unterseiten nach den Bildvorlagen: oeffnen, Aussehen, "zurueck".
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';

import 'app_test.dart' show done, frames, loadFonts, phone, tapSeen;
import 'fake_backend.dart';
import 'finders.dart';

Nearby near(int link, String handle, int rssi, {String key = '', LoraState? lora}) => Nearby(
  link: link,
  key: key,
  name: handle.split('#').first,
  handle: handle,
  fingerprint: '0e4a 92f1',
  logoStyle: 0,
  logoVariant: 0,
  rssi: rssi,
  lora: lora,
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
