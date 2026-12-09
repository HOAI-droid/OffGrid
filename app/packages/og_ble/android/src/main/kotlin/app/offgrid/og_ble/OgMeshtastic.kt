package app.offgrid.og_ble

import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

/**
 * Bluetooth-Verbindung zu einem Meshtastic-Funkgeraet (dessen Schnittstelle fuer
 * Handy-Apps). Bewegt nur rohe Protobuf-Nachrichten, alles andere macht Dart
 * (lib/net/meshtastic.dart):
 *  * `write` schreibt eine ToRadio-Nachricht (mit Antwort),
 *  * danach und bei jeder FromNum-Benachrichtigung wird FromRadio gelesen, bis
 *    es leer ist; jede Nachricht geht als `data` (link 1) an Dart.
 *
 * Android erlaubt pro Verbindung nur eine GATT-Operation gleichzeitig, darum
 * laufen alle Operationen nacheinander durch [ops]. Das Koppeln (PIN) macht
 * das System von selbst, sobald ein geschuetztes Merkmal gelesen wird.
 */
@SuppressLint("MissingPermission")
class OgMeshtastic(private val ctx: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        val SVC: UUID = UUID.fromString("6ba1b218-15a8-461f-9fa8-5dcae273eafd")
        val TO_RADIO: UUID = UUID.fromString("f75c76d2-129e-4dad-a1dd-7866124401e7")
        val FROM_RADIO: UUID = UUID.fromString("2c55e69e-4993-11ed-b878-0242ac120002")
        val FROM_NUM: UUID = UUID.fromString("ed9da18c-a800-4f66-a670-aa7547e34453")
        val CCCD: UUID = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
    }

    private val main = Handler(Looper.getMainLooper())
    private val methods = MethodChannel(messenger, "offgrid/meshtastic")
    private val eventsCh = EventChannel(messenger, "offgrid/meshtastic/events")
    private var sink: EventChannel.EventSink? = null
    private val manager = ctx.getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager?

    private var scanning = false
    private val found = HashMap<String, BluetoothDevice>()
    private val lastFound = HashMap<String, Long>()

    private var gatt: BluetoothGatt? = null
    private var up = false
    private var mtu = 23
    private var notifyTries = 0

    /// GATT-Operationen nacheinander: jede gibt true zurueck, wenn sie gestartet wurde.
    private val ops = ArrayDeque<() -> Boolean>()
    private var busy = false
    private var draining = false

    init {
        methods.setMethodCallHandler(this)
        eventsCh.setStreamHandler(this)
    }

    fun dispose() {
        stopScan()
        close()
        methods.setMethodCallHandler(null)
        eventsCh.setStreamHandler(null)
        try { ctx.unregisterReceiver(bondReceiver) } catch (_: Exception) {}
    }

    override fun onListen(arguments: Any?, e: EventChannel.EventSink?) { sink = e }
    override fun onCancel(arguments: Any?) { sink = null }

    private fun emit(m: Map<String, Any?>) = main.post { sink?.success(m) }
    private fun log(s: String) = emit(mapOf("e" to "log", "text" to "meshtastic: $s"))

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "scan" -> {
                    if (call.argument<Boolean>("on") == true) startScan() else stopScan()
                    result.success(null)
                }
                "connect" -> {
                    connect(call.argument<String>("device") ?: "")
                    result.success(null)
                }
                "disconnect" -> {
                    close()
                    result.success(null)
                }
                "write" -> {
                    val d = call.argument<ByteArray>("data")
                    if (d != null) write(d)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: SecurityException) {
            result.error("perm", "bluetooth nicht erlaubt", null)
        }
    }

    // ------------------------------------------------------------------ Suche

    private fun startScan() {
        val s = manager?.adapter?.bluetoothLeScanner ?: run { log("kein bluetooth"); return }
        if (scanning) return
        scanning = true
        found.clear()
        val f = ScanFilter.Builder().setServiceUuid(ParcelUuid(SVC)).build()
        val set = ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build()
        s.startScan(listOf(f), set, scanCb)
        // nicht ewig suchen
        main.postDelayed({ if (scanning) stopScan() }, 60_000)
    }

    private fun stopScan() {
        if (!scanning) return
        scanning = false
        try { manager?.adapter?.bluetoothLeScanner?.stopScan(scanCb) } catch (_: Exception) {}
    }

    private val scanCb = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, r: ScanResult) {
            main.post {
                val a = r.device.address
                val now = System.currentTimeMillis()
                found[a] = r.device
                if (now - (lastFound[a] ?: 0) < 1500) return@post
                lastFound[a] = now
                val n = r.scanRecord?.deviceName ?: r.device.name ?: a
                emit(mapOf("e" to "found", "device" to a, "name" to n, "rssi" to r.rssi))
            }
        }

        override fun onScanFailed(errorCode: Int) {
            scanning = false
            log("suche fehlgeschlagen ($errorCode)")
        }
    }

    // -------------------------------------------------------------- Verbinden

    private fun connect(addr: String) {
        close()
        stopScan()
        val a = manager?.adapter ?: return
        val d = found[addr] ?: try { a.getRemoteDevice(addr) } catch (_: Exception) { null }
        if (d == null) { emit(mapOf("e" to "down", "link" to 1)); return }
        notifyTries = 0
        gatt = d.connectGatt(ctx, false, cb, BluetoothDevice.TRANSPORT_LE)
    }

    private fun close() {
        val g = gatt ?: return
        gatt = null
        ops.clear(); busy = false; draining = false
        try { g.disconnect() } catch (_: Exception) {}
        try { g.close() } catch (_: Exception) {}
        if (up) {
            up = false
            emit(mapOf("e" to "down", "link" to 1))
        }
    }

    private fun lost(g: BluetoothGatt) {
        if (g !== gatt) { g.close(); return }
        gatt = null
        ops.clear(); busy = false; draining = false
        g.close()
        // auch wenn noch nicht "up": Dart soll wissen, dass es nicht geklappt hat
        up = false
        emit(mapOf("e" to "down", "link" to 1))
    }

    /// Nach dem Koppeln (PIN) die Benachrichtigung erneut einschalten.
    private val bondReceiver = object : BroadcastReceiver() {
        override fun onReceive(c: Context?, i: Intent?) {
            val g = gatt ?: return
            @Suppress("DEPRECATION")
            val d: BluetoothDevice? = i?.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
            if (d?.address != g.device.address) return
            if (i?.getIntExtra(BluetoothDevice.EXTRA_BOND_STATE, 0) == BluetoothDevice.BOND_BONDED && !up) {
                main.postDelayed({ if (gatt === g && !up) enableNotify(g) }, 500)
            }
        }
    }

    // erst hier: bondReceiver muss schon angelegt sein
    init {
        ctx.registerReceiver(bondReceiver, IntentFilter(BluetoothDevice.ACTION_BOND_STATE_CHANGED))
    }

    private val cb = object : BluetoothGattCallback() {
        override fun onConnectionStateChange(g: BluetoothGatt, status: Int, newState: Int) {
            main.post {
                if (newState == BluetoothProfile.STATE_CONNECTED && status == BluetoothGatt.GATT_SUCCESS) {
                    if (!g.requestMtu(512)) g.discoverServices()
                } else {
                    lost(g)
                }
            }
        }

        override fun onMtuChanged(g: BluetoothGatt, m: Int, status: Int) {
            main.post {
                if (status == BluetoothGatt.GATT_SUCCESS) mtu = m
                g.discoverServices()
            }
        }

        override fun onServicesDiscovered(g: BluetoothGatt, status: Int) {
            main.post {
                val s = g.getService(SVC)
                if (s?.getCharacteristic(TO_RADIO) == null || s.getCharacteristic(FROM_RADIO) == null ||
                    s.getCharacteristic(FROM_NUM) == null) {
                    log("kein meshtastic-dienst")
                    g.disconnect(); return@post
                }
                enableNotify(g)
            }
        }

        override fun onDescriptorWrite(g: BluetoothGatt, d: BluetoothGattDescriptor, status: Int) {
            main.post {
                if (g !== gatt || up) return@post
                if (status != BluetoothGatt.GATT_SUCCESS) {
                    // meist: noch nicht gekoppelt. Koppeln anstossen, der Empfaenger oben macht weiter.
                    if (g.device.bondState == BluetoothDevice.BOND_NONE) {
                        log("koppeln (pin)")
                        g.device.createBond()
                    } else if (++notifyTries < 5) {
                        main.postDelayed({ if (gatt === g && !up) enableNotify(g) }, 2000)
                    } else {
                        log("benachrichtigung geht nicht ($status)")
                        g.disconnect()
                    }
                    return@post
                }
                up = true
                emit(mapOf("e" to "up", "link" to 1, "chunk" to (mtu - 3), "device" to g.device.address, "central" to true))
            }
        }

        override fun onCharacteristicWrite(g: BluetoothGatt, ch: BluetoothGattCharacteristic, status: Int) {
            main.post {
                if (g !== gatt) return@post
                if (status != BluetoothGatt.GATT_SUCCESS) log("schreiben fehlgeschlagen ($status)")
                done()
                drain()
            }
        }

        override fun onCharacteristicRead(g: BluetoothGatt, ch: BluetoothGattCharacteristic, value: ByteArray, status: Int) {
            main.post { onRead(g, value, status) }
        }

        @Deprecated("vor Android 13")
        override fun onCharacteristicRead(g: BluetoothGatt, ch: BluetoothGattCharacteristic, status: Int) {
            @Suppress("DEPRECATION")
            val v = ch.value?.copyOf() ?: ByteArray(0)
            main.post { onRead(g, v, status) }
        }

        override fun onCharacteristicChanged(g: BluetoothGatt, ch: BluetoothGattCharacteristic, value: ByteArray) {
            main.post { if (g === gatt && ch.uuid == FROM_NUM) drain() }
        }

        @Deprecated("vor Android 13")
        override fun onCharacteristicChanged(g: BluetoothGatt, ch: BluetoothGattCharacteristic) {
            main.post { if (g === gatt && ch.uuid == FROM_NUM) drain() }
        }
    }

    @Suppress("DEPRECATION")
    private fun enableNotify(g: BluetoothGatt) {
        val ch = g.getService(SVC)?.getCharacteristic(FROM_NUM) ?: return
        val d = ch.getDescriptor(CCCD) ?: return
        g.setCharacteristicNotification(ch, true)
        val v = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
        if (Build.VERSION.SDK_INT >= 33) g.writeDescriptor(d, v) else { d.value = v; g.writeDescriptor(d) }
    }

    // ------------------------------------------------- Lesen und Schreiben

    private fun run() {
        if (busy) return
        while (ops.isNotEmpty()) {
            val op = ops.removeFirst()
            if (op()) { busy = true; return }
        }
    }

    private fun done() {
        busy = false
        run()
    }

    @Suppress("DEPRECATION")
    private fun write(data: ByteArray) {
        ops.addLast {
            val g = gatt ?: return@addLast false
            val ch = g.getService(SVC)?.getCharacteristic(TO_RADIO) ?: return@addLast false
            if (Build.VERSION.SDK_INT >= 33) {
                g.writeCharacteristic(ch, data, BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT) == BluetoothGatt.GATT_SUCCESS
            } else {
                ch.writeType = BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
                ch.value = data
                g.writeCharacteristic(ch)
            }
        }
        run()
    }

    /// FromRadio lesen, bis es leer ist.
    private fun drain() {
        if (draining) return
        draining = true
        queueRead()
    }

    private fun queueRead() {
        ops.addLast {
            val g = gatt ?: return@addLast false
            val ch = g.getService(SVC)?.getCharacteristic(FROM_RADIO) ?: return@addLast false
            val ok = g.readCharacteristic(ch)
            if (!ok) draining = false
            ok
        }
        run()
    }

    private fun onRead(g: BluetoothGatt, v: ByteArray, status: Int) {
        if (g !== gatt) return
        if (status == BluetoothGatt.GATT_SUCCESS && v.isNotEmpty()) {
            emit(mapOf("e" to "data", "link" to 1, "data" to v))
            done()
            queueRead()
        } else {
            draining = false
            done()
        }
    }
}
