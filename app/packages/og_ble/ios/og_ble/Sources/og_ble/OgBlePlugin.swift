import CoreBluetooth
import Flutter
import UIKit
import UserNotifications

/// OffGrid BLE-Transport fuer iOS.
///
/// Gleichzeitig Central (sucht und verbindet) und Peripheral (wirbt mit dem
/// Werbe-Namen `og` + Node-ID und nimmt Verbindungen an). Jede Verbindung
/// bekommt eine Link-Nummer; Dart sieht nur Links und Bytes.
///
/// Alle Delegates laufen auf der Main-Queue, damit Flutter-Ereignisse direkt
/// gesendet werden koennen und kein Zustand zwischen Threads geteilt wird.
public class OgBlePlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  static let svcU = CBUUID(string: "4F470001-2C7A-4B8E-9F3D-6F6666677264")
  static let rxU = CBUUID(string: "4F470002-2C7A-4B8E-9F3D-6F6666677264")
  static let txU = CBUUID(string: "4F470003-2C7A-4B8E-9F3D-6F6666677264")
  /// Android wirbt mit Herstellerdaten (Testkennung 0xFFFF) statt mit Namen.
  static let companyId: UInt16 = 0xFFFF
  /// Kennungen fuer die Wiederherstellung: beendet iOS die App im Hintergrund,
  /// startet es sie neu, sobald etwas fuer den OffGrid-Dienst passiert.
  static let restoreCentral = "offgrid.central"
  static let restorePeripheral = "offgrid.peripheral"

  private var sink: FlutterEventSink?
  private var central: CBCentralManager?
  private var periph: CBPeripheralManager?
  private var advName = "og"
  private var hidden = false
  /// Sparmodus (Durchhalte- und Verschuettet-Modus): nur 10 s pro Minute suchen.
  private var lowPower = false
  private var scanTimer: Timer?
  private var running = false
  private var txChar: CBMutableCharacteristic?
  private var serviceAdded = false
  private var nextLink = 1

  // Central-Seite: ich habe mich verbunden
  private var found: [UUID: CBPeripheral] = [:]
  private var lastFound: [UUID: Date] = [:]
  private var outLinks: [UUID: Int] = [:]
  private var outRx: [Int: CBCharacteristic] = [:]
  private var outPeer: [Int: CBPeripheral] = [:]

  // Peripheral-Seite: jemand hat sich mit mir verbunden
  private var inLinks: [UUID: Int] = [:]
  private var inCentral: [Int: CBCentral] = [:]

  /// Stuecke, die noch nicht rausgingen (BLE-Puffer voll).
  private var queue: [Int: [Data]] = [:]

  /// WLAN ohne gemeinsames Netz (eigene Kanaele, siehe OgDirect).
  private var direct: OgDirect?

  /// Meshtastic-Funkgeraet (eigene Kanaele, siehe OgMeshtastic).
  private var meshtastic: OgMeshtastic?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let inst = OgBlePlugin()
    let m = FlutterMethodChannel(name: "offgrid/ble", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(inst, channel: m)
    let e = FlutterEventChannel(name: "offgrid/ble/events", binaryMessenger: registrar.messenger())
    e.setStreamHandler(inst)
    inst.direct = OgDirect.register(with: registrar)
    inst.meshtastic = OgMeshtastic.register(with: registrar)
  }

  // MARK: Flutter

  public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    if let c = central { emitState(c.state) }
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  private func emit(_ m: [String: Any]) {
    sink?(m)
  }

  private func log(_ s: String) {
    emit(["e": "log", "text": "ios: " + s])
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "start":
      advName = args["name"] as? String ?? "og"
      running = true
      if central == nil {
        central = CBCentralManager(
          delegate: self, queue: nil,
          options: [CBCentralManagerOptionRestoreIdentifierKey: OgBlePlugin.restoreCentral])
        periph = CBPeripheralManager(
          delegate: self, queue: nil,
          options: [CBPeripheralManagerOptionRestoreIdentifierKey: OgBlePlugin.restorePeripheral])
      } else {
        startScan()
        startAdvertising()
      }
      result(nil)
    case "openSettings":
      // iOS erlaubt nur die Einstellungen der App (Bluetooth-Schalter und Berechtigung)
      if let u = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(u)
      }
      result(nil)
    case "advertise":
      // iOS kennt keine Stromstufen fuer die Werbung; Name und "nicht werben" wirken.
      advName = args["name"] as? String ?? advName
      hidden = args["hidden"] as? Bool ?? false
      let lp = (args["lowPower"] as? Bool ?? false) && !(args["fast"] as? Bool ?? false)
      if lp != lowPower {
        lowPower = lp
        startScan()
      }
      if hidden { periph?.stopAdvertising() } else { startAdvertising() }
      result(nil)
    case "background":
      // iOS hat keinen Vordergrund-Dienst; Bluetooth laeuft ueber die Hintergrund-Modi weiter.
      result(nil)
    case "notifyAllow":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) {
        ok, _ in DispatchQueue.main.async { result(ok) }
      }
    case "notify":
      // Mitteilung nur, wenn die App nicht vorne ist (die Oberflaeche zeigt es sonst selbst)
      guard UIApplication.shared.applicationState != .active else {
        result(nil)
        return
      }
      let c = UNMutableNotificationContent()
      c.title = args["title"] as? String ?? "OffGrid"
      c.body = args["text"] as? String ?? ""
      c.sound = .default
      c.threadIdentifier = args["thread"] as? String ?? "offgrid"
      let r = UNNotificationRequest(
        identifier: args["id"] as? String ?? UUID().uuidString, content: c, trigger: nil)
      UNUserNotificationCenter.current().add(r, withCompletionHandler: nil)
      result(nil)
    case "noBackup":
      // Ordner samt Inhalt nicht in iCloud oder auf dem Computer sichern
      if let path = args["path"] as? String {
        var url = URL(fileURLWithPath: path, isDirectory: true)
        var v = URLResourceValues()
        v.isExcludedFromBackup = true
        do {
          try url.setResourceValues(v)
        } catch {
          result(FlutterError(code: "backup", message: error.localizedDescription, details: nil))
          return
        }
      }
      result(nil)
    case "notifyClear":
      UNUserNotificationCenter.current().removeAllDeliveredNotifications()
      result(nil)
    case "stop":
      running = false
      scanTimer?.invalidate()
      scanTimer = nil
      central?.stopScan()
      periph?.stopAdvertising()
      for p in outPeer.values { central?.cancelPeripheralConnection(p) }
      result(nil)
    case "connect":
      if let s = args["device"] as? String, let id = UUID(uuidString: s), let p = found[id],
        outLinks[id] == nil, p.state == .disconnected
      {
        central?.connect(p, options: nil)
      }
      result(nil)
    case "disconnect":
      if let link = args["link"] as? Int, let p = outPeer[link] {
        central?.cancelPeripheralConnection(p)
      }
      result(nil)
    case "send":
      if let link = args["link"] as? Int, let d = args["data"] as? FlutterStandardTypedData {
        queue[link, default: []].append(d.data)
        flush(link)
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: Senden

  private func flush(_ link: Int) {
    while let d = queue[link]?.first {
      if let p = outPeer[link], let rx = outRx[link] {
        guard p.canSendWriteWithoutResponse else { return }  // weiter in peripheralIsReady
        p.writeValue(d, for: rx, type: .withoutResponse)
      } else if let c = inCentral[link], let tx = txChar, let pm = periph {
        guard pm.updateValue(d, for: tx, onSubscribedCentrals: [c]) else { return }  // weiter in isReady
      } else {
        queue[link] = nil
        return
      }
      queue[link]?.removeFirst()
    }
  }

  private func newLink() -> Int {
    let l = nextLink
    nextLink += 1
    return l
  }

  private func emitState(_ s: CBManagerState) {
    let st: String
    switch s {
    case .poweredOn: st = "on"
    case .poweredOff: st = "off"
    case .unauthorized: st = "unauthorized"
    case .unsupported: st = "unsupported"
    default: st = "unknown"
    }
    emit(["e": "state", "state": st])
  }

  private func startScan() {
    guard running, let c = central, c.state == .poweredOn else { return }
    scanTimer?.invalidate()
    scanTimer = nil
    // Duplikate erlauben: Name kommt oft erst mit der Scan-Antwort, RSSI aendert sich
    c.scanForPeripherals(
      withServices: [OgBlePlugin.svcU], options: [CBCentralManagerScanOptionAllowDuplicatesKey: !lowPower])
    guard lowPower else { return }
    // sparsam: 10 s suchen, 50 s Pause (bestehende Verbindungen bleiben)
    scanTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
      guard let self = self, self.lowPower else { return }
      self.central?.stopScan()
      self.scanTimer = Timer.scheduledTimer(withTimeInterval: 50, repeats: false) { [weak self] _ in
        self?.startScan()
      }
    }
  }

  private func startAdvertising() {
    guard running, !hidden, serviceAdded, let p = periph, p.state == .poweredOn else { return }
    if p.isAdvertising { p.stopAdvertising() }
    p.startAdvertising([
      CBAdvertisementDataServiceUUIDsKey: [OgBlePlugin.svcU],
      CBAdvertisementDataLocalNameKey: advName,
    ])
  }

  private func addService() {
    guard let p = periph, !serviceAdded, p.state == .poweredOn else { return }
    let rx = CBMutableCharacteristic(
      type: OgBlePlugin.rxU, properties: [.writeWithoutResponse, .write], value: nil,
      permissions: [.writeable])
    let tx = CBMutableCharacteristic(
      type: OgBlePlugin.txU, properties: [.notify], value: nil, permissions: [.readable])
    let s = CBMutableService(type: OgBlePlugin.svcU, primary: true)
    s.characteristics = [rx, tx]
    txChar = tx
    p.add(s)
  }

  private func closeOut(_ id: UUID) {
    guard let link = outLinks.removeValue(forKey: id) else { return }
    outRx[link] = nil
    outPeer[link] = nil
    queue[link] = nil
    emit(["e": "down", "link": link])
  }
}

// MARK: - Central

extension OgBlePlugin: CBCentralManagerDelegate, CBPeripheralDelegate {
  /// iOS hat die App im Hintergrund neu gestartet: bekannte Geraete und
  /// bestehende Verbindungen uebernehmen statt neu zu suchen.
  public func centralManager(_ c: CBCentralManager, willRestoreState dict: [String: Any]) {
    running = true
    let ps = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] ?? []
    for p in ps {
      found[p.identifier] = p
      p.delegate = self
    }
    log("wiederhergestellt: \(ps.count) geraete")
  }

  public func centralManagerDidUpdateState(_ c: CBCentralManager) {
    emitState(c.state)
    if c.state == .poweredOn {
      startScan()
      // wiederhergestellte Verbindungen: Dienst neu erkunden, damit der Link wieder steht
      for p in found.values where outLinks[p.identifier] == nil {
        if p.state == .connected {
          p.discoverServices([OgBlePlugin.svcU])
        }
      }
    } else {
      for id in Array(outLinks.keys) { closeOut(id) }
    }
  }

  public func centralManager(
    _ c: CBCentralManager, didDiscover p: CBPeripheral, advertisementData: [String: Any],
    rssi: NSNumber
  ) {
    let now = Date()
    if let t = lastFound[p.identifier], now.timeIntervalSince(t) < 2 { return }
    lastFound[p.identifier] = now
    found[p.identifier] = p
    var name = advertisementData[CBAdvertisementDataLocalNameKey] as? String
    if name == nil, let md = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data,
      md.count > 2
    {
      let cid = UInt16(md[md.startIndex]) | (UInt16(md[md.startIndex + 1]) << 8)
      if cid == OgBlePlugin.companyId {
        name = String(data: md.dropFirst(2), encoding: .ascii)
      }
    }
    var m: [String: Any] = ["e": "found", "device": p.identifier.uuidString, "rssi": rssi.intValue]
    if let n = name { m["name"] = n }
    emit(m)
  }

  public func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
    p.delegate = self
    p.discoverServices([OgBlePlugin.svcU])
  }

  public func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
    log("verbinden fehlgeschlagen: \(error?.localizedDescription ?? "?")")
  }

  public func centralManager(
    _ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?
  ) {
    closeOut(p.identifier)
  }

  public func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
    guard let s = p.services?.first(where: { $0.uuid == OgBlePlugin.svcU }) else {
      central?.cancelPeripheralConnection(p)
      return
    }
    p.discoverCharacteristics([OgBlePlugin.rxU, OgBlePlugin.txU], for: s)
  }

  public func peripheral(
    _ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?
  ) {
    guard let cs = s.characteristics,
      cs.contains(where: { $0.uuid == OgBlePlugin.rxU }),
      let tx = cs.first(where: { $0.uuid == OgBlePlugin.txU })
    else {
      central?.cancelPeripheralConnection(p)
      return
    }
    p.setNotifyValue(true, for: tx)
  }

  public func peripheral(
    _ p: CBPeripheral, didUpdateNotificationStateFor ch: CBCharacteristic, error: Error?
  ) {
    guard ch.uuid == OgBlePlugin.txU, ch.isNotifying, outLinks[p.identifier] == nil,
      let rx = ch.service?.characteristics?.first(where: { $0.uuid == OgBlePlugin.rxU })
    else { return }
    let link = newLink()
    outLinks[p.identifier] = link
    outRx[link] = rx
    outPeer[link] = p
    let chunk = p.maximumWriteValueLength(for: .withoutResponse)
    emit(["e": "up", "link": link, "chunk": chunk, "device": p.identifier.uuidString, "central": true])
    p.readRSSI()
  }

  public func peripheral(_ p: CBPeripheral, didUpdateValueFor ch: CBCharacteristic, error: Error?) {
    guard ch.uuid == OgBlePlugin.txU, let link = outLinks[p.identifier], let v = ch.value else {
      return
    }
    emit(["e": "data", "link": link, "data": FlutterStandardTypedData(bytes: v)])
  }

  public func peripheralIsReady(toSendWriteWithoutResponse p: CBPeripheral) {
    if let link = outLinks[p.identifier] { flush(link) }
  }

  public func peripheral(_ p: CBPeripheral, didReadRSSI rssi: NSNumber, error: Error?) {
    guard let link = outLinks[p.identifier] else { return }
    emit(["e": "rssi", "link": link, "rssi": rssi.intValue])
    DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak p] in
      if let p = p, p.state == .connected { p.readRSSI() }
    }
  }
}

// MARK: - Peripheral

extension OgBlePlugin: CBPeripheralManagerDelegate {
  public func peripheralManager(_ p: CBPeripheralManager, willRestoreState dict: [String: Any]) {
    running = true
    // der Dienst ist schon angemeldet; nicht noch einmal hinzufuegen
    if let ss = dict[CBPeripheralManagerRestoredStateServicesKey] as? [CBMutableService],
      let s = ss.first(where: { $0.uuid == OgBlePlugin.svcU })
    {
      serviceAdded = true
      txChar = s.characteristics?.first(where: { $0.uuid == OgBlePlugin.txU }) as? CBMutableCharacteristic
    }
  }

  public func peripheralManagerDidUpdateState(_ p: CBPeripheralManager) {
    if p.state == .poweredOn {
      if serviceAdded, txChar == nil { serviceAdded = false }
      addService()
      startAdvertising()
    } else {
      serviceAdded = false
      for (id, link) in inLinks {
        inLinks[id] = nil
        inCentral[link] = nil
        queue[link] = nil
        emit(["e": "down", "link": link])
      }
    }
  }

  public func peripheralManager(_ p: CBPeripheralManager, didAdd s: CBService, error: Error?) {
    if let e = error {
      log("dienst: \(e.localizedDescription)")
      return
    }
    serviceAdded = true
    startAdvertising()
  }

  public func peripheralManagerDidStartAdvertising(_ p: CBPeripheralManager, error: Error?) {
    if let e = error { log("werben: \(e.localizedDescription)") }
  }

  public func peripheralManager(
    _ p: CBPeripheralManager, central c: CBCentral, didSubscribeTo ch: CBCharacteristic
  ) {
    guard ch.uuid == OgBlePlugin.txU, inLinks[c.identifier] == nil else { return }
    let link = newLink()
    inLinks[c.identifier] = link
    inCentral[link] = c
    emit(["e": "up", "link": link, "chunk": c.maximumUpdateValueLength, "central": false])
  }

  public func peripheralManager(
    _ p: CBPeripheralManager, central c: CBCentral, didUnsubscribeFrom ch: CBCharacteristic
  ) {
    guard let link = inLinks.removeValue(forKey: c.identifier) else { return }
    inCentral[link] = nil
    queue[link] = nil
    emit(["e": "down", "link": link])
  }

  public func peripheralManager(_ p: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
    for r in requests where r.characteristic.uuid == OgBlePlugin.rxU {
      guard let v = r.value else { continue }
      if let link = inLinks[r.central.identifier] {
        emit(["e": "data", "link": link, "data": FlutterStandardTypedData(bytes: v)])
      }
    }
    if let first = requests.first { p.respond(to: first, withResult: .success) }
  }

  public func peripheralManagerIsReady(toUpdateSubscribers p: CBPeripheralManager) {
    for link in inCentral.keys { flush(link) }
  }
}
