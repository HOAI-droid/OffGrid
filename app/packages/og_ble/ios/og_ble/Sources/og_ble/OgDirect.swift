import Flutter
import Foundation
import MultipeerConnectivity
import Network

/// WLAN von iPhone zu iPhone ohne gemeinsames Netz (Multipeer Connectivity:
/// Apples direktes WLAN, dazu Bluetooth).
///
/// Wie auf Android sucht dieses Teil nur und baut Verbindungen auf; die Bytes
/// laufen danach als TCP auf 127.0.0.1 in Darts `WlanTransport`:
/// * wer verbindet, bekommt einen Port auf 127.0.0.1, mit dem sich Dart
///   verbindet; alles von dort geht in die Multipeer-Sitzung und zurueck,
/// * wer angenommen hat, verbindet sich selbst mit Darts WLAN-Port.
///
/// Jede Verbindung hat ihre eigene Sitzung. Der Geraetename bleibt geheim:
/// nach aussen steht nur der Werbe-Name (og + Node-ID).
final class OgDirect: NSObject, FlutterStreamHandler {
  static let serviceType = "offgrid-mesh"

  private var sink: FlutterEventSink?
  private var running = false
  private var name = "og"
  private var dartPort: UInt16 = 0
  private var hidden = false
  private var lowPower = false

  private var me = MCPeerID(displayName: "og")
  private var advertiser: MCNearbyServiceAdvertiser?
  private var browser: MCNearbyServiceBrowser?
  private var peers: [String: MCPeerID] = [:]
  private var bridges: [ObjectIdentifier: Bridge] = [:]

  static func register(with registrar: FlutterPluginRegistrar) -> OgDirect {
    let inst = OgDirect()
    let m = FlutterMethodChannel(name: "offgrid/direct", binaryMessenger: registrar.messenger())
    m.setMethodCallHandler { call, result in inst.handle(call, result: result) }
    let e = FlutterEventChannel(name: "offgrid/direct/events", binaryMessenger: registrar.messenger())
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
    emit(["e": "log", "text": "direkt: " + s])
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "start":
      name = args["name"] as? String ?? name
      dartPort = UInt16(args["port"] as? Int ?? 0)
      running = true
      me = MCPeerID(displayName: name)
      apply()
      log("weg: multipeer")
      result("multipeer")
    case "advertise":
      let n = args["name"] as? String ?? name
      hidden = args["hidden"] as? Bool ?? false
      lowPower = args["lowPower"] as? Bool ?? false
      let renamed = n != name
      name = n
      if running {
        if renamed {
          // der Geraetename steht auch in der Kennung: alles neu, sonst bliebe der
          // alte Name sichtbar. Bestehende Sitzungen behalten ihre Kennung.
          advertiser?.stopAdvertisingPeer()
          browser?.stopBrowsingForPeers()
          advertiser = nil
          browser = nil
          peers.removeAll()
          me = MCPeerID(displayName: name)
        }
        apply()
      }
      result(nil)
    case "stop":
      stop()
      result(nil)
    case "connect":
      let dev = args["device"] as? String ?? ""
      connect(dev) { addr in
        if let a = addr { result(a) } else { result(FlutterError(code: "direct", message: "keine verbindung", details: nil)) }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Werben und suchen je nach Betriebsart: leise/unsichtbar nicht werben,
  /// verschuettet gar nicht (Bluetooth reicht dort und spart Strom).
  private func apply() {
    let show = !hidden && !lowPower
    if show && advertiser == nil {
      let a = MCNearbyServiceAdvertiser(peer: me, discoveryInfo: ["n": name], serviceType: OgDirect.serviceType)
      a.delegate = self
      a.startAdvertisingPeer()
      advertiser = a
    } else if !show, let a = advertiser {
      a.stopAdvertisingPeer()
      advertiser = nil
    }
    if !lowPower && browser == nil {
      let b = MCNearbyServiceBrowser(peer: me, serviceType: OgDirect.serviceType)
      b.delegate = self
      b.startBrowsingForPeers()
      browser = b
    } else if lowPower, let b = browser {
      b.stopBrowsingForPeers()
      browser = nil
    }
  }

  private func stop() {
    running = false
    advertiser?.stopAdvertisingPeer()
    browser?.stopBrowsingForPeers()
    advertiser = nil
    browser = nil
    for b in bridges.values { b.close() }
    bridges.removeAll()
    peers.removeAll()
  }

  private func connect(_ dev: String, done: @escaping (String?) -> Void) {
    guard let peer = peers[dev], let br = browser else { return done(nil) }
    let s = MCSession(peer: me, securityIdentity: nil, encryptionPreference: .required)
    let bridge = Bridge(session: s, peer: peer, owner: self)
    s.delegate = self
    bridges[ObjectIdentifier(s)] = bridge
    bridge.listen { port in
      if let p = port { done("127.0.0.1:\(p)") } else { done(nil); bridge.close() }
    }
    br.invitePeer(peer, to: s, withContext: nil, timeout: 15)
  }

  fileprivate func remove(_ b: Bridge) {
    bridges.removeValue(forKey: ObjectIdentifier(b.session))
  }

  /// Gegenseite: Sitzung steht, jetzt mit Darts WLAN-Port verbinden.
  fileprivate func connectToDart(_ b: Bridge) {
    b.dial(port: dartPort)
  }
}

// MARK: Suche und Werbung

extension OgDirect: MCNearbyServiceBrowserDelegate, MCNearbyServiceAdvertiserDelegate {
  func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
    DispatchQueue.main.async {
      guard let n = info?["n"], n != self.name else { return }
      let dev = "mp:\(peerID.displayName)"
      self.peers[dev] = peerID
      self.emit(["e": "found", "device": dev, "name": n, "rssi": -50])
    }
  }

  func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
    DispatchQueue.main.async { self.peers.removeValue(forKey: "mp:\(peerID.displayName)") }
  }

  func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
    log("suche geht nicht: \(error.localizedDescription)")
  }

  func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID,
                  withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
    DispatchQueue.main.async {
      guard self.running else { return invitationHandler(false, nil) }
      let s = MCSession(peer: self.me, securityIdentity: nil, encryptionPreference: .required)
      s.delegate = self
      let b = Bridge(session: s, peer: peerID, owner: self)
      b.incoming = true
      self.bridges[ObjectIdentifier(s)] = b
      invitationHandler(true, s)
    }
  }

  func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
    log("werben geht nicht: \(error.localizedDescription)")
  }
}

// MARK: Sitzungen

extension OgDirect: MCSessionDelegate {
  func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
    DispatchQueue.main.async {
      guard let b = self.bridges[ObjectIdentifier(session)] else { return }
      switch state {
      case .connected:
        b.sessionUp()
      case .notConnected:
        b.close()
      default:
        break
      }
    }
  }

  func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
    DispatchQueue.main.async { self.bridges[ObjectIdentifier(session)]?.fromPeer(data) }
  }

  func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
  func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
  func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

/// Eine Multipeer-Sitzung und eine TCP-Verbindung zu Dart, Bytes hin und her.
/// Alles auf der Main-Queue.
fileprivate final class Bridge {
  let session: MCSession
  let peer: MCPeerID
  weak var owner: OgDirect?
  var incoming = false
  private var listener: NWListener?
  private var conn: NWConnection?
  private var up = false
  private var toPeer: [Data] = []
  private var toDart: [Data] = []
  private var closed = false

  init(session: MCSession, peer: MCPeerID, owner: OgDirect) {
    self.session = session
    self.peer = peer
    self.owner = owner
  }

  /// Ich verbinde: Port auf 127.0.0.1 oeffnen, auf den sich Dart verbindet.
  func listen(_ ready: @escaping (UInt16?) -> Void) {
    let params = NWParameters.tcp
    params.requiredLocalEndpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: .any)
    guard let l = try? NWListener(using: params) else { return ready(nil) }
    listener = l
    var answered = false
    l.stateUpdateHandler = { st in
      switch st {
      case .ready:
        if !answered { answered = true; ready(l.port?.rawValue) }
      case .failed:
        if !answered { answered = true; ready(nil) }
      default:
        break
      }
    }
    l.newConnectionHandler = { [weak self] c in
      guard let self = self, self.conn == nil else { return c.cancel() }
      self.listener?.cancel()
      self.listener = nil
      self.attach(c)
    }
    l.start(queue: .main)
  }

  /// Gegenseite: mit Darts WLAN-Port verbinden.
  func dial(port: UInt16) {
    guard let p = NWEndpoint.Port(rawValue: port) else { return close() }
    attach(NWConnection(host: "127.0.0.1", port: p, using: .tcp))
  }

  private func attach(_ c: NWConnection) {
    conn = c
    c.stateUpdateHandler = { [weak self] st in
      switch st {
      case .ready:
        self?.flushToDart()
      case .failed, .cancelled:
        self?.close()
      default:
        break
      }
    }
    c.start(queue: .main)
    receive()
  }

  private func receive() {
    conn?.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, done, err in
      guard let self = self else { return }
      if let d = data, !d.isEmpty { self.fromDart(d) }
      if done || err != nil { self.close() } else { self.receive() }
    }
  }

  func sessionUp() {
    up = true
    if incoming && conn == nil { owner?.connectToDart(self) }
    let q = toPeer
    toPeer = []
    for d in q { fromDart(d) }
  }

  private func fromDart(_ d: Data) {
    guard up else { toPeer.append(d); return }
    do {
      try session.send(d, toPeers: [peer], with: .reliable)
    } catch {
      close()
    }
  }

  func fromPeer(_ d: Data) {
    toDart.append(d)
    flushToDart()
  }

  private func flushToDart() {
    guard let c = conn, c.state == .ready else { return }
    let q = toDart
    toDart = []
    for d in q { c.send(content: d, completion: .contentProcessed { _ in }) }
  }

  func close() {
    if closed { return }
    closed = true
    listener?.cancel()
    conn?.cancel()
    session.disconnect()
    owner?.remove(self)
  }
}
