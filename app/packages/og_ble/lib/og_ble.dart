/// BLE-Transport fuer OffGrid (PROTOKOLL.md, Abschnitt 6.1).
///
/// Jedes Handy ist gleichzeitig Central (sucht, verbindet) und Peripheral
/// (wirbt, nimmt Verbindungen an). Das Plugin bewegt nur Bytes; Zerlegen,
/// HELLO und Mesh macht der Rust-Kern.
///
/// GATT-Dienst `OG`:
///   * RX  – Central schreibt (ohne Antwort) Stuecke an das Peripheral
///   * TX  – Peripheral sendet Stuecke per Notification an den Central
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// UUIDs des OffGrid-Dienstes ("4F47" = "OG").
class OgUuids {
  static const service = '4F470001-2C7A-4B8E-9F3D-6F6666677264';
  static const rx = '4F470002-2C7A-4B8E-9F3D-6F6666677264';
  static const tx = '4F470003-2C7A-4B8E-9F3D-6F6666677264';
}

/// Zustand des Bluetooth-Adapters.
enum BleState { unknown, on, off, unauthorized, unsupported }

sealed class BleEvent {
  const BleEvent();
}

class BleStateChanged extends BleEvent {
  const BleStateChanged(this.state);
  final BleState state;
}

/// Ein OffGrid-Geraet wirbt in der Naehe.
class BleFound extends BleEvent {
  const BleFound(this.device, this.name, this.rssi);
  /// Geraete-Kennung der Plattform (iOS: UUID, Android: Adresse).
  final String device;
  /// Werbe-Name, z. B. `og9b6e01` (kann im iOS-Hintergrund fehlen).
  final String? name;
  final int rssi;
}

/// Verbindung steht, Daten koennen fliessen.
class BleLinkUp extends BleEvent {
  const BleLinkUp(this.link, this.chunk, {this.device, this.central = false});
  final int link;
  /// Nutzbare Bytes pro Schreibvorgang.
  final int chunk;
  final String? device;
  /// true: ich habe verbunden (Central), false: der andere hat sich verbunden.
  final bool central;
}

class BleLinkDown extends BleEvent {
  const BleLinkDown(this.link);
  final int link;
}

class BleData extends BleEvent {
  const BleData(this.link, this.data);
  final int link;
  final Uint8List data;
}

class BleRssi extends BleEvent {
  const BleRssi(this.link, this.rssi);
  final int link;
  final int rssi;
}

class BleLog extends BleEvent {
  const BleLog(this.text);
  final String text;
}

BleEvent? parseEvent(Object? raw) {
  if (raw is! Map) return null;
  final m = raw.cast<Object?, Object?>();
  int i(String k) => (m[k] as num?)?.toInt() ?? 0;
  switch (m['e']) {
    case 'state':
      return BleStateChanged(BleState.values.firstWhere((s) => s.name == m['state'], orElse: () => BleState.unknown));
    case 'found':
      return BleFound(m['device'] as String, m['name'] as String?, i('rssi'));
    case 'up':
      return BleLinkUp(i('link'), i('chunk'), device: m['device'] as String?, central: m['central'] == true);
    case 'down':
      return BleLinkDown(i('link'));
    case 'data':
      return BleData(i('link'), m['data'] as Uint8List);
    case 'rssi':
      return BleRssi(i('link'), i('rssi'));
    case 'log':
      return BleLog('${m['text']}');
  }
  return null;
}

/// Schnittstelle, damit die App in Tests einen Ersatz benutzen kann.
abstract class BleTransport {
  Stream<BleEvent> get events;
  /// Werben (mit [name]) und suchen starten.
  Future<void> start(String name);

  /// Werbe-Namen und Betriebsart wechseln, bestehende Verbindungen bleiben:
  /// * [lowPower]: seltener werben und suchen (Verschuettet-Modus),
  /// * [hidden]: gar nicht werben, nur suchen (Schutzmodus),
  /// * [fast]: Funde ohne Drosselung melden (Suchmodus fuer Retter),
  /// * [balanced]: mittlere Stufe (App im Hintergrund); sonst schnell.
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false});
  Future<void> stop();
  Future<void> connect(String device);
  Future<void> disconnect(int link);
  /// Ein Stueck senden (hoechstens `chunk` Bytes). Das Plugin puffert, wenn noetig.
  Future<void> send(int link, Uint8List data);
}

/// Echte Umsetzung ueber CoreBluetooth (iOS) bzw. android.bluetooth.
class OgBle implements BleTransport {
  static const _m = MethodChannel('offgrid/ble');
  static const _e = EventChannel('offgrid/ble/events');

  Stream<BleEvent>? _events;

  @override
  Stream<BleEvent> get events =>
      _events ??= _e.receiveBroadcastStream().map(parseEvent).where((e) => e != null).cast<BleEvent>();

  @override
  Future<void> start(String name) => _m.invokeMethod('start', {'name': name});

  /// Einstellungen oeffnen: [bluetooth] = Bluetooth einschalten (Android fragt
  /// direkt), sonst die App-Einstellungen (Berechtigungen). Fehler werden geschluckt.
  static Future<void> openSettings({required bool bluetooth}) async {
    try {
      await _m.invokeMethod('openSettings', {'bluetooth': bluetooth});
    } catch (_) {}
  }

  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false}) =>
      _m.invokeMethod('advertise', {'name': name, 'lowPower': lowPower, 'hidden': hidden, 'fast': fast, 'balanced': balanced});

  @override
  Future<void> stop() => _m.invokeMethod('stop');

  @override
  Future<void> connect(String device) => _m.invokeMethod('connect', {'device': device});

  @override
  Future<void> disconnect(int link) => _m.invokeMethod('disconnect', {'link': link});

  @override
  Future<void> send(int link, Uint8List data) => _m.invokeMethod('send', {'link': link, 'data': data});
}

/// Im Hintergrund weiterfunken (Android: Vordergrund-Dienst mit dauerhafter
/// Benachrichtigung; sonst ohne Wirkung).
class OgBackground {
  static const _m = MethodChannel('offgrid/ble');

  /// Starten bzw. Text aendern ([on] = true) oder beenden.
  static Future<void> set({required bool on, String title = 'OffGrid', String text = ''}) =>
      _m.invokeMethod('background', {'on': on, 'title': title, 'text': text});
}


/// Dateien der App.
class OgStorage {
  static const _m = MethodChannel('offgrid/ble');

  /// iPhone: Ordner (samt Inhalt) von iCloud- und Computer-Sicherung ausnehmen.
  static Future<void> noBackup(String path) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      await _m.invokeMethod('noBackup', {'path': path});
    } catch (e) {
      debugPrint('sicherung: $e');
    }
  }
}

/// Mitteilungen bei neuer Nachricht (iOS: nur, wenn die App nicht vorne ist).
class OgNotify {
  static const _m = MethodChannel('offgrid/ble');

  /// Erlaubnis erfragen (iOS fragt einmal; Android fragt beim Start mit Bluetooth).
  static Future<bool> allow() async => await _m.invokeMethod<bool>('notifyAllow') ?? false;

  /// Mitteilung zeigen; gleiche [thread] (Chat) fasst zusammen bzw. ersetzt.
  static Future<void> show({required String thread, required String title, required String text}) =>
      _m.invokeMethod('notify', {'thread': thread, 'title': title, 'text': text, 'id': '$thread-${DateTime.now().millisecondsSinceEpoch}'});

  /// Alle Nachrichten-Mitteilungen entfernen (App ist wieder vorne).
  static Future<void> clear() => _m.invokeMethod('notifyClear');
}

/// WLAN von Handy zu Handy ohne gemeinsames Netz (Android: Wi-Fi Aware, sonst
/// Wi-Fi Direct; iOS: Multipeer Connectivity). Sucht und baut nur auf: wer
/// verbindet, bekommt eine Adresse `host:port`, ueber die danach normales TCP
/// laeuft (wie im WLAN). Die Gegenseite verbindet sich von selbst mit dem
/// eigenen WLAN-Port, der bei [start] angegeben wird.
abstract class DirectWifi {
  /// [BleFound] (Geraete-Kennung z. B. `aware:12`, `p2p:..`, `mp:..`) und [BleLog].
  Stream<BleEvent> get events;

  /// Startet Suche und Werbung. Gibt den Weg zurueck: `aware`, `p2p`,
  /// `multipeer` oder `none` (geht auf diesem Geraet nicht).
  Future<String> start(String name, int port);

  /// Werbe-Name und Betriebsart wie bei [BleTransport.advertise].
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false});
  Future<void> stop();

  /// Verbindung zu [device] aufbauen; gibt `host:port` fuer TCP zurueck.
  Future<String> connect(String device);
}

/// Echte Umsetzung ueber die Kanaele `offgrid/direct`.
class OgDirectWifi implements DirectWifi {
  static const _m = MethodChannel('offgrid/direct');
  static const _e = EventChannel('offgrid/direct/events');

  Stream<BleEvent>? _events;

  @override
  Stream<BleEvent> get events =>
      _events ??= _e.receiveBroadcastStream().map(parseEvent).where((e) => e != null).cast<BleEvent>();

  @override
  Future<String> start(String name, int port) async =>
      await _m.invokeMethod<String>('start', {'name': name, 'port': port}) ?? 'none';

  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false}) =>
      _m.invokeMethod('advertise', {'name': name, 'lowPower': lowPower, 'hidden': hidden});

  @override
  Future<void> stop() => _m.invokeMethod('stop');

  @override
  Future<String> connect(String device) async {
    final a = await _m.invokeMethod<String>('connect', {'device': device});
    if (a == null) throw StateError('keine verbindung');
    return a;
  }
}

/// Verbindung zu einem Meshtastic-Funkgeraet (dessen Bluetooth-Schnittstelle
/// fuer Handy-Apps). Das Plugin bewegt nur die rohen Protobuf-Nachrichten:
/// * [write] schreibt eine `ToRadio`-Nachricht,
/// * jede `FromRadio`-Nachricht kommt als [BleData] (link 1),
/// * [BleFound] meldet Geraete mit dem Meshtastic-Dienst,
/// * [BleLinkUp] (link 1, chunk = nutzbare Bytes) / [BleLinkDown].
abstract class MeshtasticRadio {
  static const service = '6ba1b218-15a8-461f-9fa8-5dcae273eafd';
  static const toRadio = 'f75c76d2-129e-4dad-a1dd-7866124401e7';
  static const fromRadio = '2c55e69e-4993-11ed-b878-0242ac120002';
  static const fromNum = 'ed9da18c-a800-4f66-a670-aa7547e34453';

  Stream<BleEvent> get events;
  Future<void> scan(bool on);
  Future<void> connect(String device);
  Future<void> disconnect();
  Future<void> write(Uint8List toRadio);
}

/// Echte Umsetzung ueber die Kanaele `offgrid/meshtastic`.
class OgMeshtastic implements MeshtasticRadio {
  static const _m = MethodChannel('offgrid/meshtastic');
  static const _e = EventChannel('offgrid/meshtastic/events');

  Stream<BleEvent>? _events;

  @override
  Stream<BleEvent> get events =>
      _events ??= _e.receiveBroadcastStream().map(parseEvent).where((e) => e != null).cast<BleEvent>();

  @override
  Future<void> scan(bool on) => _m.invokeMethod('scan', {'on': on});

  @override
  Future<void> connect(String device) => _m.invokeMethod('connect', {'device': device});

  @override
  Future<void> disconnect() => _m.invokeMethod('disconnect');

  @override
  Future<void> write(Uint8List toRadio) => _m.invokeMethod('write', {'data': toRadio});
}
