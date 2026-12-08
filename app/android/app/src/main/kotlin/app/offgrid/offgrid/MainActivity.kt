package app.offgrid.offgrid

import android.Manifest
import android.annotation.TargetApi
import android.content.Context
import android.content.pm.PackageManager
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * App weitergeben (siehe lib/net/share_server.dart):
 *  - apkPath: Pfad der installierten APK, die das Handy an andere ausliefert
 *  - hotspotStart / hotspotStop: eigenes WLAN ohne Internet (LocalOnlyHotspot,
 *    ab Android 8). Name und Passwort vergibt das System; die App zeigt sie als QR-Code.
 */
class MainActivity : FlutterActivity() {
    private var hotspot: WifiManager.LocalOnlyHotspotReservation? = null

    companion object {
        /**
         * Eine Engine fuer die ganze Laufzeit des Prozesses: Wird die App weggewischt,
         * bleibt sie (mit Mesh, Bluetooth und Verschuettet-Modus) am Leben, solange der
         * Vordergrund-Dienst laeuft. Beim naechsten Oeffnen haengt sich die Ansicht wieder an.
         */
        private var engine: FlutterEngine? = null
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine =
        engine ?: FlutterEngine(context.applicationContext).also { engine = it }

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "offgrid/share").setMethodCallHandler { call, result ->
            when (call.method) {
                "apkPath" -> result.success(applicationInfo.sourceDir)
                "hotspotStart" -> if (Build.VERSION.SDK_INT >= 26) startHotspot(result) else result.error("old", "hotspot needs android 8", null)
                "hotspotStop" -> {
                    if (Build.VERSION.SDK_INT >= 26) hotspot?.close()
                    hotspot = null
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun missingPermission(): String? {
        val p = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.NEARBY_WIFI_DEVICES else Manifest.permission.ACCESS_FINE_LOCATION
        if (checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED) return null
        requestPermissions(arrayOf(p), 4711)
        return p
    }

    @TargetApi(26)
    private fun startHotspot(result: MethodChannel.Result) {
        hotspot?.let {
            result.success(info(it))
            return
        }
        missingPermission()?.let {
            result.error("permission", it, null)
            return
        }
        val wifi = applicationContext.getSystemService(WIFI_SERVICE) as WifiManager
        var answered = false
        try {
            wifi.startLocalOnlyHotspot(object : WifiManager.LocalOnlyHotspotCallback() {
                override fun onStarted(r: WifiManager.LocalOnlyHotspotReservation) {
                    hotspot = r
                    if (!answered) { answered = true; result.success(info(r)) }
                }

                override fun onStopped() {
                    hotspot = null
                }

                override fun onFailed(reason: Int) {
                    // 3 = WLAN-Hotspot laeuft schon (vom Nutzer eingeschaltet)
                    if (!answered) { answered = true; result.error("failed", "$reason", null) }
                }
            }, Handler(Looper.getMainLooper()))
        } catch (e: Exception) {
            if (!answered) { answered = true; result.error("failed", e.message, null) }
        }
    }

    @TargetApi(26)
    @Suppress("DEPRECATION")
    private fun info(r: WifiManager.LocalOnlyHotspotReservation): Map<String, String?> =
        if (Build.VERSION.SDK_INT >= 30) {
            val c = r.softApConfiguration
            mapOf("ssid" to c.ssid, "password" to c.passphrase)
        } else {
            val c = r.wifiConfiguration
            mapOf("ssid" to c?.SSID, "password" to c?.preSharedKey)
        }

    override fun onDestroy() {
        if (Build.VERSION.SDK_INT >= 26) hotspot?.close()
        hotspot = null
        super.onDestroy()
    }
}
