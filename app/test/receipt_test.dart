// Zustellstatus (Punkt 13): wartet → unterwegs → angekommen → gelesen,
// nicht angekommen nach 24 h mit "nochmal senden", Hinweise, Verlauf.
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';

import 'app_test.dart' show done, frames, loadFonts, phone;
import 'fake_backend.dart';

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    await loadFonts();
  });

  var now = DateTime(2026, 12, 7, 12, 40);

  Future<(ChatStore, FakeBackend)> open(WidgetTester t) async {
    await phone(t);
    now = DateTime(2026, 12, 7, 12, 40);
    final b = FakeBackend();
    final s = ChatStore(b, autoTick: false, clock: () => now);
    await t.pumpWidget(OffGridApp(session: Session.fixed(s), stage: Stage.app));
    await t.tap(find.text('anna#9b6e'));
    await t.pump();
    return (s, b);
  }

  test('zustand geht nie zurueck, quittung schlaegt "nicht angekommen"', () {
    final m = Msg(out: true, text: 'x', at: DateTime(2026));
    final t0 = DateTime(2026, 1, 1, 10);
    expect(m.advance(Receipt.inMesh, t0), isTrue);
    expect(m.advance(Receipt.waiting, t0), isFalse);
    expect(m.advance(Receipt.failed, t0), isTrue);
    expect(m.advance(Receipt.inMesh, t0), isFalse, reason: 'nicht angekommen bleibt, bis eine Quittung kommt');
    expect(m.advance(Receipt.read, t0.add(const Duration(hours: 1))), isTrue);
    expect(m.timeOf(Receipt.delivered), isNotNull, reason: 'gelesen heisst auch angekommen');
    expect(m.advance(Receipt.failed, t0), isFalse);
    // gespeichert und geladen: Zeiten bleiben
    final back = Msg.fromJson(m.toJson());
    expect(back.receipt, Receipt.read);
    expect(back.timeOf(Receipt.read), m.timeOf(Receipt.read));
    // alte Speicherstaende ohne Zeiten
    final old = m.toJson()..remove('ts');
    expect(Msg.fromJson(old).times, isEmpty);
  });

  testWidgets('niemand in reichweite: wartet mit hinweis, dann unterwegs', (t) async {
    final (s, b) = await open(t);
    b
      ..link = false
      ..setNetOn(false);
    s.send(2, 'hallo anna');
    b.deliver = false;
    await t.pump();
    expect(find.textContaining('~ wartet'), findsOneWidget);
    expect(find.text(tr.waitNoOne), findsOneWidget);
    // Bluetooth aus: das sagt der Hinweis
    b.setRadio(issue: RadioIssue.off, link: false);
    s.tick(10);
    await t.pump();
    expect(find.text(tr.radioIssues[RadioIssue.off.index]), findsWidgets);
    expect(find.text(tr.waitNoOne), findsNothing);
    b.setRadio(link: true);
    s.send(2, 'jetzt');
    s.tick(200);
    await t.pump();
    expect(find.textContaining('> unterwegs'), findsOneWidget);
    done();
  });

  testWidgets('lange unterwegs, nach 24 h nicht angekommen, nochmal senden', (t) async {
    final (s, b) = await open(t);
    b.deliver = false;
    s.send(2, 'bist du da?');
    s.tick(200);
    await t.pump();
    expect(find.textContaining('> unterwegs'), findsOneWidget);
    expect(find.text(tr.longWay('anna')), findsNothing);
    now = now.add(const Duration(hours: 2));
    s.tick(10);
    await t.pump();
    expect(find.text(tr.longWay('anna')), findsOneWidget);
    now = now.add(const Duration(hours: 23));
    s.tick(10);
    await t.pump();
    expect(find.textContaining('x nicht angekommen'), findsOneWidget);
    expect(find.text(tr.failedInfo('anna')), findsOneWidget);
    // Verlauf beim Antippen
    await t.tap(find.text('bist du da?'));
    await frames(t, 3);
    expect(find.text('> zustellung'), findsOneWidget);
    expect(find.text('12:40  gesendet'), findsOneWidget);
    expect(find.text('12:40  unterwegs'), findsOneWidget);
    expect(find.text('13:40  nicht angekommen'), findsOneWidget);
    await t.tap(find.text(tr.close));
    await frames(t, 3);
    // nochmal senden: neue Nachricht, die alte ist weg
    b.deliver = true;
    await t.tap(find.text(tr.resendBtn));
    await t.pump();
    expect(find.text('bist du da?'), findsOneWidget);
    expect(find.textContaining('x nicht angekommen'), findsNothing);
    expect(s.of(2).where((m) => m.out).single.receipt, Receipt.waiting);
    s.tick(1000);
    await t.pump();
    expect(find.textContaining('>> angekommen'), findsOneWidget);
    done();
  });

  testWidgets('verlauf einer gelesenen nachricht', (t) async {
    final (s, _) = await open(t);
    s.send(2, 'treffpunkt nordtor');
    s.tick(150);
    now = now.add(const Duration(minutes: 3));
    s.tick(3000);
    await t.pump();
    expect(find.textContaining('>>> gelesen'), findsOneWidget);
    await t.tap(find.text('treffpunkt nordtor'));
    await frames(t, 3);
    expect(find.text('12:40  unterwegs'), findsOneWidget);
    expect(find.text('12:43  angekommen'), findsOneWidget);
    expect(find.text('12:43  gelesen'), findsOneWidget);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/receipt_history.png'));
    done();
  });
}
