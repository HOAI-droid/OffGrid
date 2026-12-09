// Bluetooth im Browser (Web Bluetooth, Chrome/Edge): der Browser verbindet
// sich als Zentrale mit einem OffGrid-Handy oder einem OffGrid-LoRa-Modul in
// der Naehe. Werben kann ein Browser nicht; Browser untereinander gehen nicht.
//
// Die Logik hier ist reines Dart; den Zugriff auf `navigator.bluetooth` liefert
// [GattApi] (im Browser: web_ble_js.dart, in Tests ein Ersatz).
import 'dart:async';
import 'dart:typed_data';

import 'package:og_ble/og_ble.dart';

import 'no_radio.dart';

export 'web_ble_stub.dart' if (dart.library.js_interop) 'web_ble_js.dart' show browserGatt;

/// OffGrid-Dienst (wie auf den Handys und in der Firmware), klein geschrieben
/// wie Web Bluetooth es verlangt.
const offgridService = '4f470001-2c7a-4b8e-9f3d-6f6666677264';
const offgridRx = '4f470002-2c7a-4b8e-9f3d-6f6666677264';
const offgridTx = '4f470003-2c7a-4b8e-9f3d-6f6666677264';

/// Zugriff auf Web Bluetooth.
abstract class GattApi {
  /// Kennt der Browser Web Bluetooth ueberhaupt?
  bool get present;

  /// Ist ein Bluetooth-Adapter da und an?
  Future<bool> availability();

  /// Geraeteauswahl des Browsers (braucht einen Tipp des Nutzers);
  /// null, wenn abgebrochen.
  Future<GattLink?> request();
}

/// Ein gewaehltes Geraet.
abstract class GattLink {
  String get id;
  String get name;

  /// Verbinden, Dienst holen, Benachrichtigungen einschalten.
  Future<void> open(void Function(Uint8List data) onData);

  /// Ein Stueck schreiben (anfangs [WebBleTransport.writeChunk] Bytes, nach dem HELLO
  /// der Gegenseite bis zu deren Groesse).
  Future<void> write(Uint8List data);

  /// Wird gerufen, wenn die Verbindung abreisst.
  set onClosed(void Function() f);

  Future<void> close();
}

/// [BleTransport] fuer den Browser. Verbindungen entstehen nur ueber [pick].
class WebBleTransport implements PickTransport {
  WebBleTransport(this.api, {this.retryEvery = const Duration(seconds: 4), this.retries = 5});

  final GattApi api;
  final Duration retryEvery;
  final int retries;

  /// Web Bluetooth verraet die ausgehandelte Paketgroesse nicht. 20 Bytes passen
  /// immer (kleinste BLE-Groesse); die Gegenseite sendet in ihrer eigenen Groesse.
  /// Nennt sie im HELLO, wie gross wir schreiben duerfen, schreibt die Bruecke
  /// danach in dieser Groesse (PROTOKOLL 6.1.1).
  static const writeChunk = 20;

  final _ctl = StreamController<BleEvent>.broadcast();
  final _links = <int, GattLink>{};
  final _byId = <String, int>{};
  final _queue = <int, Future<void>>{};
  var _next = 1;
  var _state = BleState.unknown;
  var _closed = false;

  @override
  Stream<BleEvent> get events => _ctl.stream;

  @override
  bool get canPick => _state == BleState.on;

  @override
  Future<void> start(String name) async {
    _state = !api.present
        ? BleState.unsupported
        : await api.availability()
            ? BleState.on
            : BleState.off;
    _ctl.add(BleStateChanged(_state));
  }

  @override
  Future<void> pick() async {
    if (!api.present) return;
    final GattLink? g;
    try {
      g = await api.request();
    } catch (e) {
      _ctl.add(BleLog('web: auswahl fehlgeschlagen: $e'));
      return;
    }
    if (g == null) return;
    // schon verbunden: nichts zu tun
    if (_byId.containsKey(g.id)) return;
    await _open(g, _next++);
  }

  Future<bool> _open(GattLink g, int link) async {
    try {
      await g.open((d) {
        if (_links[link] == g) _ctl.add(BleData(link, d));
      });
    } catch (e) {
      _ctl.add(BleLog('web: ${g.name}: $e'));
      return false;
    }
    _links[link] = g;
    _byId[g.id] = link;
    g.onClosed = () => _lost(g, link);
    _ctl.add(BleLinkUp(link, writeChunk, device: g.id, central: true));
    return true;
  }

  /// Verbindung abgerissen: melden und ein paar Mal neu versuchen (das Geraet
  /// bleibt gewaehlt, eine neue Auswahl ist nicht noetig).
  void _lost(GattLink g, int link) {
    if (_links[link] != g) return;
    _links.remove(link);
    _queue.remove(link);
    _ctl.add(BleLinkDown(link));
    unawaited(_retry(g, link));
  }

  Future<void> _retry(GattLink g, int link) async {
    for (var i = 0; i < retries && !_closed; i++) {
      await Future<void>.delayed(retryEvery);
      if (_closed || _byId[g.id] != link) return;
      if (await _open(g, link)) return;
    }
    if (_byId[g.id] == link) _byId.remove(g.id);
  }

  @override
  Future<void> send(int link, Uint8List data) {
    final g = _links[link];
    if (g == null) return Future.value();
    // der Reihe nach: Web Bluetooth erlaubt nur eine Operation zur Zeit
    final prev = _queue[link] ?? Future.value();
    final next = prev.then((_) => g.write(data)).catchError((Object e) {
      _ctl.add(BleLog('web: schreiben: $e'));
    });
    _queue[link] = next;
    return next;
  }

  @override
  Future<void> disconnect(int link) async {
    final g = _links.remove(link);
    if (g == null) return;
    _byId.remove(g.id);
    _queue.remove(link);
    await g.close();
    _ctl.add(BleLinkDown(link));
  }

  @override
  Future<void> stop() async {
    _closed = true;
    for (final l in _links.keys.toList()) {
      await disconnect(l);
    }
  }

  // Werben und Suchen gibt es im Browser nicht.
  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false}) async {}

  @override
  Future<void> connect(String device) async {}
}
