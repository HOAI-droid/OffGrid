package app.offgrid.og_ble

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothGattServer
import android.bluetooth.BluetoothGattServerCallback
import android.bluetooth.BluetoothGattService
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.AdvertiseCallback
import android.bluetooth.le.AdvertiseData
import android.bluetooth.le.AdvertiseSettings
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import android.os.SystemClock
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.util.UUID

/**
 * OffGrid BLE-Transport fuer Android.
 *
 * Gleichzeitig Central (Scan + GATT-Client) und Peripheral (Werbung + GATT-Server).
 * Android kann den Werbe-Namen nicht frei setzen, darum steht `og` + Node-ID in den
 * Herstellerdaten (Testkennung 0xFFFF) der Scan-Antwort.
 *
 * Alle Ereignisse und aller Zustand laufen ueber den Main-Thread (`main.post`).
 * Android erlaubt pro GATT-Verbindung nur eine Operation gleichzeitig, darum
 * wartet jede Verbindung auf die Bestaetigung, bevor das naechste Stueck rausgeht.
 */
@SuppressLint("MissingPermission")
class OgBlePlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler,
    PluginRegistry.RequestPermissionsResultListener {

    companion object {
        val SVC: UUID = UUID.fromString("4F470001-2C7A-4B8E-9F3D-6F6666677264")
        val RX: UUID = UUID.fromString("4F470002-2C7A-4B8E-9F3D-6F6666677264")
        val TX: UUID = UUID.fromString("4F470003-2C7A-4B8E-9F3D-6F6666677264")
        val CCCD: UUID = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
        const val COMPANY_ID = 0xFFFF
        const val REQ = 0x4F47
        /// Ab so vielen Bytes pro Sekunde auf einer Verbindung: Turbo an.
        const val TURBO_BYTES = 2048
        /// So lange ohne viel Verkehr: Turbo wieder aus.
        const val TURBO_IDLE_MS = 3000L
    }

    private lateinit var ctx: Context
    private lateinit var methods: MethodChannel
    private lateinit var eventsCh: EventChannel
    private val main = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private var activity: Activity? = null
    private var binding: ActivityPluginBinding? = null
    /// WLAN ohne gemeinsames Netz (eigene Kanaele, siehe OgDirect).
    private var direct: OgDirect? = null
    /// Meshtastic-Funkgeraet (eigene Kanaele, siehe OgMeshtastic).
    private var meshtastic: OgMeshtastic? = null

    private var manager: BluetoothManager? = null
    private val adapter: BluetoothAdapter? get() = manager?.adapter
    private var server: BluetoothGattServer? = null
    private var txChar: BluetoothGattCharacteristic? = null
    private var advName = "og"
    /// Verschuettet-Modus: seltener werben/suchen, um tagelang durchzuhalten.
    private var lowPower = false
    /// App im Hintergrund: mittlere Stufe statt schnell (Akku, PROTOKOLL 6.1).
    private var balanced = false
    /// Schutzmodus: nicht werben, nur suchen.
    private var hidden = false
    /// Suchmodus fuer Retter: Funde nicht drosseln (Signalstaerke-Verlauf).
    private var fast = false
    private var running = false
    private var advertising = false
    private var scanning = false
    private var pendingStart = false
    private var nextLink = 1

    // Central-Seite
    private val found = HashMap<String, BluetoothDevice>()
    private val lastFound = HashMap<String, Long>()
    private val outLinks = HashMap<String, Int>()      // adresse -> link
    private val outGatt = HashMap<Int, BluetoothGatt>()
    private val connecting = HashSet<String>()

    // Peripheral-Seite
    private val inLinks = HashMap<String, Int>()
    private val inDevice = HashMap<Int, BluetoothDevice>()
    private val serverMtu = HashMap<String, Int>()
    private val mtuOf = HashMap<String, Int>()             // Client-Seite

    // Warteschlangen: pro Link hoechstens ein Stueck unterwegs
    private val queue = HashMap<Int, ArrayDeque<ByteArray>>()
    private val busy = HashSet<Int>()

    // Turbo: waehrend grosser Uebertragungen hohe Verbindungsprioritaet und 2M-PHY,
    // danach zurueck auf sparsam (PROTOKOLL 6.1.1)
    private val turbo = HashSet<Int>()
    private val winStart = HashMap<Int, Long>()
    private val winBytes = HashMap<Int, Int>()
    private val lastBulk = HashMap<Int, Long>()

    // ---------------------------------------------------------------- Flutter

    override fun onAttachedToEngine(b: FlutterPlugin.FlutterPluginBinding) {
        ctx = b.applicationContext
        manager = ctx.getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager?
        methods = MethodChannel(b.binaryMessenger, "offgrid/ble")
        methods.setMethodCallHandler(this)
        eventsCh = EventChannel(b.binaryMessenger, "offgrid/ble/events")
        eventsCh.setStreamHandler(this)
        ctx.registerReceiver(stateReceiver, IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED))
        direct = OgDirect(ctx, b.binaryMessenger)
        meshtastic = OgMeshtastic(ctx, b.binaryMessenger)
    }

    override fun onDetachedFromEngine(b: FlutterPlugin.FlutterPluginBinding) {
        stopAll()
        direct?.dispose()
        direct = null
        meshtastic?.dispose()
        meshtastic = null
        methods.setMethodCallHandler(null)
        eventsCh.setStreamHandler(null)
        try { ctx.unregisterReceiver(stateReceiver) } catch (_: Exception) {}
    }

    override fun onAttachedToActivity(b: ActivityPluginBinding) {
        activity = b.activity
        binding = b
        b.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()
    override fun onReattachedToActivityForConfigChanges(b: ActivityPluginBinding) = onAttachedToActivity(b)
    override fun onDetachedFromActivity() {
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
        activity = null
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        emitState()
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    private fun emit(m: Map<String, Any?>) {
        main.post { sink?.success(m) }
    }

    private fun log(s: String) = emit(mapOf("e" to "log", "text" to "android: $s"))

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                advName = call.argument<String>("name") ?: "og"
                running = true
                if (hasPermissions()) {
                    startAll()
                    // aeltere Installation: WLAN-direkt-Rechte noch nie gefragt
                    if (extra().any { ctx.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }) {
                        activity?.requestPermissions(extra(), REQ + 1)
                    }
                } else requestPermissions()
                result.success(null)
            }
            "openSettings" -> {
                val bt = call.argument<Boolean>("bluetooth") ?: false
                val a = activity
                val i = if (bt) Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE)
                else Intent(
                    android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    android.net.Uri.fromParts("package", ctx.packageName, null),
                )
                try {
                    if (a != null) a.startActivity(i)
                    else ctx.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                } catch (_: Exception) {
                    // z. B. fehlende Berechtigung fuer den Einschalt-Dialog: Bluetooth-Einstellungen
                    try {
                        ctx.startActivity(
                            Intent(android.provider.Settings.ACTION_BLUETOOTH_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                        )
                    } catch (_: Exception) {}
                }
                result.success(null)
            }
            "advertise" -> {
                advName = call.argument<String>("name") ?: advName
                lowPower = call.argument<Boolean>("lowPower") ?: false
                hidden = call.argument<Boolean>("hidden") ?: false
                fast = call.argument<Boolean>("fast") ?: false
                balanced = call.argument<Boolean>("balanced") ?: false
                if (running && adapter?.isEnabled == true && hasPermissions()) {
                    try {
                        if (advertising) adapter?.bluetoothLeAdvertiser?.stopAdvertising(advCb)
                        if (scanning) adapter?.bluetoothLeScanner?.stopScan(scanCb)
                    } catch (_: Exception) {}
                    advertising = false
                    scanning = false
                    startAdvertising()
                    startScan()
                }
                result.success(null)
            }
            "background" -> {
                if (call.argument<Boolean>("on") == true) {
                    OgMeshService.start(
                        ctx,
                        call.argument<String>("title") ?: "OffGrid",
                        call.argument<String>("text") ?: "",
                    )
                } else {
                    OgMeshService.stop(ctx)
                }
                result.success(null)
            }
            "notifyAllow" -> {
                // wird beim Start zusammen mit Bluetooth erfragt (Android 13+)
                result.success(
                    Build.VERSION.SDK_INT < 33 ||
                        ctx.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED,
                )
            }
            "notify" -> {
                OgMeshService.message(
                    ctx,
                    call.argument<String>("thread") ?: "offgrid",
                    call.argument<String>("title") ?: "OffGrid",
                    call.argument<String>("text") ?: "",
                )
                result.success(null)
            }
            "notifyClear" -> {
                OgMeshService.clearMessages(ctx)
                result.success(null)
            }
            "stop" -> {
                running = false
                stopAll()
                result.success(null)
            }
            "connect" -> {
                call.argument<String>("device")?.let { connect(it) }
                result.success(null)
            }
            "disconnect" -> {
                call.argument<Int>("link")?.let { l -> outGatt[l]?.disconnect() }
                result.success(null)
            }
            "send" -> {
                val link = call.argument<Int>("link")
                val data = call.argument<ByteArray>("data")
                if (link != null && data != null) {
                    queue.getOrPut(link) { ArrayDeque() }.addLast(data)
                    noteSend(link, data.size)
                    flush(link)
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    // ---------------------------------------------------------- Berechtigungen

    private fun needed(): Array<String> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) arrayOf(
            Manifest.permission.BLUETOOTH_SCAN,
            Manifest.permission.BLUETOOTH_CONNECT,
            Manifest.permission.BLUETOOTH_ADVERTISE,
        ) else arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)

    private fun hasPermissions() = needed().all {
        ctx.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestPermissions() {
        val a = activity
        if (a == null) {
            emit(mapOf("e" to "state", "state" to "unauthorized"))
            return
        }
        pendingStart = true
        a.requestPermissions(needed() + extra(), REQ)
    }

    /// Nicht zwingend: Benachrichtigung fuer den Hintergrund-Dienst (Android 13+)
    /// und WLAN ohne gemeinsames Netz (13+: Geraete in der Naehe, davor Standort).
    private fun extra(): Array<String> = when {
            Build.VERSION.SDK_INT >= 33 -> arrayOf(
                Manifest.permission.POST_NOTIFICATIONS,
                Manifest.permission.NEARBY_WIFI_DEVICES,
            )
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
            else -> arrayOf()
        }

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, res: IntArray): Boolean {
        if (code == REQ + 1) {
            direct?.retry()
            return true
        }
        if (code != REQ) return false
        direct?.retry()
        if (pendingStart && hasPermissions()) {
            pendingStart = false
            startAll()
        } else {
            emit(mapOf("e" to "state", "state" to "unauthorized"))
        }
        return true
    }

    // ------------------------------------------------------------------ Zustand

    private val stateReceiver = object : BroadcastReceiver() {
        override fun onReceive(c: Context?, i: Intent?) {
            emitState()
            if (adapter?.isEnabled == true) {
                if (running && hasPermissions()) startAll()
            } else {
                advertising = false
                scanning = false
                server = null
                dropAllLinks()
            }
        }
    }

    private fun emitState() {
        val a = adapter
        val st = when {
            a == null -> "unsupported"
            !hasPermissions() -> "unauthorized"
            a.isEnabled -> "on"
            else -> "off"
        }
        emit(mapOf("e" to "state", "state" to st))
    }

    private fun startAll() {
        val a = adapter ?: return
        emitState()
        if (!a.isEnabled) return
        openServer()
        startAdvertising()
        startScan()
    }

    private fun stopAll() {
        try {
            if (scanning) adapter?.bluetoothLeScanner?.stopScan(scanCb)
            if (advertising) adapter?.bluetoothLeAdvertiser?.stopAdvertising(advCb)
        } catch (_: Exception) {}
        scanning = false
        advertising = false
        outGatt.values.forEach { it.disconnect(); it.close() }
        server?.close()
        server = null
        dropAllLinks()
    }

    private fun dropAllLinks() {
        (outLinks.values + inLinks.values).forEach { emit(mapOf("e" to "down", "link" to it)) }
        outLinks.clear(); outGatt.clear(); inLinks.clear(); inDevice.clear()
        queue.clear(); busy.clear(); connecting.clear()
        turbo.clear(); winStart.clear(); winBytes.clear(); lastBulk.clear()
    }

    // ------------------------------------------------------------------ Turbo

    private val le2m: Boolean
        get() = Build.VERSION.SDK_INT >= 26 && adapter?.isLe2MPhySupported == true

    private fun linkAlive(link: Int) = outGatt.containsKey(link) || inDevice.containsKey(link)

    /// Viel zu senden (mehr als TURBO_BYTES in einer Sekunde): Turbo an.
    private fun noteSend(link: Int, n: Int) {
        val now = SystemClock.uptimeMillis()
        if (now - (winStart[link] ?: 0L) > 1000L) {
            winStart[link] = now
            winBytes[link] = 0
        }
        val sum = (winBytes[link] ?: 0) + n
        winBytes[link] = sum
        if (sum < TURBO_BYTES) return
        lastBulk[link] = now
        if (turbo.add(link)) {
            setSpeed(link, true)
            main.postDelayed({ turboOff(link) }, TURBO_IDLE_MS)
        }
    }

    private fun turboOff(link: Int) {
        if (!turbo.contains(link)) return
        if (!linkAlive(link)) {
            turbo.remove(link); winStart.remove(link); winBytes.remove(link); lastBulk.remove(link)
            return
        }
        val idle = SystemClock.uptimeMillis() - (lastBulk[link] ?: 0L)
        if (idle < TURBO_IDLE_MS || (queue[link]?.size ?: 0) > 0) {
            main.postDelayed({ turboOff(link) }, TURBO_IDLE_MS)
            return
        }
        turbo.remove(link)
        setSpeed(link, false)
    }

    /// Verbindungsprioritaet kann nur die Seite setzen, die verbunden hat (Central);
    /// die PHY beide.
    private fun setSpeed(link: Int, fast: Boolean) {
        try {
            val phy = if (fast) BluetoothDevice.PHY_LE_2M_MASK else BluetoothDevice.PHY_LE_1M_MASK
            val g = outGatt[link]
            if (g != null) {
                g.requestConnectionPriority(
                    if (fast) BluetoothGatt.CONNECTION_PRIORITY_HIGH else BluetoothGatt.CONNECTION_PRIORITY_BALANCED,
                )
                if (Build.VERSION.SDK_INT >= 26 && le2m) {
                    g.setPreferredPhy(phy, phy, BluetoothDevice.PHY_OPTION_NO_PREFERRED)
                }
            } else {
                val d = inDevice[link] ?: return
                if (Build.VERSION.SDK_INT >= 26 && le2m) {
                    server?.setPreferredPhy(d, phy, phy, BluetoothDevice.PHY_OPTION_NO_PREFERRED)
                }
            }
            log(if (fast) "turbo an (link $link${if (le2m) ", 2M" else ""})" else "turbo aus (link $link)")
        } catch (e: Exception) {
            log("turbo: ${e.message}")
        }
    }

    private fun newLink() = nextLink++

    // ------------------------------------------------------- Peripheral (Server)

    private fun openServer() {
        if (server != null) return
        val s = manager?.openGattServer(ctx, serverCb) ?: return
        val svc = BluetoothGattService(SVC, BluetoothGattService.SERVICE_TYPE_PRIMARY)
        val rx = BluetoothGattCharacteristic(
            RX,
            BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE or BluetoothGattCharacteristic.PROPERTY_WRITE,
            BluetoothGattCharacteristic.PERMISSION_WRITE,
        )
        val tx = BluetoothGattCharacteristic(
            TX,
            BluetoothGattCharacteristic.PROPERTY_NOTIFY,
            BluetoothGattCharacteristic.PERMISSION_READ,
        )
        tx.addDescriptor(
            BluetoothGattDescriptor(
                CCCD,
                BluetoothGattDescriptor.PERMISSION_READ or BluetoothGattDescriptor.PERMISSION_WRITE,
            )
        )
        svc.addCharacteristic(rx)
        svc.addCharacteristic(tx)
        txChar = tx
        s.addService(svc)
        server = s
    }

    private fun startAdvertising() {
        if (advertising || hidden) return
        val adv = adapter?.bluetoothLeAdvertiser ?: run { log("werben nicht moeglich"); return }
        val settings = AdvertiseSettings.Builder()
            .setAdvertiseMode(
                if (lowPower && !fast) AdvertiseSettings.ADVERTISE_MODE_LOW_POWER
                else if (balanced && !fast) AdvertiseSettings.ADVERTISE_MODE_BALANCED
                else AdvertiseSettings.ADVERTISE_MODE_LOW_LATENCY
            )
            // auch im Sparmodus volle Sendeleistung: Reichweite durch Truemmer zaehlt
            .setTxPowerLevel(AdvertiseSettings.ADVERTISE_TX_POWER_HIGH)
            .setConnectable(true)
            .build()
        val data = AdvertiseData.Builder()
            .addServiceUuid(ParcelUuid(SVC))
            .setIncludeDeviceName(false)
            .build()
        val resp = AdvertiseData.Builder()
            .addManufacturerData(COMPANY_ID, advName.toByteArray(Charsets.US_ASCII))
            .setIncludeDeviceName(false)
            .build()
        adv.startAdvertising(settings, data, resp, advCb)
        advertising = true
    }

    private val advCb = object : AdvertiseCallback() {
        override fun onStartFailure(errorCode: Int) {
            advertising = false
            log("werben fehlgeschlagen: $errorCode")
        }
    }

    private val serverCb = object : BluetoothGattServerCallback() {
        override fun onConnectionStateChange(d: BluetoothDevice, status: Int, newState: Int) {
            if (newState == BluetoothProfile.STATE_DISCONNECTED) main.post {
                inLinks.remove(d.address)?.let { l ->
                    inDevice.remove(l); queue.remove(l); busy.remove(l)
                    emit(mapOf("e" to "down", "link" to l))
                }
                serverMtu.remove(d.address)
            }
        }

        override fun onMtuChanged(d: BluetoothDevice, mtu: Int) {
            main.post { serverMtu[d.address] = mtu }
        }

        override fun onDescriptorWriteRequest(
            d: BluetoothDevice, requestId: Int, desc: BluetoothGattDescriptor,
            prepared: Boolean, responseNeeded: Boolean, offset: Int, value: ByteArray?,
        ) {
            if (responseNeeded) server?.sendResponse(d, requestId, BluetoothGatt.GATT_SUCCESS, 0, null)
            if (desc.uuid != CCCD || desc.characteristic.uuid != TX) return
            val on = value != null && value.isNotEmpty() && (value[0].toInt() and 1) == 1
            main.post {
                if (on && inLinks[d.address] == null) {
                    val l = newLink()
                    inLinks[d.address] = l
                    inDevice[l] = d
                    val chunk = (serverMtu[d.address] ?: 23) - 3
                    emit(mapOf("e" to "up", "link" to l, "chunk" to chunk, "device" to d.address, "central" to false))
                } else if (!on) {
                    inLinks.remove(d.address)?.let { l ->
                        inDevice.remove(l); queue.remove(l); busy.remove(l)
                        emit(mapOf("e" to "down", "link" to l))
                    }
                }
            }
        }

        override fun onCharacteristicWriteRequest(
            d: BluetoothDevice, requestId: Int, ch: BluetoothGattCharacteristic,
            prepared: Boolean, responseNeeded: Boolean, offset: Int, value: ByteArray?,
        ) {
            if (responseNeeded) server?.sendResponse(d, requestId, BluetoothGatt.GATT_SUCCESS, 0, null)
            if (ch.uuid != RX || value == null) return
            main.post {
                inLinks[d.address]?.let { l -> emit(mapOf("e" to "data", "link" to l, "data" to value)) }
            }
        }

        override fun onNotificationSent(d: BluetoothDevice, status: Int) {
            main.post {
                inLinks[d.address]?.let { l -> busy.remove(l); flush(l) }
            }
        }
    }

    // ------------------------------------------------------------ Central (Client)

    private fun startScan() {
        if (scanning) return
        val sc = adapter?.bluetoothLeScanner ?: return
        val filter = ScanFilter.Builder().setServiceUuid(ParcelUuid(SVC)).build()
        val settings = ScanSettings.Builder().setScanMode(
            if (lowPower && !fast) ScanSettings.SCAN_MODE_LOW_POWER
            else if (balanced && !fast) ScanSettings.SCAN_MODE_BALANCED
            else ScanSettings.SCAN_MODE_LOW_LATENCY
        ).build()
        sc.startScan(listOf(filter), settings, scanCb)
        scanning = true
    }

    private val scanCb = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, r: ScanResult) {
            main.post { onFound(r) }
        }

        override fun onBatchScanResults(results: MutableList<ScanResult>) {
            main.post { results.forEach { onFound(it) } }
        }

        override fun onScanFailed(errorCode: Int) {
            scanning = false
            log("suchen fehlgeschlagen: $errorCode")
        }
    }

    private fun onFound(r: ScanResult) {
        val addr = r.device.address
        val now = System.currentTimeMillis()
        if (now - (lastFound[addr] ?: 0) < (if (fast) 250 else 2000)) return
        lastFound[addr] = now
        found[addr] = r.device
        val rec = r.scanRecord
        // iOS: lokaler Name; Android: Herstellerdaten
        val name = rec?.deviceName
            ?: rec?.getManufacturerSpecificData(COMPANY_ID)?.toString(Charsets.US_ASCII)
        emit(mapOf("e" to "found", "device" to addr, "name" to name, "rssi" to r.rssi))
    }

    private fun connect(addr: String) {
        val d = found[addr] ?: return
        if (outLinks.containsKey(addr) || !connecting.add(addr)) return
        d.connectGatt(ctx, false, gattCb, BluetoothDevice.TRANSPORT_LE)
    }

    private fun closeOut(g: BluetoothGatt) {
        val addr = g.device.address
        connecting.remove(addr)
        outLinks.remove(addr)?.let { l ->
            outGatt.remove(l); queue.remove(l); busy.remove(l)
            emit(mapOf("e" to "down", "link" to l))
        }
        g.close()
    }

    private val gattCb = object : BluetoothGattCallback() {
        override fun onConnectionStateChange(g: BluetoothGatt, status: Int, newState: Int) {
            main.post {
                if (newState == BluetoothProfile.STATE_CONNECTED && status == BluetoothGatt.GATT_SUCCESS) {
                    // groessere Stuecke aushandeln, danach Dienste suchen
                    if (!g.requestMtu(517)) g.discoverServices()
                } else {
                    closeOut(g)
                }
            }
        }

        override fun onMtuChanged(g: BluetoothGatt, mtu: Int, status: Int) {
            main.post {
                if (status == BluetoothGatt.GATT_SUCCESS) mtuOf[g.device.address] = mtu
                g.discoverServices()
            }
        }

        override fun onServicesDiscovered(g: BluetoothGatt, status: Int) {
            main.post {
                val tx = g.getService(SVC)?.getCharacteristic(TX)
                val d = tx?.getDescriptor(CCCD)
                if (tx == null || d == null || g.getService(SVC)?.getCharacteristic(RX) == null) {
                    g.disconnect(); return@post
                }
                g.setCharacteristicNotification(tx, true)
                writeDescriptor(g, d, BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE)
            }
        }

        override fun onDescriptorWrite(g: BluetoothGatt, d: BluetoothGattDescriptor, status: Int) {
            main.post {
                val addr = g.device.address
                connecting.remove(addr)
                if (status != BluetoothGatt.GATT_SUCCESS || outLinks.containsKey(addr)) return@post
                val l = newLink()
                outLinks[addr] = l
                outGatt[l] = g
                val chunk = mtuOf[addr]?.let { it - 3 } ?: 20
                emit(mapOf("e" to "up", "link" to l, "chunk" to chunk, "device" to addr, "central" to true))
                g.readRemoteRssi()
            }
        }

        override fun onCharacteristicChanged(g: BluetoothGatt, ch: BluetoothGattCharacteristic, value: ByteArray) {
            main.post {
                if (ch.uuid != TX) return@post
                outLinks[g.device.address]?.let { l -> emit(mapOf("e" to "data", "link" to l, "data" to value)) }
            }
        }

        @Deprecated("vor Android 13")
        override fun onCharacteristicChanged(g: BluetoothGatt, ch: BluetoothGattCharacteristic) {
            @Suppress("DEPRECATION")
            val v = ch.value ?: return
            onCharacteristicChanged(g, ch, v.copyOf())
        }

        override fun onCharacteristicWrite(g: BluetoothGatt, ch: BluetoothGattCharacteristic, status: Int) {
            main.post {
                outLinks[g.device.address]?.let { l -> busy.remove(l); flush(l) }
            }
        }

        override fun onReadRemoteRssi(g: BluetoothGatt, rssi: Int, status: Int) {
            main.post {
                outLinks[g.device.address]?.let { l ->
                    emit(mapOf("e" to "rssi", "link" to l, "rssi" to rssi))
                    main.postDelayed({ if (outGatt[l] === g) g.readRemoteRssi() }, 5000)
                }
            }
        }
    }


    @Suppress("DEPRECATION")
    private fun writeDescriptor(g: BluetoothGatt, d: BluetoothGattDescriptor, v: ByteArray) {
        if (Build.VERSION.SDK_INT >= 33) {
            g.writeDescriptor(d, v)
        } else {
            d.value = v
            g.writeDescriptor(d)
        }
    }

    // ------------------------------------------------------------------ Senden

    @Suppress("DEPRECATION")
    private fun flush(link: Int) {
        if (busy.contains(link)) return
        val q = queue[link] ?: return
        val data = q.firstOrNull() ?: return
        val g = outGatt[link]
        val ok: Boolean
        if (g != null) {
            val rx = g.getService(SVC)?.getCharacteristic(RX) ?: return
            ok = if (Build.VERSION.SDK_INT >= 33) {
                g.writeCharacteristic(rx, data, BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE) ==
                    BluetoothGatt.GATT_SUCCESS
            } else {
                rx.writeType = BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE
                rx.value = data
                g.writeCharacteristic(rx)
            }
        } else {
            val d = inDevice[link]
            val s = server
            val tx = txChar
            if (d == null || s == null || tx == null) {
                queue.remove(link); return
            }
            ok = if (Build.VERSION.SDK_INT >= 33) {
                s.notifyCharacteristicChanged(d, tx, false, data) == BluetoothGatt.GATT_SUCCESS
            } else {
                tx.value = data
                s.notifyCharacteristicChanged(d, tx, false)
            }
        }
        if (ok) {
            q.removeFirst()
            busy.add(link)
        } else {
            // Puffer voll: kurz warten und neu versuchen
            main.postDelayed({ flush(link) }, 20)
        }
    }
}
