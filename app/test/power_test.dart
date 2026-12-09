// Akku: die App wacht nur auf, wenn etwas faellig ist oder Daten kommen;
// Durchhalte-Modus bleibt gespeichert; der Akku-Hinweis kommt einmal.
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/storage.dart';

import 'fake_backend.dart';

/// Zaehlt Schritte und merkt sich die Funk-Stufe.
class _Counting extends FakeBackend {
  int steps = 0;
  DateTime? due;
  ({bool foreground, bool endurance})? power;

  @override
  List<MeshEv> step(int ms) {
    steps++;
    return super.step(ms);
  }

  @override
  DateTime? nextDue() => due;

  @override
  void setPower({required bool foreground, required bool endurance}) =>
      power = (foreground: foreground, endurance: endurance);
}

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  test('ohne anlass schlaeft der takt, daten wecken sofort', () async {
    final b = _Counting();
    final s = ChatStore(b);
    await _wait(300);
    // frueher: alle 100 ms ein schritt (3 in 300 ms); jetzt hoechstens alle 2 s
    expect(b.steps, 0);
    b.onWake!();
    b.onWake!(); // mehrere anrufe fallen zusammen
    await _wait(20);
    expect(b.steps, 1);
    expect(s.wakesPerMin, 1);
    s.dispose();
    expect(b.onWake, isNull);
  });

  test('der takt wacht zur frist des kerns auf', () async {
    final b = _Counting()..due = DateTime.now().add(const Duration(milliseconds: 120));
    final s = ChatStore(b);
    await _wait(60);
    expect(b.steps, 0);
    b.due = null;
    await _wait(150);
    expect(b.steps, 1);
    s.dispose();
  });

  test('eingaben wecken den takt (senden geht sofort raus)', () async {
    final b = _Counting();
    final s = ChatStore(b);
    s.send(1, 'hallo');
    await _wait(20);
    expect(b.steps, 1);
    s.dispose();
  });

  test('schlafgrenze: sichtbar 2 s, hintergrund 10 s, durchhalten 30 s', () async {
    var now = DateTime(2026, 12, 9, 20);
    final s = ChatStore(_Counting(), autoTick: false, clock: () => now);
    expect(s.nextWake(), now.add(ChatStore.sleepForeground));
    s.foreground = false;
    expect(s.nextWake(), now.add(ChatStore.sleepBackground));
    await s.setEndurance(true);
    expect(s.nextWake(), now.add(ChatStore.sleepEndurance));
  });

  test('durchhalte-modus: gespeichert, funk sparsam, animationen aus', () async {
    final kv = MemStore();
    final b = _Counting();
    bool? anim;
    final s = ChatStore(b, autoTick: false, store: kv)..onAnimate = (on) => anim = on;
    await s.setEndurance(true);
    expect(b.power, (foreground: true, endurance: true));
    expect(anim, isFalse);
    s.foreground = false;
    expect(b.power, (foreground: false, endurance: true));

    // nach dem neustart wieder an
    final b2 = _Counting();
    final s2 = ChatStore(b2, autoTick: false, store: kv);
    await s2.load();
    expect(s2.endurance, isTrue);
    expect(b2.power, (foreground: true, endurance: true));
  });

  test('akku knapp: hinweis einmal, nach dem laden wieder', () async {
    final kv = MemStore();
    var level = 19;
    final s = ChatStore(_Counting(), autoTick: false, store: kv)..battery = () async => level;
    await s.checkBattery();
    expect(s.enduranceHint, isTrue);
    s.dismissEnduranceHint();
    await s.checkBattery();
    expect(s.enduranceHint, isFalse);

    // auch nach einem neustart nicht noch einmal
    final s2 = ChatStore(_Counting(), autoTick: false, store: kv)..battery = () async => level;
    await s2.load();
    await s2.checkBattery();
    expect(s2.enduranceHint, isFalse);

    // geladen, dann wieder knapp: neuer hinweis
    level = 80;
    await s2.checkBattery();
    level = 15;
    await s2.checkBattery();
    expect(s2.enduranceHint, isTrue);
    // einschalten nimmt den hinweis weg, nie automatisch an
    expect(s2.endurance, isFalse);
    await s2.setEndurance(true);
    expect(s2.enduranceHint, isFalse);
  });

  test('im durchhalte-modus kein hinweis', () async {
    final s = ChatStore(_Counting(), autoTick: false)..battery = () async => 5;
    await s.setEndurance(true);
    await s.checkBattery();
    expect(s.enduranceHint, isFalse);
  });
}
