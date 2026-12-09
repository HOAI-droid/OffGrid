// Anbindung an `navigator.bluetooth` (Web Bluetooth). package:web bringt dafuer
// keine Typen mit, daher die schmalen Erweiterungstypen hier.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'web_ble.dart';

/// Web Bluetooth des Browsers (auch wenn er es nicht kann: [GattApi.present]).
GattApi? browserGatt() => _JsGatt();

extension type _Bluetooth._(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> getAvailability();
  external JSPromise<_Device> requestDevice(JSObject options);
}

extension type _Device._(JSObject _) implements web.EventTarget {
  external String get id;
  external String? get name;
  external _Server? get gatt;
}

extension type _Server._(JSObject _) implements JSObject {
  external bool get connected;
  external JSPromise<_Server> connect();
  external void disconnect();
  external JSPromise<_Service> getPrimaryService(JSString uuid);
}

extension type _Service._(JSObject _) implements JSObject {
  external JSPromise<_Char> getCharacteristic(JSString uuid);
}

extension type _Char._(JSObject _) implements web.EventTarget {
  external JSPromise<_Char> startNotifications();
  external JSDataView? get value;
  external JSPromise<JSAny?> writeValueWithoutResponse(JSUint8Array data);
  external JSPromise<JSAny?> writeValue(JSUint8Array data);
}

class _JsGatt implements GattApi {
  _Bluetooth? get _bt => web.window.navigator.getProperty<JSObject?>('bluetooth'.toJS) as _Bluetooth?;

  @override
  bool get present => _bt != null;

  @override
  Future<bool> availability() async {
    final bt = _bt;
    if (bt == null) return false;
    try {
      return (await bt.getAvailability().toDart).toDart;
    } catch (_) {
      // aeltere Browser kennen getAvailability nicht: einfach versuchen lassen
      return true;
    }
  }

  @override
  Future<GattLink?> request() async {
    final bt = _bt;
    if (bt == null) return null;
    final opts = {
      'filters': [
        {
          'services': [offgridService],
        },
      ],
    }.jsify() as JSObject;
    try {
      return _JsLink(await bt.requestDevice(opts).toDart);
    } on Object catch (e) {
      // Auswahl abgebrochen
      if ('$e'.contains('NotFoundError')) return null;
      rethrow;
    }
  }
}

class _JsLink implements GattLink {
  _JsLink(this.d) {
    d.addEventListener('gattserverdisconnected', ((web.Event _) => _onClosed?.call()).toJS);
  }

  final _Device d;
  _Char? _rx;
  void Function()? _onClosed;
  bool _noResponse = true;

  @override
  String get id => d.id;

  @override
  String get name => d.name ?? 'offgrid';

  @override
  set onClosed(void Function() f) => _onClosed = f;

  @override
  Future<void> open(void Function(Uint8List data) onData) async {
    final g = d.gatt;
    if (g == null) throw StateError('kein gatt');
    final s = await g.connect().toDart;
    final svc = await s.getPrimaryService(offgridService.toJS).toDart;
    final tx = await svc.getCharacteristic(offgridTx.toJS).toDart;
    _rx = await svc.getCharacteristic(offgridRx.toJS).toDart;
    _noResponse = _rx!.has('writeValueWithoutResponse');
    tx.addEventListener(
      'characteristicvaluechanged',
      ((web.Event _) {
        final v = tx.value;
        if (v == null) return;
        final b = v.toDart;
        onData(Uint8List.fromList(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes)));
      }).toJS,
    );
    // erst Benachrichtigungen an: die Gegenseite legt die Verbindung erst dann an
    await tx.startNotifications().toDart;
  }

  @override
  Future<void> write(Uint8List data) async {
    final rx = _rx;
    if (rx == null) return;
    if (_noResponse) {
      await rx.writeValueWithoutResponse(data.toJS).toDart;
    } else {
      await rx.writeValue(data.toJS).toDart;
    }
  }

  @override
  Future<void> close() async {
    final g = d.gatt;
    if (g != null && g.connected) g.disconnect();
  }
}
