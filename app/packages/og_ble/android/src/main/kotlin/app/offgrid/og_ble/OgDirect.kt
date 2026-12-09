package app.offgrid.og_ble

import android.annotation.SuppressLint
import android.annotation.TargetApi
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.wifi.aware.AttachCallback
import android.net.wifi.aware.DiscoverySessionCallback
import android.net.wifi.aware.PeerHandle
import android.net.wifi.aware.PublishConfig
import android.net.wifi.aware.PublishDiscoverySession
import android.net.wifi.aware.SubscribeConfig
import android.net.wifi.aware.SubscribeDiscoverySession
import android.net.wifi.aware.WifiAwareManager
import android.net.wifi.aware.WifiAwareNetworkInfo
import android.net.wifi.aware.WifiAwareNetworkSpecifier
import android.net.wifi.aware.WifiAwareSession
import android.net.wifi.p2p.WifiP2pConfig
import android.net.wifi.p2p.WifiP2pManager
import android.net.wifi.p2p.nsd.WifiP2pDnsSdServiceInfo
import android.net.wifi.p2p.nsd.WifiP2pDnsSdServiceRequest
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.InputStream
import java.io.OutputStream
import java.net.InetAddress
import java.net.ServerSocket
import java.net.Socket
import java.security.SecureRandom

/**
 * WLAN von Handy zu Handy ohne gemeinsames Netz (kein Router, kein Hotspot).
 *
 * Dieses Teil sucht nur und baut Verbindungen auf. Die Bytes laufen danach
 * wie im normalen WLAN ueber TCP in Darts `WlanTransport`:
 *
 * * **Wi-Fi Aware** (Android 10+, wenn das Handy es kann): jedes Handy
 *   veroeffentlicht den Dienst `offgrid` mit seinem Werbe-Namen und sucht
 *   zugleich danach. Wer verbindet, schickt dem anderen eine kurze Nachricht,
 *   beide fordern dann eine direkte Datenverbindung an. Weil Sockets an dieses
 *   Netz gebunden sein muessen, reicht eine Bruecke auf 127.0.0.1 die Bytes
 *   an Dart weiter.
 * * **Wi-Fi Direct** (Ersatz, Android 10+): jedes Handy macht eine eigene
 *   Gruppe auf (Name und Passwort stehen offen in der Dienstsuche, die
 *   Nachrichten sind ohnehin Ende-zu-Ende verschluesselt). Wer verbindet,
 *   tritt der Gruppe des anderen bei, ohne Rueckfrage, und spricht dann per
 *   TCP mit dessen Gruppenleiter.
 */
@SuppressLint("MissingPermission")
@TargetApi(29)
class OgDirect(private val ctx: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val SERVICE = "offgrid"
        const val P2P_TYPE = "_offgrid._tcp"
        /// Schuetzt nur die Funkstrecke; die Nachrichten selbst sind E2E-verschluesselt.
        const val PSK = "offgrid-mesh-ogp1"
        const val REFOUND_MS = 10_000L
        const val FORGET_MS = 120_000L
    }

    private val methods = MethodChannel(messenger, "offgrid/direct")
    private val events = EventChannel(messenger, "offgrid/direct/events")
    private val main = Handler(Looper.getMainLooper())
    private val cm = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private val rnd = SecureRandom()
    private var sink: EventChannel.EventSink? = null

    private var running = false
    private var name = "og"
    private var dartPort = 0
    private var hidden = false
    private var lowPower = false
    private var mode = "none"

    /// Gefundene Gegenstellen: Kennung -> (Werbe-Name, zuletzt gesehen).
    private val seen = HashMap<String, Pair<String, Long>>()

    init {
        methods.setMethodCallHandler(this)
        events.setStreamHandler(this)
    }

    fun dispose() {
        stop()
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }

    /// Berechtigungen kamen nachtraeglich: noch einmal versuchen.
    fun retry() {
        if (!running) return
        stop()
        running = true
        start()
    }

    override fun onListen(arguments: Any?, e: EventChannel.EventSink?) {
        sink = e
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    private fun emit(m: Map<String, Any?>) = main.post { sink?.success(m) }
    private fun log(s: String) = emit(mapOf("e" to "log", "text" to "direkt: $s"))

    private fun found(dev: String, n: String) {
        seen[dev] = n to System.currentTimeMillis()
        emit(mapOf("e" to "found", "device" to dev, "name" to n, "rssi" to -50))
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                name = call.argument<String>("name") ?: name
                dartPort = call.argument<Int>("port") ?: 0
                running = true
                start()
                result.success(mode)
            }
            "advertise" -> {
                name = call.argument<String>("name") ?: name
                hidden = call.argument<Boolean>("hidden") ?: false
                lowPower = call.argument<Boolean>("lowPower") ?: false
                if (running) apply()
                result.success(null)
            }
            "stop" -> {
                stop()
                result.success(null)
            }
            "connect" -> {
                val dev = call.argument<String>("device") ?: ""
                val done = { addr: String? ->
                    main.post {
                        if (addr != null) result.success(addr) else result.error("direct", "keine verbindung", null)
                    }
                    Unit
                }
                when {
                    dev.startsWith("aware:") -> awareConnect(dev, done)
                    dev.startsWith("p2p:") -> p2pConnect(dev, done)
                    else -> done(null)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun start() {
        if (Build.VERSION.SDK_INT < 29) {
            mode = "none"
            return
        }
        val pm = ctx.packageManager
        mode = when {
            pm.hasSystemFeature(PackageManager.FEATURE_WIFI_AWARE) -> "aware"
            pm.hasSystemFeature(PackageManager.FEATURE_WIFI_DIRECT) -> "p2p"
            else -> "none"
        }
        when (mode) {
            "aware" -> awareStart()
            "p2p" -> p2pStart()
        }
        main.removeCallbacks(tick)
        main.postDelayed(tick, REFOUND_MS)
        log("weg: $mode")
    }

    private fun stop() {
        running = false
        main.removeCallbacks(tick)
        awareStop()
        p2pStop()
        bridges.toList().forEach { it.close() }
        seen.clear()
        mode = "none"
    }

    private fun apply() {
        when (mode) {
            "aware" -> awareApply()
            "p2p" -> p2pApply()
        }
    }

    /// Bekannte Gegenstellen regelmaessig neu melden (Dart versucht dann
    /// erneut, falls eine Verbindung scheiterte); alte vergessen.
    private val tick = object : Runnable {
        override fun run() {
            if (!running) return
            val now = System.currentTimeMillis()
            seen.entries.removeAll { now - it.value.second > FORGET_MS }
            for ((dev, v) in seen) emit(mapOf("e" to "found", "device" to dev, "name" to v.first, "rssi" to -50))
            if (mode == "p2p") p2pDiscover()
            main.postDelayed(this, REFOUND_MS)
        }
    }

    // ------------------------------------------------------------- Bruecke

    private val bridges = mutableSetOf<Bridge>()

    /// Reicht Bytes zwischen zwei Sockets hin und her, bis einer zugeht.
    private inner class Bridge(val onClose: () -> Unit) {
        val socks = mutableListOf<Socket>()
        @Volatile var closed = false

        fun run(a: Socket, b: Socket) {
            socks += a
            socks += b
            try { a.tcpNoDelay = true; b.tcpNoDelay = true } catch (_: Exception) {}
            pump(a.getInputStream(), b.getOutputStream())
            pump(b.getInputStream(), a.getOutputStream())
        }

        private fun pump(i: InputStream, o: OutputStream) = Thread {
            val buf = ByteArray(4096)
            try {
                while (true) {
                    val n = i.read(buf)
                    if (n < 0) break
                    o.write(buf, 0, n)
                    o.flush()
                }
            } catch (_: Exception) {}
            close()
        }.start()

        fun close() {
            if (closed) return
            closed = true
            socks.forEach { try { it.close() } catch (_: Exception) {} }
            main.post {
                bridges.remove(this)
                onClose()
            }
        }
    }

    /// Initiator: Dart verbindet sich mit 127.0.0.1:<port>, die Bruecke mit [open].
    private fun loopbackFor(open: () -> Socket?, onClose: () -> Unit, done: (String?) -> Unit) {
        val br = Bridge(onClose)
        main.post { bridges += br }
        Thread {
            try {
                val local = ServerSocket(0, 1, InetAddress.getLoopbackAddress())
                local.soTimeout = 15_000
                done("127.0.0.1:${local.localPort}")
                val fromDart = local.accept()
                local.close()
                val remote = open() ?: throw IllegalStateException("kein ziel")
                br.run(fromDart, remote)
            } catch (e: Exception) {
                log("bruecke: ${e.message}")
                br.close()
            }
        }.start()
    }

    /// Gegenseite: was auf [server] ankommt, geht an Darts eigenen WLAN-Port.
    private fun acceptInto(server: ServerSocket, onClose: () -> Unit) {
        val br = Bridge(onClose)
        main.post { bridges += br }
        Thread {
            try {
                server.soTimeout = 30_000
                val remote = server.accept()
                server.close()
                val toDart = Socket(InetAddress.getLoopbackAddress(), dartPort)
                br.run(remote, toDart)
            } catch (e: Exception) {
                try { server.close() } catch (_: Exception) {}
                br.close()
            }
        }.start()
    }

    // ---------------------------------------------------------- Wi-Fi Aware

    private var awareSession: WifiAwareSession? = null
    private var pub: PublishDiscoverySession? = null
    private var sub: SubscribeDiscoverySession? = null
    private val awarePeers = HashMap<String, PeerHandle>()
    private var msgId = 0
    private var awareReceiver: BroadcastReceiver? = null

    private val aware: WifiAwareManager?
        get() = ctx.getSystemService(Context.WIFI_AWARE_SERVICE) as WifiAwareManager?

    private fun awareStart() {
        if (awareReceiver == null) {
            awareReceiver = object : BroadcastReceiver() {
                override fun onReceive(c: Context?, i: Intent?) {
                    if (!running || mode != "aware") return
                    if (aware?.isAvailable == true) awareAttach() else awareDrop()
                }
            }
            ctx.registerReceiver(awareReceiver, IntentFilter(WifiAwareManager.ACTION_WIFI_AWARE_STATE_CHANGED))
        }
        awareAttach()
    }

    private fun awareAttach() {
        val m = aware ?: return
        if (awareSession != null) return
        if (!m.isAvailable) {
            log("wi-fi aware gerade aus (wlan an?)")
            return
        }
        try {
            m.attach(object : AttachCallback() {
                override fun onAttached(s: WifiAwareSession) {
                    awareSession = s
                    awareApply()
                }

                override fun onAttachFailed() {
                    log("wi-fi aware geht nicht, nehme wi-fi direct")
                    mode = "p2p"
                    p2pStart()
                }
            }, main)
        } catch (e: Exception) {
            log("wi-fi aware: ${e.message}")
        }
    }

    private fun awareDrop() {
        try { pub?.close() } catch (_: Exception) {}
        try { sub?.close() } catch (_: Exception) {}
        try { awareSession?.close() } catch (_: Exception) {}
        pub = null
        sub = null
        awareSession = null
        awarePeers.clear()
    }

    private fun awareStop() {
        awareDrop()
        awareReceiver?.let { try { ctx.unregisterReceiver(it) } catch (_: Exception) {} }
        awareReceiver = null
    }

    /// Werben je nach Betriebsart: leise/unsichtbar nicht veroeffentlichen,
    /// verschuettet gar nicht (spart Strom, Bluetooth reicht dort).
    private fun awareApply() {
        val s = awareSession ?: return
        val publish = !hidden && !lowPower
        if (!publish) {
            try { pub?.close() } catch (_: Exception) {}
            pub = null
        } else {
            val cfg = PublishConfig.Builder().setServiceName(SERVICE)
                .setServiceSpecificInfo(name.toByteArray()).build()
            val p = pub
            if (p != null) p.updatePublish(cfg) else s.publish(cfg, object : DiscoverySessionCallback() {
                override fun onPublishStarted(session: PublishDiscoverySession) {
                    pub = session
                }

                override fun onMessageReceived(peer: PeerHandle, message: ByteArray) {
                    if (String(message) == "c") awareRespond(peer)
                }
            }, main)
        }
        if (lowPower) {
            try { sub?.close() } catch (_: Exception) {}
            sub = null
        } else if (sub == null) {
            s.subscribe(SubscribeConfig.Builder().setServiceName(SERVICE).build(), object : DiscoverySessionCallback() {
                override fun onSubscribeStarted(session: SubscribeDiscoverySession) {
                    sub = session
                }

                override fun onServiceDiscovered(peer: PeerHandle, info: ByteArray, filter: List<ByteArray>) {
                    val n = String(info)
                    if (n.isEmpty() || n == name) return
                    val dev = "aware:${peer.hashCode()}"
                    awarePeers[dev] = peer
                    found(dev, n)
                }
            }, main)
        }
    }

    private fun request(spec: android.net.NetworkSpecifier, cb: ConnectivityManager.NetworkCallback) {
        val req = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI_AWARE)
            .setNetworkSpecifier(spec)
            .build()
        cm.requestNetwork(req, cb, main, 20_000)
    }

    private fun release(cb: ConnectivityManager.NetworkCallback) {
        try { cm.unregisterNetworkCallback(cb) } catch (_: Exception) {}
    }

    /// Ich verbinde: Bescheid geben, Datenverbindung anfordern, Bruecke bauen.
    private fun awareConnect(dev: String, done: (String?) -> Unit) {
        val s = sub
        val peer = awarePeers[dev]
        if (s == null || peer == null) return done(null)
        s.sendMessage(peer, ++msgId, "c".toByteArray())
        var answered = false
        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onCapabilitiesChanged(net: Network, caps: NetworkCapabilities) {
                if (answered) return
                val info = caps.transportInfo as? WifiAwareNetworkInfo ?: return
                val addr = info.peerIpv6Addr ?: return
                if (info.port <= 0) return
                answered = true
                val self = this
                loopbackFor({ net.socketFactory.createSocket(addr, info.port) }, { release(self) }, done)
            }

            override fun onUnavailable() {
                if (!answered) done(null)
                answered = true
            }
        }
        val spec = WifiAwareNetworkSpecifier.Builder(s, peer).setPskPassphrase(PSK).build()
        request(spec, cb)
    }

    /// Der andere verbindet: Datenverbindung annehmen, Port mitteilen.
    private fun awareRespond(peer: PeerHandle) {
        val p = pub ?: return
        val server = try { ServerSocket(0) } catch (_: Exception) { return }
        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onLost(net: Network) {
                try { server.close() } catch (_: Exception) {}
            }
        }
        val spec = WifiAwareNetworkSpecifier.Builder(p, peer)
            .setPskPassphrase(PSK).setPort(server.localPort).build()
        request(spec, cb)
        acceptInto(server) { release(cb) }
    }

    // ---------------------------------------------------------- Wi-Fi Direct

    private val p2p: WifiP2pManager?
        get() = ctx.getSystemService(Context.WIFI_P2P_SERVICE) as WifiP2pManager?
    private var channel: WifiP2pManager.Channel? = null
    private var p2pReceiver: BroadcastReceiver? = null
    private var ownGroup: Pair<String, String>? = null
    private var service: WifiP2pDnsSdServiceInfo? = null
    private var joining: ((String?) -> Unit)? = null
    private var joinPort = 0
    private var joined = false

    /// Gefundene Gruppen: Kennung -> (Netzname, Passwort, Port).
    private val groups = HashMap<String, Triple<String, String, Int>>()

    private val nopListener = object : WifiP2pManager.ActionListener {
        override fun onSuccess() {}
        override fun onFailure(reason: Int) {}
    }

    private fun p2pStart() {
        val m = p2p ?: return
        if (channel == null) channel = m.initialize(ctx, Looper.getMainLooper(), null)
        val ch = channel ?: return
        if (p2pReceiver == null) {
            p2pReceiver = object : BroadcastReceiver() {
                override fun onReceive(c: Context?, i: Intent?) {
                    if (running && mode == "p2p") p2pConnectionChanged()
                }
            }
            ctx.registerReceiver(p2pReceiver, IntentFilter(WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION))
        }
        m.setDnsSdResponseListeners(ch, null) { _, rec, device ->
            val n = rec["n"] ?: return@setDnsSdResponseListeners
            val g = rec["g"] ?: return@setDnsSdResponseListeners
            val pw = rec["p"] ?: return@setDnsSdResponseListeners
            val port = rec["o"]?.toIntOrNull() ?: return@setDnsSdResponseListeners
            if (n == name) return@setDnsSdResponseListeners
            val dev = "p2p:${device.deviceAddress}"
            groups[dev] = Triple(g, pw, port)
            found(dev, n)
        }
        m.addServiceRequest(ch, WifiP2pDnsSdServiceRequest.newInstance(), nopListener)
        p2pApply()
        p2pDiscover()
    }

    private fun p2pDiscover() {
        val m = p2p ?: return
        val ch = channel ?: return
        if (lowPower) return
        m.discoverServices(ch, nopListener)
    }

    private fun p2pStop() {
        val m = p2p
        val ch = channel
        if (m != null && ch != null) {
            try {
                m.clearLocalServices(ch, nopListener)
                m.clearServiceRequests(ch, nopListener)
                m.removeGroup(ch, nopListener)
            } catch (_: Exception) {}
        }
        p2pReceiver?.let { try { ctx.unregisterReceiver(it) } catch (_: Exception) {} }
        p2pReceiver = null
        ownGroup = null
        service = null
        joined = false
        groups.clear()
    }

    /// Eigene Gruppe auf- oder abbauen und den Dienst (neu) ankuendigen.
    private fun p2pApply() {
        val m = p2p ?: return
        val ch = channel ?: return
        val show = !hidden && !lowPower && !joined
        service?.let { m.removeLocalService(ch, it, nopListener) }
        service = null
        if (!show) return
        val og = ownGroup
        if (og == null) {
            val suffix = (1..6).map { "0123456789abcdef"[rnd.nextInt(16)] }.joinToString("")
            val pw = (1..12).map { "abcdefghijkmnpqrstuvwxyz23456789"[rnd.nextInt(32)] }.joinToString("")
            val g = "DIRECT-og-$suffix"
            val cfg = WifiP2pConfig.Builder().setNetworkName(g).setPassphrase(pw).enablePersistentMode(false).build()
            m.createGroup(ch, cfg, object : WifiP2pManager.ActionListener {
                override fun onSuccess() {
                    ownGroup = g to pw
                    announce()
                }

                override fun onFailure(reason: Int) {
                    log("wi-fi direct: keine eigene gruppe ($reason)")
                }
            })
        } else {
            announce()
        }
    }

    private fun announce() {
        val m = p2p ?: return
        val ch = channel ?: return
        val (g, pw) = ownGroup ?: return
        val rec = mapOf("n" to name, "g" to g, "p" to pw, "o" to dartPort.toString())
        val s = WifiP2pDnsSdServiceInfo.newInstance(name, P2P_TYPE, rec)
        service = s
        m.addLocalService(ch, s, nopListener)
    }

    /// Ich verbinde: eigene Gruppe aufgeben (wenn niemand drin ist) und der
    /// des anderen beitreten. Danach TCP zu dessen Gruppenleiter.
    private fun p2pConnect(dev: String, done: (String?) -> Unit) {
        val m = p2p
        val ch = channel
        val g = groups[dev]
        if (m == null || ch == null || g == null || joining != null || joined) return done(null)
        m.requestGroupInfo(ch) { info ->
            if (info != null && info.isGroupOwner && info.clientList.isNotEmpty()) {
                log("wi-fi direct: andere sind bei mir, warte auf sie")
                done(null)
                return@requestGroupInfo
            }
            joining = done
            joinPort = g.third
            service?.let { m.removeLocalService(ch, it, nopListener) }
            service = null
            m.removeGroup(ch, object : WifiP2pManager.ActionListener {
                override fun onSuccess() = join()
                override fun onFailure(reason: Int) = join()

                fun join() {
                    ownGroup = null
                    val cfg = WifiP2pConfig.Builder().setNetworkName(g.first).setPassphrase(g.second).build()
                    m.connect(ch, cfg, object : WifiP2pManager.ActionListener {
                        override fun onSuccess() {}
                        override fun onFailure(reason: Int) = joinFailed()
                    })
                    main.postDelayed({ if (joining === done) joinFailed() }, 20_000)
                }
            })
        }
    }

    private fun joinFailed() {
        joining?.invoke(null)
        joining = null
        joined = false
        if (running) p2pApply()
    }

    private fun p2pConnectionChanged() {
        val m = p2p ?: return
        val ch = channel ?: return
        m.requestConnectionInfo(ch) { info ->
            if (info == null || !info.groupFormed) {
                if (joined) {
                    joined = false
                    if (running) main.postDelayed({ p2pApply() }, 3_000)
                }
                return@requestConnectionInfo
            }
            if (!info.isGroupOwner) {
                joined = true
                val host = info.groupOwnerAddress?.hostAddress
                val cb = joining
                joining = null
                if (cb != null) cb(if (host != null) "$host:$joinPort" else null)
            }
        }
    }
}
