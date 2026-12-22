// Meshtastic als zusaetzlicher Weg (PROTOKOLL.md 6.3.2): das Handy koppelt sich
// per Bluetooth mit einem Meshtastic-Funkgeraet und schickt ausgewaehlte
// OffGrid-Rahmen (SOS, "ich bin in Sicherheit", Suche, kurze Nachrichten,
// Quittungen) als Meshtastic-Pakete in einem eigenen Kanal "OffGrid".
//
// Fuer den Rest der App ist das eine Verbindung wie Bluetooth (BleTransport)
// mit genau einem Link. Jedes Stueck der Verbindungsschicht ist genau ein
// Meshtastic-Paket (PRIVATE_APP, Port 256). Der Kanal hat einen festen
// Schluessel; die Inhalte sind ohnehin Ende-zu-Ende verschluesselt bzw.
// signiert (og-core). Meshtastic-Knoten ohne diesen Kanal leiten die Pakete
// trotzdem weiter (Standard: alles weiterleiten), koennen sie aber nicht lesen.
//
// Damit das fremde Netz nicht leidet: nur kleine, wichtige Rahmen, eine
// Sendebremse (SOS ausgenommen) und hoechstens 3 Spruenge (SOS 5).
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:og_ble/og_ble.dart';

/// Kleinster Protobuf-Baukasten: nur was die Meshtastic-Schnittstelle braucht.
class Pb {
  final _b = BytesBuilder();

  void _varint(int v) {
    var x = v;
    while (x >= 0x80 || x < 0) {
      _b.addByte((x & 0x7f) | 0x80);
      x = x >>> 7;
    }
    _b.addByte(x);
  }

  void varint(int field, int v) {
    _varint(field << 3);
    _varint(v);
  }

  void fixed32(int field, int v) {
    _varint(field << 3 | 5);
    _b.add([v & 0xff, v >> 8 & 0xff, v >> 16 & 0xff, v >> 24 & 0xff]);
  }

  void bytes(int field, List<int> v) {
    _varint(field << 3 | 2);
    _varint(v.length);
    _b.add(v);
  }

  void string(int field, String s) => bytes(field, s.codeUnits);

  Uint8List take() => _b.takeBytes();
}

/// Ein Feld einer Protobuf-Nachricht: Zahl (varint/fixed) oder Bytes.
typedef PbField = ({int field, int? n, Uint8List? b});

/// Liest alle Felder; bei kaputten Daten eine leere Liste.
List<PbField> pbRead(Uint8List d) {
  final out = <PbField>[];
  var o = 0;
  int? v() {
    var r = 0, s = 0;
    while (o < d.length) {
      final c = d[o++];
      if (s < 63) r |= (c & 0x7f) << s;
      if (c & 0x80 == 0) return r;
      s += 7;
      if (s > 70) return null;
    }
    return null;
  }

  while (o < d.length) {
    final t = v();
    if (t == null) return const [];
    final f = t >> 3;
    switch (t & 7) {
      case 0:
        final n = v();
        if (n == null) return const [];
        out.add((field: f, n: n, b: null));
      case 1:
        if (o + 8 > d.length) return const [];
        o += 8;
      case 2:
        final n = v();
        if (n == null || n < 0 || o + n > d.length) return const [];
        out.add((field: f, n: null, b: Uint8List.sublistView(d, o, o + n)));
        o += n;
      case 5:
        if (o + 4 > d.length) return const [];
        out.add((field: f, n: d[o] | d[o + 1] << 8 | d[o + 2] << 16 | d[o + 3] << 24, b: null));
        o += 4;
      default:
        return const [];
    }
  }
  return out;
}

/// Meshtastic-Nachrichten (Feldnummern aus meshtastic/protobufs).
abstract final class Mt {
  static const broadcast = 0xffffffff;
  static const portText = 1, portAdmin = 6, portPrivate = 256;
  static const roleDisabled = 0, roleSecondary = 2;
  static const prioHigh = 100;

  static Uint8List wantConfig(int id) => (Pb()..varint(3, id)).take();

  static Uint8List packet({
    required int to,
    required int channel,
    required int port,
    required List<int> payload,
    required int id,
    int hopLimit = 3,
    bool wantResponse = false,
    int priority = 0,
  }) {
    final data = Pb()
      ..varint(1, port)
      ..bytes(2, payload);
    if (wantResponse) data.varint(3, 1);
    final p = Pb()
      ..fixed32(2, to)
      ..varint(3, channel)
      ..bytes(4, data.take())
      ..fixed32(6, id)
      ..varint(9, hopLimit);
    if (priority > 0) p.varint(11, priority);
    return (Pb()..bytes(1, p.take())).take();
  }

  /// AdminMessage.set_channel (Feld 33) als Paket an das eigene Geraet.
  static Uint8List setChannel(
      {required int myNode, required int index, required String name, required List<int> psk, required int id}) {
    final settings = Pb()
      ..bytes(2, psk)
      ..string(3, name);
    final ch = Pb()
      ..varint(1, index)
      ..bytes(2, settings.take())
      ..varint(3, roleSecondary);
    final admin = (Pb()..bytes(33, ch.take())).take();
    return packet(to: myNode, channel: 0, port: portAdmin, payload: admin, id: id, hopLimit: 0, wantResponse: true);
  }
}

/// Ein Kanal-Platz des Geraets, wie er bei der Einrichtung gemeldet wird.
class MtChannel {
  const MtChannel(this.index, this.role, this.name, this.psk);
  final int index, role;
  final String name;
  final Uint8List psk;
}

/// Was vom Geraet kam (nur die Teile, die wir brauchen).
sealed class MtFrom {
  const MtFrom();

  static MtFrom? parse(Uint8List d) {
    for (final f in pbRead(d)) {
      switch (f.field) {
        case 2 when f.b != null:
          return _packet(f.b!);
        case 3 when f.b != null:
          for (final g in pbRead(f.b!)) {
            if (g.field == 1 && g.n != null) return MtMyInfo(g.n! & 0xffffffff);
          }
        case 7 when f.n != null:
          return MtConfigDone(f.n!);
        case 10 when f.b != null:
          var index = 0, role = 0;
          var name = '';
          var psk = Uint8List(0);
          for (final g in pbRead(f.b!)) {
            if (g.field == 1 && g.n != null) index = g.n!;
            if (g.field == 3 && g.n != null) role = g.n!;
            if (g.field == 2 && g.b != null) {
              for (final s in pbRead(g.b!)) {
                if (s.field == 2 && s.b != null) psk = Uint8List.fromList(s.b!);
                if (s.field == 3 && s.b != null) name = String.fromCharCodes(s.b!);
              }
            }
          }
          return MtChannelInfo(MtChannel(index, role, name, psk));
        case 8:
          return const MtRebooted();
      }
    }
    return null;
  }

  static MtFrom? _packet(Uint8List b) {
    var from = 0, channel = 0, port = 0;
    Uint8List? payload;
    for (final g in pbRead(b)) {
      if (g.field == 1 && g.n != null) from = g.n! & 0xffffffff;
      if (g.field == 3 && g.n != null) channel = g.n!;
      if (g.field == 4 && g.b != null) {
        for (final d in pbRead(g.b!)) {
          if (d.field == 1 && d.n != null) port = d.n!;
          if (d.field == 2 && d.b != null) payload = Uint8List.fromList(d.b!);
        }
      }
    }
    if (payload == null) return null;
    return MtPacket(from, channel, port, payload);
  }
}

class MtMyInfo extends MtFrom {
  const MtMyInfo(this.node);
  final int node;
}

class MtConfigDone extends MtFrom {
  const MtConfigDone(this.id);
  final int id;
}

class MtChannelInfo extends MtFrom {
  const MtChannelInfo(this.channel);
  final MtChannel channel;
}

class MtRebooted extends MtFrom {
  const MtRebooted();
}

class MtPacket extends MtFrom {
  const MtPacket(this.from, this.channel, this.port, this.payload);
  final int from, channel, port;
  final Uint8List payload;
}

enum MtState { off, connecting, config, ready, noSlot }

/// Ein gefundenes Meshtastic-Geraet.
class MtDevice {
  const MtDevice(this.id, this.name, this.rssi);
  final String id, name;
  final int rssi;
}

class MeshtasticTransport implements BleTransport {
  MeshtasticTransport(this.radio, {DateTime Function()? clock, math.Random? rnd})
      : _clock = clock ?? DateTime.now,
        _rnd = rnd ?? math.Random.secure();

  final MeshtasticRadio radio;
  final DateTime Function() _clock;
  final math.Random _rnd;

  /// Die eine Verbindungsnummer dieses Wegs (WLAN liegt darunter).
  static const link = 0x40000000;
  static bool isLink(int l) => l >= link;

  /// Bytes pro Stueck: ein ganzer Rahmen (<= 200 B) passt in ein Paket.
  static const chunk = 232;
  static const channelName = 'OffGrid';

  /// Fester Kanal-Schluessel (sha256 von "OffGrid mesh ogp1 meshtastic channel").
  static final psk = Uint8List.fromList(const [
    0x54, 0x06, 0xd5, 0xf5, 0x57, 0xad, 0xe9, 0x95, 0x3f, 0x0a, 0x32, 0xc2, 0x00, 0x11, 0xa2, 0xaf, //
    0xc0, 0x1c, 0x46, 0xae, 0x03, 0x69, 0xd4, 0x96, 0x63, 0x03, 0xe0, 0xb5, 0x76, 0xb4, 0xb3, 0x8b,
  ]);

  // Rahmenarten (og-core wire.rs), die ueber Meshtastic duerfen.
  static const kindData = 0, kindAck = 1, kindSos = 6, kindSafe = 10, kindSeek = 11, kindFound = 12, kindSosHelp = 15;
  static const _kindsV2 = {kindData, kindAck, 9 /* Stueck */, 14 /* Stimme */};
  static const allowed = {kindData, kindAck, kindSos, kindSafe, kindSeek, kindFound, kindSosHelp};

  /// Nachrichten nur, wenn kurz (Rahmen in Bytes).
  static const maxData = 160;

  /// Sendebremse: hoechstens [burst] Pakete am Stueck, dann eins pro [refill].
  static const burst = 5;
  static const refill = Duration(seconds: 30);
  static const hops = 3, hopsSos = 5;

  final _ctl = StreamController<BleEvent>.broadcast();
  final _changes = StreamController<void>.broadcast();
  StreamSubscription<BleEvent>? _sub;

  MtState state = MtState.off;
  String? device, deviceName;
  int? slot;
  int myNode = 0;
  int sent = 0, received = 0, dropped = 0;
  final _found = <String, MtDevice>{};
  final _channels = <int, MtChannel>{};
  int _cfgId = 0;
  bool scanning = false;
  bool _wanted = false;
  Timer? _retry;
  double _tokens = burst.toDouble();
  DateTime? _tokenAt;

  /// Wenn sich Zustand oder Fundliste aendern.
  Stream<void> get changes => _changes.stream;

  List<MtDevice> get found => _found.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi));

  @override
  Stream<BleEvent> get events => _ctl.stream;

  void _log(String s) => _ctl.add(BleLog('meshtastic: $s'));
  void _changed() => _changes.add(null);

  /// Erlaubt? Gibt die Rahmenart zurueck, sonst null. [c] ist ein Stueck der
  /// Verbindungsschicht ([kopf][typ][rahmen]).
  static int? kindOf(Uint8List c) {
    if (c.length < 12 || c.length > chunk) return null;
    if (c[0] & 0x80 == 0) return null; // nur Pakete aus genau einem Stueck
    if (c[1] != 0x02) return null; // nur Rahmen, kein HELLO
    // Version je Art (og-core wire::Kind::version): Nachrichten, Quittungen und Stimmen 2, der Rest 1
    final k = c[2] & 0x0f;
    return c[2] >> 4 == (_kindsV2.contains(k) ? 2 : 1) ? k : null;
  }

  /// Darf dieses Stueck raus? (Art, Groesse)
  static bool worthy(Uint8List c) {
    final k = kindOf(c);
    if (k == null || !allowed.contains(k)) return false;
    // Hilfe zum Notruf: nur "ich komme"; "gehoert" braucht den Rueckweg, den
    // Meshtastic nicht kennt, und wuerde dort alle erreichen
    if (k == kindSosHelp) return c.length > 12 && c[12] == 1;
    return k != kindData || c.length - 2 <= maxData;
  }

  bool _take(int kind) {
    if (kind == kindSos) return true;
    final now = _clock();
    final t = _tokenAt;
    if (t != null) {
      _tokens = math.min(burst.toDouble(), _tokens + now.difference(t).inMilliseconds / refill.inMilliseconds);
    }
    _tokenAt = now;
    if (_tokens < 1) return false;
    _tokens -= 1;
    return true;
  }

  @override
  Future<void> start(String name) async {
    _sub ??= radio.events.listen(_on);
  }

  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false}) async {}

  @override
  Future<void> stop() async {
    await disconnectDevice();
    await scan(false);
    await _sub?.cancel();
    _sub = null;
  }

  Future<void> scan(bool on) async {
    if (on) _found.clear();
    scanning = on;
    _changed();
    try {
      await radio.scan(on);
    } catch (e) {
      scanning = false;
      _log('suche geht nicht ($e)');
      _changed();
    }
  }

  /// Mit einem Geraet koppeln (aus [found], `mt:` davor ist erlaubt).
  @override
  Future<void> connect(String dev) async {
    final d = dev.startsWith('mt:') ? dev.substring(3) : dev;
    if (state != MtState.off && device == d) return;
    if (state != MtState.off) await disconnectDevice();
    if (scanning) await scan(false);
    device = d;
    deviceName = _found[d]?.name ?? deviceName;
    _wanted = true;
    state = MtState.connecting;
    _changed();
    _log('verbinde $d');
    try {
      await radio.connect(d);
    } catch (e) {
      _log('keine verbindung ($e)');
      _down();
    }
  }

  Future<void> disconnectDevice() async {
    _wanted = false;
    _retry?.cancel();
    if (state == MtState.off) return;
    try {
      await radio.disconnect();
    } catch (_) {}
    _down();
  }

  @override
  Future<void> disconnect(int l) => disconnectDevice();

  void _down() {
    final wasUp = state == MtState.ready;
    state = MtState.off;
    slot = null;
    _channels.clear();
    if (wasUp) _ctl.add(const BleLinkDown(link));
    _changed();
    if (_wanted && device != null) {
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 15), () {
        if (_wanted && state == MtState.off && device != null) {
          final d = device!;
          device = null;
          connect(d);
        }
      });
    }
  }

  Future<void> _write(Uint8List d) async {
    try {
      await radio.write(d);
    } catch (e) {
      _log('schreiben geht nicht ($e)');
    }
  }

  int _id() => 1 + _rnd.nextInt(0x7ffffffe);

  void _on(BleEvent e) {
    switch (e) {
      case BleFound(:final device, :final name, :final rssi):
        _found[device] = MtDevice(device, name ?? device, rssi);
        _changed();
      case BleLinkUp():
        state = MtState.config;
        _channels.clear();
        _cfgId = _id();
        _changed();
        _write(Mt.wantConfig(_cfgId));
      case BleLinkDown():
        _log('getrennt');
        _down();
      case BleData(:final data):
        _from(data);
      case BleLog():
        _ctl.add(e);
      case BleStateChanged() || BleRssi():
        break;
    }
  }

  void _from(Uint8List d) {
    switch (MtFrom.parse(d)) {
      case MtMyInfo(:final node):
        myNode = node;
      case MtChannelInfo(:final channel):
        _channels[channel.index] = channel;
      case MtConfigDone(:final id) when id == _cfgId && state == MtState.config:
        _setup();
      case MtRebooted():
        _log('geraet startet neu');
      case MtPacket(:final channel, :final port, :final payload)
          when state == MtState.ready && port == Mt.portPrivate && channel == slot:
        // nur eigene Rahmen, genau ein Stueck, Version 1
        if (kindOf(payload) == null) return;
        received++;
        _ctl.add(BleData(link, payload));
      default:
        break;
    }
  }

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Freien Platz bzw. vorhandenen OffGrid-Kanal waehlen und einrichten.
  static int? pickSlot(Map<int, MtChannel> ch) {
    for (final c in ch.values) {
      if (c.index > 0 && c.role != Mt.roleDisabled && c.name == channelName) return c.index;
    }
    for (var i = 1; i < 8; i++) {
      final c = ch[i];
      if (c == null || c.role == Mt.roleDisabled) return i;
    }
    return null;
  }

  void _setup() {
    final s = pickSlot(_channels);
    if (s == null) {
      state = MtState.noSlot;
      _log('kein freier kanal-platz (alle 8 belegt)');
      _changed();
      return;
    }
    final c = _channels[s];
    if (c == null || c.name != channelName || !_same(c.psk, psk) || c.role == Mt.roleDisabled) {
      _write(Mt.setChannel(myNode: myNode, index: s, name: channelName, psk: psk, id: _id()));
      _log('kanal $channelName auf platz $s eingerichtet');
    }
    slot = s;
    state = MtState.ready;
    _log('bereit (kanal $s)');
    _changed();
    _ctl.add(BleLinkUp(link, chunk, device: 'mt:$device', central: true));
  }

  @override
  Future<void> send(int l, Uint8List data) async {
    if (state != MtState.ready || slot == null) return;
    if (!worthy(data)) return;
    final k = kindOf(data)!;
    if (!_take(k)) {
      dropped++;
      return;
    }
    sent++;
    await _write(Mt.packet(
      to: Mt.broadcast,
      channel: slot!,
      port: Mt.portPrivate,
      payload: data,
      id: _id(),
      hopLimit: k == kindSos ? hopsSos : hops,
      priority: k == kindSos ? Mt.prioHigh : 0,
    ));
  }

  Future<void> dispose() async {
    _retry?.cancel();
    await stop();
    await _ctl.close();
    await _changes.close();
  }
}
