// Lesbarkeit (Punkt 11): Kontrast, Schriftstufen, Knopfhoehe, Schriftgroesse
// hoechstens 125 % ohne Ueberlauf, Schreibung und grosse Schrift gespeichert.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'finders.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offgrid/ascii/theme.dart';
import 'package:offgrid/ascii/widgets.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';

import 'app_test.dart' show done, frames, loadFonts, openSetting, phone, tapSeen;
import 'fake_backend.dart';

double _lum(Color c) {
  double ch(double v) => v <= .03928 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
  return .2126 * ch(c.r) + .7152 * ch(c.g) + .0722 * ch(c.b);
}

/// Kontrastverhaeltnis nach WCAG.
double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    await loadFonts();
  });
  tearDown(() => setNormalCase(false));

  test('jede textfarbe hat auf dem hintergrund mindestens 4,5:1', () {
    final colors = {'text': Og.text, 'bright': Og.bright, 'mid': Og.mid, 'dim': Og.dim, 'red': Og.red, 'amber': Og.amber, ...Og.accents};
    for (final e in colors.entries) {
      expect(contrast(e.value, Og.bg), greaterThanOrEqualTo(4.5), reason: e.key);
    }
    expect(contrast(Og.faint, Og.bg), lessThan(4.5), reason: 'faint nur fuer linien');
    expect(ogStyle(12, Og.faint).color, Og.dim, reason: 'text in faint wird dim');
  });

  test('schriftskala des design-systems, nichts unter 10', () {
    for (final s in <double>[9, 10, 11, 12, 13, 14, 15, 18, 22]) {
      final got = ogStyle(s, Og.text).fontSize!;
      expect(got, greaterThanOrEqualTo(OgType.micro), reason: '$s');
      expect(OgType.all, contains(got), reason: '$s');
    }
    expect(ogTitle(Og.text).fontSize, OgType.title);
    expect(ogButton(Og.text).fontSize, OgType.button);
    expect(ogStyle(13, Og.text).fontFeatures, contains(const FontFeature.tabularFigures()), reason: 'zahlen fluchten');
    expect(ogStyle(5, Og.text).fontSize, 5, reason: 'kleine ascii-grafik bleibt');
  });

  testWidgets('knoepfe mindestens 48 hoch, ein wort bricht nicht um', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: OgScope(
          settings: OgSettings(),
          child: Scaffold(
            body: Row(
              children: [SizedBox(width: 90, child: OgButton('wasser/essen', minHeight: 34, onTap: () {}))],
            ),
          ),
        ),
      ),
    );
    expect(t.getSize(find.byType(OgButton)).height, greaterThanOrEqualTo(48));
    expect(t.takeException(), isNull);
  });

  Future<Session> app(WidgetTester t, {double system = 1, MemStore? kv}) async {
    await phone(t);
    t.platformDispatcher.textScaleFactorTestValue = system;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = ChatStore(FakeBackend(), autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40));
    final ses = Session.fixed(store, kv: kv);
    await t.pumpWidget(OffGridApp(session: ses, stage: Stage.app));
    await t.pump();
    return ses;
  }

  double scale(WidgetTester t) => MediaQuery.textScalerOf(t.element(find.byType(Scaffold).first)).scale(10) / 10;

  testWidgets('systemschrift 200 %: hoechstens 125 %, kein ueberlauf auf den hauptseiten', (t) async {
    await app(t, system: 2);
    expect(scale(t), 1.25);
    Future<void> visit(String tap) async {
      await t.tap(findText(tap).first);
      await frames(t, 8);
      expect(t.takeException(), isNull, reason: tap);
    }

    await visit('[2:karte]');
    await visit('[3:mesh]');
    await visit('[4:ich]');
    await visit('[1:chats]');
    await visit('anna#9b6e');
    await t.tap(find.text('<'));
    await frames(t, 4);
    await visit('[!sos]');
    // die ganze Seite einmal durchrollen
    for (var i = 0; i < 6; i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await frames(t, 2);
      expect(t.takeException(), isNull, reason: 'sos $i');
    }
    done();
  });

  testWidgets('kleine systemschrift bleibt, grosse schrift fest 125 %', (t) async {
    final ses = await app(t, system: 1);
    expect(scale(t), 1);
    await ses.setBigText(true);
    await t.pump();
    expect(scale(t), 1.25);
    done();
  });

  testWidgets('unter ich: schreibung und grosse schrift umschalten, beides gespeichert', (t) async {
    final kv = MemStore();
    final ses = await app(t, kv: kv);
    expect(find.text('[1:chats]'), findsOneWidget, reason: 'wie in der vorlage alle klein');
    expect(find.text('[2:karte]'), findsOneWidget, reason: 'standard: inaktive klein');
    await openSetting(t, tr.appearance);
    final toggle = find.textContaining(tr.normalCaseToggle);
    await t.dragUntilVisible(toggle, find.byType(Scrollable).first, const Offset(0, -300));
    await t.ensureVisible(toggle);
    await t.pump();
    await t.tap(toggle);
    await frames(t, 2);
    expect(find.text('[1:Chats]'), findsOneWidget);
    expect(find.text('[!SOS]'), findsOneWidget);
    expect(await kv.read('cased'), '1');
    await t.ensureVisible(find.textContaining(tr.bigText));
    await t.pump();
    await t.tap(find.textContaining(tr.bigText));
    await frames(t, 2);
    expect(ses.bigText, isTrue);
    expect(await kv.read('bigText'), '1');

    // technische angaben: logo-details erscheinen
    await openSetting(t, tr.techTitle);
    final tech = find.textContaining(tr.techToggle);
    await t.ensureVisible(tech);
    await t.pump();
    expect(find.textContaining('2 b, einmal'), findsNothing);
    await t.tap(tech);
    await frames(t, 2);
    expect(await kv.read('tech'), '1');
    await t.tap(findText('[4:ich]'));
    await frames(t, 4);
    await tapSeen(t, findText(tr.pageName));
    await frames(t, 4);
    expect(find.textContaining('2 b, einmal'), findsOneWidget);

    // neu gestartet: alles wieder da
    setNormalCase(false);
    techInfo = false;
    final again = Session.fixed(ChatStore(FakeBackend(), autoTick: false), kv: kv);
    await again.loadLook();
    expect([again.bigText, again.cased, again.tech, tr.send], [true, true, true, 'Senden']);
    await again.setTech(false);
    again.store.dispose();
    done();
  });
}
