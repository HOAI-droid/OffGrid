// Lage (Punkt 14): nur sichtbar, wenn etwas los ist; verbunden, Notruf,
// meine Leute, "ich bin in sicherheit"; zuklappbar.
import 'package:flutter_test/flutter_test.dart';

import 'finders.dart';

import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';
import 'package:offgrid/screens/sos.dart';

import 'app_test.dart' show done, frames, loadFonts, phone;
import 'fake_backend.dart';

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    await loadFonts();
  });

  Future<ChatStore> open(WidgetTester t, FakeBackend b) async {
    await phone(t);
    final s = ChatStore(b, autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
    await t.pumpWidget(OffGridApp(session: Session.fixed(s), stage: Stage.app));
    await frames(t, 3);
    return s;
  }

  testWidgets('alltag: keine lage, die chatliste bleibt wie sie ist', (t) async {
    final s = await open(t, FakeBackend()..calm = true);
    expect(s.crisis, isFalse);
    expect(findTextContaining(tr.lageTitle), findsNothing);
    expect(findTextContaining(tr.safeTitle), findsNothing);
    done();
  });

  testWidgets('krise: lage zugeklappt, aufklappen, meine leute, sicher melden', (t) async {
    final b = FakeBackend();
    final s = await open(t, b);
    s.safePeer['9b6e4c1a'] = 2; // anna hat sich gemeldet
    s.of(1).add(Msg(out: false, text: 'bin am bahnhof', at: DateTime(2026, 12, 7, 11, 5)));
    b.inject(
      MeshEv(
        EvKind.sos,
        peer: 3,
        hops: 1,
        attach: const Attach(AttachKind.sos, lat: 50.1201, lon: 8.6950, accM: 30, num: 1, key: '2e77a0b9'),
      ),
    );
    s.tick(100);
    await frames(t, 3);
    // Notruf-Banner gesehen, zurueck in die Chatliste
    s.sos.last.seen = true;
    s.setLageOpen(false);
    await frames(t, 3);
    expect(s.crisis, isTrue);
    // standardmaessig zugeklappt: eine leise Zeile
    expect(findText('> lage'), findsOneWidget);
    expect(findText('!! '), findsOneWidget);
    expect(findText('1 notruf in der nähe'), findsOneWidget);
    expect(findTextContaining('meine leute'), findsNothing);
    expect(findTextContaining(tr.safeTitle), findsNothing);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/lage_closed.png'));

    // aufklappen
    await t.tap(findText('> lage'));
    await frames(t, 2);
    expect(findText('v lage'), findsOneWidget);
    expect(findText('1 notruf in der nähe · antippen'), findsOneWidget);
    expect(findText('meine leute: 1 in sicherheit · 1 braucht hilfe · 2 ohne meldung'), findsOneWidget);
    await t.tap(findTextContaining('meine leute'));
    await frames(t, 2);
    expect(findText('ben · keine meldung · zuletzt gehört 11:05'), findsOneWidget);
    expect(findText('anna · in sicherheit · 12:10'), findsOneWidget);
    expect(findText('cara · notruf · verletzt'), findsOneWidget);
    expect(findText('verbunden'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/lage.png'));

    // sicher melden: fuehrt auf die Seite "sicher"
    await t.tap(findText('[ ich bin in sicherheit ]'));
    await frames(t, 5);
    expect(find.byType(SafeScreen), findsOneWidget);
    done();
  });
}
