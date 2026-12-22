// Peiler: Richtung aus Signalstaerke beim Drehen, Nachfuehren beim Gehen, Kompass.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'finders.dart';

import 'package:material_ui/material_ui.dart';
import 'package:offgrid/ascii/theme.dart';
import 'package:offgrid/ascii/widgets.dart' show DecodeText;
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/device.dart';
import 'package:offgrid/backend/direction.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/screens/search.dart';

import 'app_test.dart' show done, loadFonts, phone;
import 'fake_backend.dart';

/// Signal beim Drehen: vorne bis zu [shadow] dB staerker als hinten (Koerper),
/// dazu Rauschen von +-[noise] dB wie bei echtem Bluetooth.
int dbmAt(double facing, double target, {double base = -75, double shadow = 8, double noise = 4, math.Random? rnd}) {
  final diff = DirectionFinder.wrap(target - facing) * math.pi / 180;
  final n = rnd == null ? 0 : (rnd.nextDouble() * 2 - 1) * noise;
  return (base + shadow / 2 * math.cos(diff) + n).round();
}

/// Einmal langsam drehen, ab [from], [step] Grad je Messung.
void turn(DirectionFinder f, double target, {double from = 0, double step = 4, math.Random? rnd, double shadow = 8}) {
  for (var a = from; a <= from + 370 && f.state == Peil.turning; a += step) {
    f.sample(DirectionFinder.norm(a), dbmAt(a, target, rnd: rnd, shadow: shadow));
  }
}

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    await loadFonts();
  });

  test('einmal drehen: richtung auf wenige grad, auch mit rauschen', () {
    for (final target in <double>[0, 45, 100, 200, 315]) {
      final rnd = math.Random(target.round());
      final f = DirectionFinder()..startTurn();
      expect(f.state, Peil.turning);
      turn(f, target, from: 30, rnd: rnd);
      expect(f.state, Peil.guiding, reason: '$target');
      expect(DirectionFinder.wrap(f.bearing! - target).abs(), lessThan(15), reason: 'ziel $target, gefunden ${f.bearing}');
      expect(f.arrow(target), closeTo(0, 15), reason: 'schaut man hin, zeigt der pfeil nach vorn');
      expect(f.arrow(DirectionFinder.norm(target + 90))!, closeTo(-90, 15), reason: 'ziel links');
    }
  });

  test('erst nach fast einer ganzen drehung, rueckwaerts drehen zaehlt auch', () {
    final f = DirectionFinder()..startTurn();
    for (var a = 0.0; a < 300; a += 5) {
      f.sample(a, dbmAt(a, 90));
    }
    expect(f.state, Peil.turning);
    expect(f.progress, closeTo(295 / 330, .02));
    // gegen den uhrzeigersinn
    final g = DirectionFinder()..startTurn();
    for (var a = 360.0; a >= -10; a -= 5) {
      g.sample(DirectionFinder.norm(a), dbmAt(a, 250));
    }
    expect(g.state, Peil.guiding);
    expect(DirectionFinder.wrap(g.bearing! - 250).abs(), lessThan(20));
  });

  test('kein unterschied zwischen den richtungen: ehrlich "unklar"', () {
    final f = DirectionFinder()..startTurn();
    turn(f, 100, shadow: 1);
    expect(f.state, Peil.unclear);
    expect(f.bearing, isNull);
    expect(f.arrow(0), isNull);
    f.startTurn();
    turn(f, 100);
    expect(f.state, Peil.guiding, reason: 'nochmal drehen geht');
  });

  test('beim gehen: schwaecher als vorher -> nochmal pruefen, staerker -> weiter', () {
    var now = DateTime(2026, 12, 10, 12);
    final f = DirectionFinder(clock: () => now)..startTurn();
    turn(f, 60);
    expect(f.state, Peil.guiding);
    f.level(-70);
    f.level(-64);
    expect(f.best, -64, reason: 'naeher: bester wert waechst mit');
    f.level(-68);
    expect(f.state, Peil.guiding, reason: 'kleine schwankung zaehlt nicht');
    f.level(-72);
    now = now.add(const Duration(seconds: 2));
    f.level(-72);
    expect(f.state, Peil.guiding, reason: 'kurzer einbruch zaehlt nicht');
    now = now.add(const Duration(seconds: 2));
    f.level(-73);
    expect(f.state, Peil.recheck);
    f.level(-66);
    expect(f.state, Peil.guiding, reason: 'wieder staerker: weiter');
    f.startTurn();
    expect([f.state, f.progress], [Peil.turning, 0]);
  });

  test('kompass: flach und aufrecht, in alle richtungen', () {
    // Magnetfeld (Nordhalbkugel): 20 uT nach Norden, 40 uT nach unten
    for (final h in <double>[0, 30, 90, 180, 270, 333]) {
      final r = h * math.pi / 180;
      // flach, Bildschirm oben, oberer Rand zeigt nach h: Norden im Geraet = (-sin h, cos h, 0)
      final flat = compassHeading([0, 0, 9.81], [-20 * math.sin(r), 20 * math.cos(r), -40]);
      expect(DirectionFinder.wrap(flat! - h).abs(), lessThan(.01), reason: 'flach $h');
      // aufrecht vor der Brust, Rueckseite zeigt nach h: Norden im Geraet = (-sin h, 0, -cos h)
      final up = compassHeading([0, 9.81, 0], [-20 * math.sin(r), -40, -20 * math.cos(r)]);
      expect(DirectionFinder.wrap(up! - h).abs(), lessThan(.01), reason: 'aufrecht $h');
    }
    expect(compassHeading([0, 0, 0], [1, 2, 3]), isNull);
  });

  testWidgets('suchmodus: drehen, pfeil mit signalstaerke darunter, schwaecher -> nochmal pruefen', (t) async {
    await phone(t);
    var now = DateTime(2026, 12, 10, 12);
    final fake = FakeBackend();
    final store = ChatStore(fake, autoTick: false, clock: () => now);
    final device = FakeDevice();
    final x = BuriedSignal('OG5A2101')..add(now, -74);
    fake.signals.add(x);
    await t.pumpWidget(
      MaterialApp(
        home: OgScope(
          settings: OgSettings(),
          child: Scaffold(
            backgroundColor: Og.bg,
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: SearchPage(store: store, device: device, onBack: () {}),
            ),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(findText(tr.peilNoCompass), findsOneWidget, reason: 'ohne kompass: ehrlich sagen');

    // Kompass meldet sich: erst drehen
    device.compass.add(0);
    await t.pump(const Duration(milliseconds: 300));
    expect(findText(tr.peilStart), findsOneWidget);
    // Blocktitel (wird eingeblendet): Zieltext pruefen
    expect(find.byWidgetPredicate((w) => w is DecodeText && w.text.toLowerCase().contains('og5a2101')), findsOneWidget);
    expect(find.textContaining('-74 dBm (MITTEL)', findRichText: true), findsOneWidget, reason: 'gemessene staerke in worten');
    await t.tap(findText(tr.peilStartBtn));
    await t.pump();

    // langsam einmal herum; das Signal kommt von rechts (90°)
    final rnd = math.Random(7);
    for (var a = 0.0; a <= 360; a += 6) {
      for (var k = 0; k < 4; k++) {
        device.compass.add(DirectionFinder.norm(a));
      }
      now = now.add(const Duration(milliseconds: 300));
      x.add(now, dbmAt(a, 90, rnd: rnd));
      await t.pump(const Duration(milliseconds: 260));
      if (findText(tr.peilGo).evaluate().isNotEmpty) break;
    }
    expect(findText(tr.peilGo), findsOneWidget, reason: 'richtung gefunden');
    // nach rechts drehen: der pfeil zeigt nach vorn
    for (var k = 0; k < 20; k++) {
      device.compass.add(90);
    }
    await t.pump(const Duration(milliseconds: 300));
    final arrow = t.widget<CustomPaint>(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ArrowPainter));
    expect((arrow.painter! as ArrowPainter).angle!, closeTo(0, 20));
    await expectLater(find.byType(SearchPage), matchesGoldenFile('goldens/search_peil.png'));

    // losgehen: erst staerker, dann deutlich schwaecher
    for (final r in [-68, -66, -66, -65]) {
      now = now.add(const Duration(milliseconds: 500));
      x.add(now, r);
      await t.pump(const Duration(milliseconds: 260));
    }
    for (var i = 0; i < 14; i++) {
      now = now.add(const Duration(milliseconds: 500));
      x.add(now, -80);
      await t.pump(const Duration(milliseconds: 260));
    }
    expect(findText(tr.peilRecheck), findsOneWidget, reason: 'schwaecher: richtung pruefen');
    expect(findText(tr.peilAgainBtn), findsOneWidget);
    await t.tap(findText(tr.peilAgainBtn));
    await t.pump(const Duration(milliseconds: 300));
    expect(findTextContaining(tr.peilTurning(0).substring(0, 10)), findsOneWidget, reason: 'nochmal drehen');
    await t.pumpWidget(const SizedBox());
    done();
  });
}
