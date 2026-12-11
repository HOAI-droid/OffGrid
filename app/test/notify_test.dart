// Mitteilungen bei neuer Nachricht (Punkt 8): nur im Hintergrund, nicht im
// Schutzmodus "unsichtbar"; 1:1, Gruppe (mit Absender) und Notruf.
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/l10n/strings.dart';

import 'fake_backend.dart';

void main() {
  setUpAll(() => setLang(Lang.de));
  final now = DateTime(2026, 12, 7, 12, 40);

  test('im hintergrund: mitteilung je nachricht, vorne und unsichtbar nicht', () {
    final b = FakeBackend()..calm = true;
    final s = ChatStore(b, autoTick: false, clock: () => now);
    final notes = <(String, String, String)>[];
    s.onNotify = (t, ti, tx) async => notes.add((t, ti, tx));

    // vorne: keine Mitteilung
    b.inject(const MeshEv(EvKind.message, peer: 1, msgId: 1, text: 'hallo', hops: 1));
    s.tick(10);
    expect(notes, isEmpty);

    s.foreground = false;
    b.inject(const MeshEv(EvKind.message, peer: 2, msgId: 2, text: 'bin am bahnhof', hops: 2));
    s.tick(10);
    expect(notes.single.$2, 'anna#9b6e');
    expect(notes.single.$3, 'bin am bahnhof');

    // Gruppe: Titel = Gruppe, Text mit Absender
    final id = b.addGroup('festival', [1, 0, 3]);
    b.inject(MeshEv(EvKind.message, group: id, from: 'k3', msgId: 1, text: 'zelt steht', timeS: now.millisecondsSinceEpoch ~/ 1000));
    s.tick(10);
    expect(notes.last.$1, 'g:$id');
    expect(notes.last.$2, 'festival');
    expect(notes.last.$3, 'cara#2e77: zelt steht');

    // Notruf
    b.inject(
      const MeshEv(EvKind.sos, peer: 3, msgId: 9, hops: 1, attach: Attach(AttachKind.sos, lat: 50.1, lon: 8.6, accM: 10, key: 'c4a1')),
    );
    s.tick(10);
    expect(notes.last.$2, 'S O S');
    expect(notes.last.$3, contains('cara#2e77'));

    // Stimmen und Quittungen sind keine Mitteilung wert
    final n = notes.length;
    b.inject(const MeshEv(EvKind.delivered, msgId: 5));
    s.tick(10);
    expect(notes.length, n);

    // unsichtbar: nie
    b.setProtect(Protect.hidden);
    b.inject(const MeshEv(EvKind.message, peer: 1, msgId: 3, text: 'geheim', hops: 1));
    s.tick(10);
    expect(notes.length, n);
  });
}
