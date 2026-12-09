import 'dart:async';
import 'dart:typed_data';

import 'package:og_ble/og_ble.dart';

/// Bluetooth-Ersatz, wo es keins gibt (Browser): meldet "nicht vorhanden",
/// baut keine Verbindungen auf. Der Kern laeuft trotzdem, Nachrichten warten.
class NoRadio implements BleTransport {
  final _ctl = StreamController<BleEvent>.broadcast();

  @override
  Stream<BleEvent> get events => _ctl.stream;

  @override
  Future<void> start(String name) async => _ctl.add(const BleStateChanged(BleState.unsupported));

  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false}) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> connect(String device) async {}

  @override
  Future<void> disconnect(int link) async {}

  @override
  Future<void> send(int link, Uint8List data) async {}
}

/// Transport, dessen Verbindungen der Nutzer selbst waehlt (Browser: Web
/// Bluetooth zeigt eine Geraeteauswahl, Werben und Suchen gibt es nicht).
abstract class PickTransport implements BleTransport {
  /// Bluetooth ist da und an: [pick] kann eine Auswahl zeigen.
  bool get canPick;

  /// Geraeteauswahl zeigen und das gewaehlte Geraet verbinden.
  Future<void> pick();
}
