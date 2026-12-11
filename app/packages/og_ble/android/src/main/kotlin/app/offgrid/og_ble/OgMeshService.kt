package app.offgrid.og_ble

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Vordergrund-Dienst: haelt die App am Leben, waehrend sie im Hintergrund
 * weiterfunkt (Nachrichten weiterleiten, Verschuettet-Modus). Ohne ihn beendet
 * Android die App nach einiger Zeit. Er selbst tut nichts ausser der dauerhaften
 * Benachrichtigung; Bluetooth laeuft weiter im Plugin.
 */
class OgMeshService : Service() {

    companion object {
        const val CHANNEL = "offgrid_mesh"
        const val ID = 0x4F47
        const val EXTRA_TITLE = "title"
        const val EXTRA_TEXT = "text"

        /** Starten oder den Text der Benachrichtigung aendern. */
        fun start(ctx: Context, title: String, text: String) {
            val i = Intent(ctx, OgMeshService::class.java)
                .putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_TEXT, text)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i) else ctx.startService(i)
        }

        fun stop(ctx: Context) {
            ctx.stopService(Intent(ctx, OgMeshService::class.java))
        }

        /** Kanal fuer neue Nachrichten (mit Ton), getrennt vom leisen Dienst-Hinweis. */
        const val MSG_CHANNEL = "offgrid_msg"
        private const val MSG_BASE = 0x4F48

        /** Mitteilung bei neuer Nachricht; gleiche [thread] ersetzt die vorige. */
        fun message(ctx: Context, thread: String, title: String, text: String) {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm.getNotificationChannel(MSG_CHANNEL) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(MSG_CHANNEL, "OffGrid", NotificationManager.IMPORTANCE_HIGH),
                )
            }
            val open = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
                PendingIntent.getActivity(
                    ctx, 1, it,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            }
            val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(ctx, MSG_CHANNEL)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(ctx).setPriority(Notification.PRIORITY_HIGH)
            }
            val n = b.setContentTitle(title)
                .setContentText(text)
                .setSmallIcon(ctx.applicationInfo.icon)
                .setAutoCancel(true)
                .setContentIntent(open)
                .build()
            try {
                nm.notify(MSG_BASE + (thread.hashCode() and 0xffff), n)
            } catch (_: SecurityException) {
                // keine Erlaubnis fuer Mitteilungen (Android 13+)
            }
        }

        /** Alle Nachrichten-Mitteilungen weg (App ist wieder vorne). */
        fun clearMessages(ctx: Context) {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            for (n in nm.activeNotifications) {
                if (n.id != ID) nm.cancel(n.id)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "OffGrid"
        val text = intent?.getStringExtra(EXTRA_TEXT) ?: ""
        val n = build(title, text)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
            } else {
                startForeground(ID, n)
            }
        } catch (e: Exception) {
            // z. B. aus dem Hintergrund gestartet (Android 12+) oder Berechtigung fehlt
            stopSelf()
        }
        // vom System beendet: neu starten, sobald es geht
        return START_STICKY
    }

    private fun build(title: String, text: String): Notification {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm.getNotificationChannel(CHANNEL) == null) {
            // leise: keine Toene, kein Aufpoppen, nur der Hinweis in der Leiste
            val ch = NotificationChannel(CHANNEL, "OffGrid mesh", NotificationManager.IMPORTANCE_LOW)
            ch.setShowBadge(false)
            nm.createNotificationChannel(ch)
        }
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(
                this, 0, it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return b.setContentTitle(title)
            .setContentText(text)
            .setSmallIcon(applicationInfo.icon)
            .setOngoing(true)
            .setContentIntent(open)
            .build()
    }
}
