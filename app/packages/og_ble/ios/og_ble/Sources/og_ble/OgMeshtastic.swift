import CoreBluetooth
import Flutter
import Foundation

/// Bluetooth-Verbindung zu einem Meshtastic-Funkgeraet (dessen Schnittstelle
/// fuer Handy-Apps). Bewegt nur rohe Protobuf-Nachrichten; alles andere macht
/// Dart (lib/net/meshtastic.dart):
/// * `write` schreibt eine ToRadio-Nachricht (mit Antwort),
/// * danach und bei jeder FromNum-Benachrichtigung wird FromRadio gelesen,
///   bis es leer ist; jede Nachricht geht als `data` (link 1) an Dart.
///
/// Eigener CBCentralManager, getrennt vom OffGrid-Bluetooth. Das Koppeln (PIN)
/// zeigt iOS von selbst an, sobald ein geschuetztes Merkmal gelesen wird.
final class OgMeshtastic: NSObject, FlutterStreamHandler, CBCentralManagerDelegate, CBPeripheralDelegate {
  static let svc = CBUUID(string: "6ba1b218-15a8-461f-9fa8-5dcae273eafd")
  static let toRadio = CBUUID(string: "f75c76d2-129e-4dad-a1dd-7866124401e7")
  static let fromRadio = CBUUID(string: "2c55e69e-4993-11ed-b878-0242ac120002")
  static let fromNum = CBUUID(string: "ed9da18c-a800-4f66-a670-aa7547e34453")

  private var sink: FlutterEventSink?
  private var central: CBCentralManager?
  private var wantScan = false
  private var found: [UUID: CBPeripheral] = [:]
  private var lastFound: [UUID: Date] = [:]
  private var peer: CBPeripheral?
  private var toCh: CBCharacteristic?
  private var fromCh: CBCharacteristic?
  private var up = false
  private var draining = false
  private var pendingConnect: UUID?

  static func register(with registrar: FlutterPluginRegistrar) -> OgMeshtastic {
    let inst = OgMeshtastic()
    let m = FlutterMethodChannel(name: "offgrid/meshtastic", binaryMessenger: registrar.messenger())
    m.setMethodCallHandler { call, result in inst.handle(call, result: result) }
    let e = FlutterEventChannel(name: "offgrid/meshtastic/events", binaryMessenger: registrar.messenger())
    e.setStreamHandler(inst)
    return inst
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  private func emit(_ m: [String: Any]) {
    if Thread.isMainThread { sink?(m) } else { DispatchQueue.main.async { self.sink?(m) } }
  }

  private func log(_ s: String) {
    emit(["e": "log", "text": "meshtastic: " + s])
  }

  /// Erst bei Bedarf anlegen (fragt sonst gleich beim Start nach Bluetooth).
  private func manager() -> CBCentralManager {
    if let c = central { return c }
    let c = CBCentralManager(delegate: self, queue: nil)
    central = c
    return c
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "scan":
      wantScan = args["on"] as? Bool ?? false
      applyScan()
      result(nil)
    case "connect":
      connect(args["device"] as? String ?? "")
      result(nil)
    case "disconnect":
      close()
      result(nil)
    case "write":
      if let d = args["data"] as? FlutterStandardTypedData { write(d.data) }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: Suche

  private func applyScan() {
    let c = manager()
    guard c.state == .poweredOn else { return }
    if wantScan {
      found.removeAll()
      c.scanForPeripherals(withServices: [OgMeshtastic.svc], options: nil)
      DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
        guard let self = self, self.wantScan else { return }
        self.wantScan = false
        self.applyScan()
      }
    } else if c.isScanning {
      c.stopScan()
    }
  }

  func centralManagerDidUpdateState(_ c: CBCentralManager) {
    if c.state == .poweredOn {
      applyScan()
      if let id = pendingConnect {
        pendingConnect = nil
        connect(id.uuidString)
      }
    } else if c.state != .unknown && c.state != .resetting {
      lost()
    }
  }

  func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral,
                      advertisementData ad: [String: Any], rssi: NSNumber) {
    found[p.identifier] = p
    let now = Date()
    if let t = lastFound[p.identifier], now.timeIntervalSince(t) < 1.5 { return }
    lastFound[p.identifier] = now
    let n = ad[CBAdvertisementDataLocalNameKey] as? String ?? p.name ?? p.identifier.uuidString
    emit(["e": "found", "device": p.identifier.uuidString, "name": n, "rssi": rssi.intValue])
  }

  // MARK: Verbinden

  private func connect(_ dev: String) {
    close()
    wantScan = false
    applyScan()
    guard let id = UUID(uuidString: dev) else {
      emit(["e": "down", "link": 1])
      return
    }
    let c = manager()
    guard c.state == .poweredOn else {
      pendingConnect = id
      return
    }
    guard let p = found[id] ?? c.retrievePeripherals(withIdentifiers: [id]).first else {
      emit(["e": "down", "link": 1])
      return
    }
    peer = p
    p.delegate = self
    c.connect(p, options: nil)
  }

  private func close() {
    pendingConnect = nil
    guard let p = peer else { return }
    central?.cancelPeripheralConnection(p)
    lost()
  }

  private func lost() {
    peer = nil
    toCh = nil
    fromCh = nil
    draining = false
    up = false
    emit(["e": "down", "link": 1])
  }

  func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
    p.discoverServices([OgMeshtastic.svc])
  }

  func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
    if p == peer { lost() }
  }

  func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
    if p == peer { lost() }
  }

  func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
    guard let s = p.services?.first(where: { $0.uuid == OgMeshtastic.svc }) else {
      log("kein meshtastic-dienst")
      close()
      return
    }
    p.discoverCharacteristics([OgMeshtastic.toRadio, OgMeshtastic.fromRadio, OgMeshtastic.fromNum], for: s)
  }

  func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
    let cs = s.characteristics ?? []
    toCh = cs.first { $0.uuid == OgMeshtastic.toRadio }
    fromCh = cs.first { $0.uuid == OgMeshtastic.fromRadio }
    guard toCh != nil, fromCh != nil, let num = cs.first(where: { $0.uuid == OgMeshtastic.fromNum }) else {
      log("kein meshtastic-dienst")
      close()
      return
    }
    p.setNotifyValue(true, for: num)
  }

  func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor ch: CBCharacteristic, error: Error?) {
    guard ch.uuid == OgMeshtastic.fromNum, !up else { return }
    if let e = error {
      // meist: Koppeln laeuft noch (PIN). Spaeter noch einmal.
      log("benachrichtigung: \(e.localizedDescription)")
      DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
        guard let self = self, p == self.peer, !self.up else { return }
        p.setNotifyValue(true, for: ch)
      }
      return
    }
    up = true
    let chunk = p.maximumWriteValueLength(for: .withResponse)
    emit(["e": "up", "link": 1, "chunk": chunk, "device": p.identifier.uuidString, "central": true])
  }

  // MARK: Lesen und Schreiben

  private func write(_ d: Data) {
    guard let p = peer, let ch = toCh else { return }
    p.writeValue(d, for: ch, type: .withResponse)
  }

  func peripheral(_ p: CBPeripheral, didWriteValueFor ch: CBCharacteristic, error: Error?) {
    if let e = error { log("schreiben: \(e.localizedDescription)") }
    drain()
  }

  private func drain() {
    guard !draining, let p = peer, let ch = fromCh else { return }
    draining = true
    p.readValue(for: ch)
  }

  func peripheral(_ p: CBPeripheral, didUpdateValueFor ch: CBCharacteristic, error: Error?) {
    if ch.uuid == OgMeshtastic.fromNum {
      drain()
      return
    }
    guard ch.uuid == OgMeshtastic.fromRadio else { return }
    if error == nil, let v = ch.value, !v.isEmpty {
      emit(["e": "data", "link": 1, "data": FlutterStandardTypedData(bytes: v)])
      p.readValue(for: ch)
    } else {
      draining = false
    }
  }
}
