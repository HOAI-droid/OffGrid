// Meshtastic-Weg: Protobuf, Filter, Sendebremse und zwei Handys, die sich nur
// ueber ein (nachgebautes) Meshtastic-Netz erreichen.
//
// Braucht fuer den letzten Test die Rust-Bibliothek fuer den Rechner:  cd rust && cargo build
import 'dart:async';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/live_backend.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/net/meshtastic.dart';
import 'package:offgrid/src/rust/frb_generated.dart';
import 'package:og_ble/og_ble.dart';

const _lib = 'rust/target/debug/libog_bridge.so';

int? _n(List<PbField> f, int field) => f.where((x) => x.field == field && x.n != null).firstOrNull?.n;
Uint8List? _b(List<PbField> f, int field) => f.where((x) => x.field == field && x.b != null).firstOrNull?.b;

/// Nachgebautes Meshtastic-Netz: jedes Geraet hat 8 Kanal-Plaetze; ein Paket
/// erreicht alle anderen Geraete, die einen Kanal mit gleichem Namen und
/// Schluessel haben (unter ihrem eigenen Platz).
class _MtNet {
  final radios = <_FakeRadio>[];
  final kinds = <int>[];
  int hello = 0;

  _FakeRadio radio(String name, {Map<int, String> used = const {}}) {
    final r = _FakeRadio(this, radios.length + 1, name);
    for (final e in used.entries) {
      r.channels[e.key] = (name: e.value, psk: Uint8List.fromList([1]), role: e.key == 0 ? 1 : 2);
    }
    radios.add(r);
    return r;
  }
}

typedef _Ch = ({String name, Uint8List psk, int role});

class _FakeRadio implements MeshtasticRadio {
  _FakeRadio(this.net, this.node, this.name);
  final _MtNet net;
  final int node;
  final String name;
  final ctl = StreamController<BleEvent>.broadcast();
  final channels = <int, _Ch>{};
  bool connected = false;
  final writes = <Uint8List>[];

  @override
  Stream<BleEvent> get events => ctl.stream;

  @override
  Future<void> scan(bool on) async {
    if (on) Timer.run(() => ctl.add(BleFound('dev$node', name, -60)));
  }

  @override
  Future<void> connect(String device) async {
    connected = true;
    Timer.run(() => ctl.add(const BleLinkUp(1, 240, central: true)));
  }

  @override
  Future<void> disconnect() async {
    connected = false;
    ctl.add(const BleLinkDown(1));
  }

  void _from(Pb p) => ctl.add(BleData(1, p.take()));

  @override
  Future<void> write(Uint8List d) async {
    writes.add(d);
    final f = pbRead(d);
    final cfg = _n(f, 3);
    if (cfg != null) {
      _from(Pb()..bytes(3, (Pb()..varint(1, node)).take()));
      for (var i = 0; i < 8; i++) {
        final c = channels[i];
        final s = Pb();
        if (c != null) {
          s
            ..bytes(2, c.psk)
            ..string(3, c.name);
        }
        _from(
          Pb()..bytes(
            10,
            (Pb()
                  ..varint(1, i)
                  ..bytes(2, s.take())
                  ..varint(3, c?.role ?? 0))
                .take(),
          ),
        );
      }
      _from(Pb()..varint(7, cfg));
      return;
    }
    final pk = _b(f, 1);
    if (pk == null) return;
    final p = pbRead(pk);
    final data = pbRead(_b(p, 4)!);
    final port = _n(data, 1);
    final payload = _b(data, 2)!;
    if (port == Mt.portAdmin) {
      final ch = pbRead(_b(pbRead(payload), 33)!);
      final st = pbRead(_b(ch, 2)!);
      channels[_n(ch, 1)!] = (name: String.fromCharCodes(_b(st, 3)!), psk: Uint8List.fromList(_b(st, 2)!), role: _n(ch, 3)!);
      return;
    }
    if (port != Mt.portPrivate) return;
    if (payload[1] == 0x01) net.hello++;
    net.kinds.add(payload[2] & 0x0f);
    final mine = channels[_n(p, 3)!]!;
    for (final r in net.radios) {
      if (r == this || !r.connected) continue;
      for (final e in r.channels.entries) {
        if (e.value.name == mine.name && e.value.psk.join() == mine.psk.join()) {
          r._from(
            Pb()..bytes(
              2,
              (Pb()
                    ..fixed32(1, node)
                    ..varint(3, e.key)
                    ..bytes(
                      4,
                      (Pb()
                            ..varint(1, Mt.portPrivate)
                            ..bytes(2, payload))
                          .take(),
                    ))
                  .take(),
            ),
          );
        }
      }
    }
  }
}

/// Ein Stueck der Verbindungsschicht mit einem Rahmen der Art [kind].
Uint8List _chunk(int kind, int len) => Uint8List(len)
  ..[0] = 0x80
  ..[1] = 0x02
  ..[2] = (const {0, 1, 9, 14}.contains(kind) ? 0x20 : 0x10) | kind;

void main() {
  final have = File(_lib).existsSync();

  setUpAll(() async {
    if (have) await RustLib.init(externalLibrary: ExternalLibrary.open(_lib));
  });

  test('protobuf: paket hin und zurueck', () {
    final to = Mt.packet(to: Mt.broadcast, channel: 2, port: Mt.portPrivate, payload: [1, 2, 3], id: 0x12345678, hopLimit: 3);
    final f = pbRead(to);
    final p = pbRead(_b(f, 1)!);
    expect(_n(p, 2), 0xffffffff);
    expect(_n(p, 3), 2);
    expect(_n(p, 6), 0x12345678);
    expect(_n(p, 9), 3);
    // als FromRadio verpackt (Feld 2) wieder lesen
    final back = MtFrom.parse((Pb()..bytes(2, _b(f, 1)!)).take());
    expect(back, isA<MtPacket>());
    final mp = back as MtPacket;
    expect((mp.channel, mp.port), (2, Mt.portPrivate));
    expect(mp.payload, [1, 2, 3]);
    // grosse Zahlen und kaputte Daten
    expect(_n(pbRead((Pb()..varint(1, 300)).take()), 1), 300);
    expect(pbRead(Uint8List.fromList([0x0a, 0x09, 1])), isEmpty);
  });

  test('filter: nur kleine, wichtige rahmen, kein hello', () {
    expect(MeshtasticTransport.worthy(_chunk(MeshtasticTransport.kindSos, 60)), isTrue);
    expect(MeshtasticTransport.worthy(_chunk(MeshtasticTransport.kindSafe, 80)), isTrue);
    expect(MeshtasticTransport.worthy(_chunk(MeshtasticTransport.kindData, 120)), isTrue);
    expect(MeshtasticTransport.worthy(_chunk(MeshtasticTransport.kindData, 190)), isFalse, reason: 'zu lang');
    expect(MeshtasticTransport.worthy(_chunk(9, 120)), isFalse, reason: 'fragmente nicht');
    expect(MeshtasticTransport.worthy(_chunk(7, 40)), isFalse, reason: 'sync nicht');
    expect(MeshtasticTransport.worthy(_chunk(MeshtasticTransport.kindSos, 60)..[0] = 0x05), isFalse, reason: 'mehrteilig');
    expect(MeshtasticTransport.worthy(_chunk(MeshtasticTransport.kindSos, 60)..[1] = 0x01), isFalse, reason: 'hello');
    expect(MeshtasticTransport.worthy(_chunk(MeshtasticTransport.kindSos, 60)..[2] = 0x26), isFalse, reason: 'version');
    expect(MeshtasticTransport.worthy(_chunk(MeshtasticTransport.kindData, 60)..[2] = 0x10), isFalse, reason: 'altes format');
  });

  test('kanal-platz: vorhandener OffGrid-kanal, sonst erster freier', () {
    final e = Uint8List(0);
    expect(MeshtasticTransport.pickSlot({0: MtChannel(0, 1, '', e)}), 1);
    expect(MeshtasticTransport.pickSlot({0: MtChannel(0, 1, '', e), 1: MtChannel(1, 2, 'Familie', e)}), 2);
    expect(
      MeshtasticTransport.pickSlot({0: MtChannel(0, 1, '', e), 1: MtChannel(1, 2, 'Familie', e), 5: MtChannel(5, 2, 'OffGrid', e)}),
      5,
    );
    expect(MeshtasticTransport.pickSlot({for (var i = 0; i < 8; i++) i: MtChannel(i, i == 0 ? 1 : 2, 'x$i', e)}), isNull);
  });

  test('einrichten, sendebremse, sos immer', () async {
    var now = DateTime(2026, 12, 9, 12);
    final net = _MtNet();
    final r = net.radio('Meshtastic_ab12', used: {0: 'LongFast', 1: 'Familie'});
    final t = MeshtasticTransport(r, clock: () => now);
    final ev = <BleEvent>[];
    t.events.listen(ev.add);
    await t.start('og');
    await t.scan(true);
    await pumpEventQueue();
    expect(t.found.single.name, 'Meshtastic_ab12');
    await t.connect('mt:${t.found.single.id}');
    await pumpEventQueue();
    expect(t.state, MtState.ready);
    expect(t.slot, 2);
    expect(r.channels[2]!.name, 'OffGrid');
    expect(r.channels[2]!.psk, MeshtasticTransport.psk);
    expect(r.channels[1]!.name, 'Familie', reason: 'fremde kanaele bleiben');
    expect(ev.whereType<BleLinkUp>().single.link, MeshtasticTransport.link);

    final before = r.writes.length;
    for (var i = 0; i < 10; i++) {
      await t.send(MeshtasticTransport.link, _chunk(MeshtasticTransport.kindData, 50));
    }
    expect(r.writes.length - before, MeshtasticTransport.burst);
    expect(t.dropped, 10 - MeshtasticTransport.burst);
    await t.send(MeshtasticTransport.link, _chunk(MeshtasticTransport.kindSos, 50));
    expect(r.writes.length - before, MeshtasticTransport.burst + 1, reason: 'sos ohne bremse');
    now = now.add(MeshtasticTransport.refill);
    await t.send(MeshtasticTransport.link, _chunk(MeshtasticTransport.kindData, 50));
    expect(r.writes.length - before, MeshtasticTransport.burst + 2, reason: 'nach 30 s wieder eins');

    // zweites Verbinden: Kanal ist schon da, wird nicht neu geschrieben
    await t.disconnectDevice();
    await pumpEventQueue();
    expect(ev.last, isA<BleLinkDown>());
    final w = r.writes.length;
    await t.connect('dev1');
    await pumpEventQueue();
    expect(t.slot, 2);
    expect(r.writes.length - w, 1, reason: 'nur want_config');
    await t.dispose();
  });

  test('zwei handys nur ueber meshtastic: sos, sicherheit, nachricht', () async {
    var now = DateTime(2026, 12, 9, 12);
    DateTime clock() => now;
    final net = _MtNet();
    final kvA = MemStore(), kvB = MemStore(), skA = MemSecret(), skB = MemSecret();
    Future<void> go2(ChatStore a, ChatStore b, int ms, bool Function() done) async {
      for (var t = 0; t < ms && !done(); t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        a.tick(50);
        b.tick(50);
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    }

    // vorher getroffen (Bluetooth), Kontakte getauscht
    {
      final air = LoopbackAir();
      final a = await LiveBackend.open(ble: air.device(), kv: kvA, secret: skA, defaultName: 'anna', clock: clock);
      final b = await LiveBackend.open(ble: air.device(), kv: kvB, secret: skB, defaultName: 'ben', clock: clock);
      final ca = ChatStore(a, autoTick: false, clock: clock), cb = ChatStore(b, autoTick: false, clock: clock);
      air.announceAll();
      await go2(ca, cb, 3000, () => a.nearby.isNotEmpty && b.nearby.isNotEmpty);
      a.addContact(a.nearby.single.key);
      b.addContact(b.nearby.single.key);
      await a.dispose();
      await b.dispose();
    }

    // jetzt weit auseinander: jeder hat sein eigenes "Bluetooth", nur Meshtastic verbindet
    Future<LiveBackend> phone(String name, _FakeRadio r, KeyValueStore kv, SecretStore sk) => LiveBackend.open(
      ble: LoopbackAir().device(),
      mt: MeshtasticTransport(r, clock: clock),
      kv: kv,
      secret: sk,
      defaultName: name,
      clock: clock,
    );
    final anna = await phone('anna', net.radio('Meshtastic_aaaa'), kvA, skA);
    final ben = await phone('ben', net.radio('Meshtastic_bbbb', used: {0: 'LongFast', 1: 'Familie'}), kvB, skB);
    await anna.meshtasticConnect('dev1');
    await ben.meshtasticConnect('dev2');
    await pumpEventQueue();
    expect(anna.meshtastic!.slot, 1);
    expect(ben.meshtastic!.slot, 2);
    expect(anna.engine, contains('meshtastic'));
    expect(net.hello, 0, reason: 'hello bleibt beim handy');
    expect(anna.contacts.length, 2);
    final sa = ChatStore(anna, autoTick: false, clock: clock);
    final sb = ChatStore(ben, autoTick: false, clock: clock);
    Future<void> go(int ms, bool Function() done) async {
      for (var t = 0; t < ms && !done(); t += 50) {
        now = now.add(const Duration(milliseconds: 50));
        sa.tick(50);
        sb.tick(50);
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    }

    sa.send(1, 'bin am treffpunkt');
    await go(3000, () => sb.of(1).isNotEmpty);
    printOnFailure('anna: ${anna.log.join("\n")}\nben: ${ben.log.join("\n")}');
    expect(sb.of(1).single.text, 'bin am treffpunkt');

    anna.sendSos(52.52, 13.40, 20, 1);
    await go(3000, () => sb.sos.isNotEmpty);
    expect(sb.sos, isNotEmpty);

    anna.sendSafe(0, 2, 'anna');
    await go(3000, () => ben.safes.isNotEmpty);
    expect(ben.safes, isNotEmpty);

    expect(net.kinds.toSet().difference(MeshtasticTransport.allowed), isEmpty);
    expect(net.hello, 0);
    await anna.dispose();
    await ben.dispose();
  }, skip: have ? false : 'rust-bibliothek fehlt (cd rust && cargo build)');
}
