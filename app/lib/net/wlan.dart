// WLAN von Handy zu Handy: TCP im selben Netz (Router oder Hotspot eines
// Handys). Sieht fuer den Rest der App aus wie Bluetooth ([BleTransport]):
// Geraete werden gefunden, Verbindungen gehen auf und zu, Stuecke fliessen.
// Ueber WLAN sind die Stuecke groesser (512 b statt ~180 b) und es gibt
// keinen Funk-Engpass, deshalb gehen Fotos, Sprache und Karten schneller.
//
// Auf der Leitung: je Stueck [u16 laenge][daten], big-endian.
// Browser (Gaeste ohne App, siehe share_server.dart) haengen per WebSocket
// an; dort ist jede binaere Nachricht genau ein Stueck.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:og_ble/og_ble.dart';

import 'meshtastic.dart';

/// Findet andere OffGrid-Handys im selben WLAN und macht sich selbst bekannt.
abstract class WlanDiscovery {
  /// [found] mit Werbe-Name, Adresse und Port des anderen Handys.
  Future<void> start(String name, int port, void Function(String name, String host, int port) found);
  Future<void> stop();
}

/// Suche im Speicher, fuer Tests: alle Teilnehmer derselben Instanz sehen sich.
class LocalDiscovery {
  final _all = <_LocalEntry>[];

  WlanDiscovery member() => _LocalMember(this);

  void _announce() {
    for (final a in _all) {
      for (final b in _all) {
        if (a != b) a.found(b.name, '127.0.0.1', b.port);
      }
    }
  }
}

class _LocalEntry {
  _LocalEntry(this.name, this.port, this.found);
  final String name;
  final int port;
  final void Function(String, String, int) found;
}

class _LocalMember implements WlanDiscovery {
  _LocalMember(this.hub);
  final LocalDiscovery hub;
  _LocalEntry? _me;

  @override
  Future<void> start(String name, int port, void Function(String, String, int) found) async {
    _me = _LocalEntry(name, port, found);
    hub._all.add(_me!);
    hub._announce();
  }

  @override
  Future<void> stop() async => hub._all.remove(_me);
}

class _Conn {
  _Conn(this.socket) : ws = null;
  _Conn.ws(WebSocket this.ws) : socket = null;
  final Socket? socket;
  final WebSocket? ws;
  final buf = BytesBuilder(copy: false);
  StreamSubscription<Object?>? sub;

  void add(Uint8List chunk) {
    if (ws != null) {
      ws!.add(chunk);
      return;
    }
    socket!.add(Uint8List(chunk.length + 2)
      ..[0] = chunk.length >> 8
      ..[1] = chunk.length & 0xff
      ..setRange(2, chunk.length + 2, chunk));
  }

  void close() {
    sub?.cancel();
    socket?.destroy();
    ws?.close();
  }
}

class WlanTransport implements BleTransport {
  WlanTransport({this.port = defaultPort, this.discovery, this.direct, this.loopback = false});

  /// Bevorzugter Port; ist er belegt, nimmt das System einen freien.
  static const defaultPort = 47474;

  /// WLAN-Verbindungen haben Nummern ab hier, Bluetooth darunter.
  static const linkBase = 0x10000;

  /// Bytes pro Stueck (Obergrenze der Verbindungsschicht im Kern).
  static const chunk = 512;

  static const prefix = 'wlan:';

  /// Geraete, die ueber WLAN ohne gemeinsames Netz gefunden wurden ([DirectWifi]).
  static const directPrefix = 'direct:';

  /// Geraetename von Browser-Gaesten (WebSocket), z. B. `guest:192.168.43.17`.
  static const guestPrefix = 'guest:';

  final int port;
  final WlanDiscovery? discovery;

  /// WLAN ohne gemeinsames Netz (Wi-Fi Aware/Direct, Multipeer), sonst null.
  final DirectWifi? direct;

  /// Weg von [direct] nach [start]: `aware`, `p2p`, `multipeer` oder `none`.
  String directMode = 'none';
  StreamSubscription<BleEvent>? _directSub;

  /// Nur 127.0.0.1 (Tests).
  final bool loopback;

  final _ctl = StreamController<BleEvent>.broadcast();
  final _links = <int, _Conn>{};
  ServerSocket? _server;
  int _next = linkBase;

  /// (Meshtastic liegt darueber, ab 0x40000000.)
  static bool isLink(int link) => link >= linkBase && link < 0x40000000;

  /// `host`, `host:port`, `[ipv6]:port` oder `ipv6` → (host, port).
  static (String, int) parseAddress(String s) {
    s = s.trim();
    if (s.startsWith('[')) {
      final e = s.indexOf(']');
      if (e > 0) {
        final rest = s.substring(e + 1);
        return (s.substring(1, e), rest.startsWith(':') ? int.tryParse(rest.substring(1)) ?? defaultPort : defaultPort);
      }
    }
    final parts = s.split(':');
    if (parts.length == 2) return (parts[0], int.tryParse(parts[1]) ?? defaultPort);
    return (s, defaultPort);
  }

  /// Port, auf dem dieses Handy annimmt (nach [start]).
  int? get boundPort => _server?.port;

  @override
  Stream<BleEvent> get events => _ctl.stream;

  void _log(String s) => _ctl.add(BleLog('wlan: $s'));

  /// Eigene Adressen im WLAN, z. B. `192.168.43.17:47474`.
  Future<List<String>> addresses() async {
    final p = boundPort;
    if (p == null) return const [];
    if (loopback) return ['127.0.0.1:$p'];
    try {
      final ifs = await NetworkInterface.list(type: InternetAddressType.IPv4);
      return [
        for (final i in ifs)
          for (final a in i.addresses)
            if (!a.isLoopback && !a.isLinkLocal) '${a.address}:$p',
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Meine Namen, der aktuelle zuletzt: mein alter Eintrag im WLAN bin auch ich.
  final _names = <String>[];
  Future<void> _renaming = Future.value();

  Future<void> _discover() async {
    try {
      await discovery?.start(_names.last, _server!.port, (n, h, p) {
        if (!_names.contains(n)) _ctl.add(BleFound('$prefix$h:$p', n, -40));
      });
    } catch (e) {
      _log('suche geht nicht ($e), nur von hand verbinden');
    }
  }

  /// Ab jetzt unter [name] bekannt machen (die Verbindungen bleiben).
  Future<void> rename(String name) => _renaming = _renaming.then((_) async {
        if (_server == null || name == _names.last) return;
        _names.add(name);
        if (_names.length > 4) _names.removeAt(0);
        try {
          await discovery?.stop();
        } catch (_) {}
        if (_server != null) await _discover();
      });

  /// Im WLAN gibt es keine eigene Werbung (die Verbindungen bleiben); nur der
  /// Direktweg wirbt und folgt der Betriebsart.
  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false}) async {
    if (direct == null || directMode == 'none') return;
    try {
      await direct!.advertise(name, lowPower: lowPower, hidden: hidden);
    } catch (e) {
      _log('direkt: $e');
    }
  }

  @override
  Future<void> start(String name) async {
    if (_server != null) return;
    _names.add(name);
    final host = loopback ? InternetAddress.loopbackIPv4 : InternetAddress.anyIPv4;
    try {
      _server = await ServerSocket.bind(host, port);
    } catch (_) {
      _server = await ServerSocket.bind(host, 0);
    }
    _server!.listen((s) => _attach(s, central: false), onError: (Object e) => _log('$e'));
    _log('nimmt an auf port ${_server!.port}');
    await _discover();
    final d = direct;
    if (d != null) {
      _directSub ??= d.events.where((e) => e is! BleFound || !_names.contains(e.name)).listen((e) => _ctl.add(switch (e) {
            BleFound(:final device, :final name, :final rssi) => BleFound('$directPrefix$device', name, rssi),
            _ => e,
          }));
      try {
        directMode = await d.start(name, _server!.port);
      } catch (e) {
        directMode = 'none';
        _log('direkt geht nicht ($e)');
      }
    }
  }

  @override
  Future<void> stop() async {
    await discovery?.stop();
    if (directMode != 'none') {
      try {
        await direct?.stop();
      } catch (_) {}
      directMode = 'none';
    }
    await _directSub?.cancel();
    _directSub = null;
    await _server?.close();
    _server = null;
    for (final l in _links.keys.toList()) {
      _drop(l);
    }
  }

  /// [device]: `wlan:host:port` oder `host:port` oder nur `host`, oder
  /// `direct:...` (erst den Direktweg aufbauen, dann TCP ueber ihn).
  @override
  Future<void> connect(String device) async {
    if (device.startsWith(directPrefix)) {
      final dw = direct;
      if (dw == null) throw StateError('kein direktweg');
      final String addr;
      try {
        addr = await dw.connect(device.substring(directPrefix.length));
      } catch (e) {
        _log('direkt: keine verbindung zu $device');
        rethrow;
      }
      final (h, p) = parseAddress(addr);
      try {
        final s = await Socket.connect(h, p, timeout: const Duration(seconds: 15));
        _attach(s, central: true, device: device);
      } catch (e) {
        _log('direkt: keine verbindung zu $device ($h:$p)');
        throw StateError('keine verbindung zu $device');
      }
      return;
    }
    final d = device.startsWith(prefix) ? device.substring(prefix.length) : device;
    final (h, p) = parseAddress(d);
    try {
      final s = await Socket.connect(h, p, timeout: const Duration(seconds: 5));
      _attach(s, central: true, device: '$prefix$h:$p');
    } catch (e) {
      _log('keine verbindung zu $h:$p');
      throw StateError('keine verbindung zu $h:$p');
    }
  }

  void _attach(Socket s, {required bool central, String? device}) {
    final link = _next++;
    final c = _Conn(s);
    _links[link] = c;
    try {
      s.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}
    c.sub = s.listen((d) => _read(link, c, d), onDone: () => _drop(link), onError: (_) => _drop(link), cancelOnError: true);
    _ctl.add(BleLinkUp(link, chunk, device: device ?? '$prefix${s.remoteAddress.address}', central: central));
  }

  /// Browser-Gast ueber WebSocket (vom [ShareServer]). Gibt die Verbindungsnummer zurueck.
  int attachWebSocket(WebSocket ws, {String from = 'browser'}) {
    final link = _next++;
    final c = _Conn.ws(ws);
    _links[link] = c;
    c.sub = ws.listen((m) {
      if (m is List<int> && m.isNotEmpty && m.length <= chunk) {
        _ctl.add(BleData(link, Uint8List.fromList(m)));
      } else {
        _log('kaputtes stueck auf $link');
        _drop(link);
      }
    }, onDone: () => _drop(link), onError: (_) => _drop(link), cancelOnError: true);
    _ctl.add(BleLinkUp(link, chunk, device: '$guestPrefix$from', central: false));
    _log('browser-gast verbunden ($from)');
    return link;
  }

  void _read(int link, _Conn c, Uint8List d) {
    c.buf.add(d);
    var b = c.buf.takeBytes();
    var o = 0;
    while (b.length - o >= 2) {
      final n = b[o] << 8 | b[o + 1];
      if (n == 0 || n > chunk) {
        _log('kaputtes stueck auf $link');
        _drop(link);
        return;
      }
      if (b.length - o - 2 < n) break;
      _ctl.add(BleData(link, Uint8List.fromList(b.sublist(o + 2, o + 2 + n))));
      o += 2 + n;
    }
    if (o < b.length) c.buf.add(b.sublist(o));
  }

  void _drop(int link) {
    final c = _links.remove(link);
    if (c == null) return;
    c.close();
    _ctl.add(BleLinkDown(link));
  }

  @override
  Future<void> disconnect(int link) async => _drop(link);

  @override
  Future<void> send(int link, Uint8List data) async {
    final c = _links[link];
    if (c == null || data.isEmpty || data.length > chunk) return;
    try {
      c.add(data);
    } catch (_) {
      _drop(link);
    }
  }
}

/// Bluetooth, WLAN und (wenn gekoppelt) Meshtastic zusammen: Ereignisse aller,
/// Senden je nach Verbindung.
class MultiTransport implements BleTransport {
  MultiTransport(this.ble, this.wlan, {this.mt}) {
    _subs = [
      ble.events.listen(_ctl.add),
      // Der Bluetooth-Zustand gilt fuer die App; WLAN meldet keinen eigenen.
      if (wlan != null) wlan!.events.where((e) => e is! BleStateChanged).listen(_ctl.add),
      if (mt != null) mt!.events.listen(_ctl.add),
    ];
  }

  final BleTransport ble;
  final WlanTransport? wlan;
  final MeshtasticTransport? mt;
  final _ctl = StreamController<BleEvent>.broadcast();
  late final List<StreamSubscription<BleEvent>> _subs;

  @override
  Stream<BleEvent> get events => _ctl.stream;

  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false}) async {
    await wlan?.advertise(name, lowPower: lowPower, hidden: hidden, fast: fast, balanced: balanced);
    await ble.advertise(name, lowPower: lowPower, hidden: hidden, fast: fast, balanced: balanced);
  }

  @override
  Future<void> start(String name) async {
    try {
      await wlan?.start(name);
    } catch (e) {
      _ctl.add(BleLog('wlan: aus ($e)'));
    }
    await mt?.start(name);
    await ble.start(name);
  }

  @override
  Future<void> stop() async {
    await wlan?.stop();
    await mt?.stop();
    await ble.stop();
  }

  @override
  Future<void> connect(String device) async {
    final w = wlan, m = mt;
    if (m != null && device.startsWith('mt:')) return m.connect(device);
    if (w != null && (device.startsWith(WlanTransport.prefix) || device.startsWith(WlanTransport.directPrefix))) {
      return w.connect(device);
    }
    return ble.connect(device);
  }

  BleTransport _of(int link) => MeshtasticTransport.isLink(link) && mt != null
      ? mt!
      : WlanTransport.isLink(link) && wlan != null
          ? wlan!
          : ble;

  @override
  Future<void> disconnect(int link) => _of(link).disconnect(link);

  @override
  Future<void> send(int link, Uint8List data) => _of(link).send(link, data);

  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
  }
}
