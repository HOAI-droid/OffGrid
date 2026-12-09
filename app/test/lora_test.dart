// LoRa-Sendezeit (Punkt 7): Stand des Moduls lesen und zeigen, ehrlicher
// Hinweis, wenn ein Foto nur ueber LoRa gehen koennte.
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/l10n/strings.dart';

import 'fake_backend.dart';

Nearby _n(int link, String name, {LoraState? lora}) => Nearby(
    link: link,
    key: 'k$link',
    name: name,
    handle: '$name#0001',
    fingerprint: '0000',
    logoStyle: 0,
    logoVariant: 0,
    lora: lora);

class _Air extends FakeBackend {
  List<Nearby> around = const [];
  @override
  List<Nearby> get nearby => around;
  @override
  bool get onlyLora => around.isNotEmpty && around.every((n) => n.module);
}

void main() {
  test('stand des moduls: entpacken und merken', () {
    final s = LoraState.packed(23 | 2 << 8 | 5 << 16);
    expect((s.airtime, s.queued, s.held), (23, 2, 5));
    final n = _n(1, 'lora-ab12').withRate(900).withLora(s);
    expect(n.module, isTrue);
    expect(n.rate, 900);
    expect(n.withRssi(-60).lora?.airtime, 23);
    expect(_n(2, 'anna').module, isFalse);
    expect(_n(3, 'x', lora: s).module, isTrue);
  });

  test('foto nur ueber lora: hinweis, sonst nicht', () {
    final b = _Air();
    final s = ChatStore(b, autoTick: false);
    final photo = Msg(out: true, text: '', at: DateTime(2026), attach: const Attach(AttachKind.image));
    final text = Msg(out: true, text: 'hallo', at: DateTime(2026));
    expect(s.waitsOffLora(photo), isFalse); // niemand da: nichts zu sagen
    b.around = [_n(1, 'lora-ab12')];
    expect(s.waitsOffLora(photo), isTrue);
    expect(s.waitsOffLora(text), isFalse); // text geht ueber lora
    b.around = [_n(1, 'lora-ab12'), _n(2, 'anna')];
    expect(s.waitsOffLora(photo), isFalse); // handy da: geht per bluetooth
    b.around = [_n(1, 'lora-ab12')];
    photo.receipt = Receipt.inMesh;
    expect(s.waitsOffLora(photo), isFalse);
  });

  test('texte in jeder sprache', () {
    for (final l in Lang.values) {
      setLang(l);
      expect(tr.loraState(23, 2, 5), allOf(contains('23'), contains('2'), contains('5')));
      expect(tr.notOverLora, contains('lora'));
    }
    setLang(Lang.de);
  });
}
