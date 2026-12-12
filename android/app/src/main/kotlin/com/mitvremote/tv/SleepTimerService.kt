package com.mitvremote.tv

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.ConsumerIrManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock

class SleepTimerService : Service() {

    companion object {
        const val ACTION_START = "com.mitvremote.tv.SLEEP_TIMER_START"
        const val ACTION_CANCEL = "com.mitvremote.tv.SLEEP_TIMER_CANCEL"
        const val EXTRA_DURATION_SECONDS = "duration_seconds"
        private const val CHANNEL_ID = "tv_sleep_timer_channel"
        private const val NOTIF_ID = 4215

        // Xiaomi TV NEC 38kHz Power IR fallback if Flutter UI was swiped away.
        private val XIAOMI_POWER_IR = intArrayOf(
            9000, 4500,
            560, 560, 560, 560, 560, 1690, 560, 560, 560, 560, 560, 560, 560, 560, 560, 560,
            560, 1690, 560, 1690, 560, 560, 560, 1690, 560, 1690, 560, 1690, 560, 1690, 560, 1690,
            560, 560, 560, 1690, 560, 560, 560, 560, 560, 560, 560, 560, 560, 560, 560, 560,
            560, 1690, 560, 560, 560, 1690, 560, 1690, 560, 1690, 560, 1690, 560, 1690, 560, 1690,
            560, 40000
        )

        @Volatile
        var endElapsedRealtimeMs: Long = 0L

        @Volatile
        var onEventListener: ((Map<String, Any>) -> Unit)? = null

        fun currentRemainingSeconds(): Int {
            val end = endElapsedRealtimeMs
            if (end <= 0L) return 0
            val diffMs = end - SystemClock.elapsedRealtime()
            return if (diffMs > 0L) ((diffMs + 999L) / 1000L).toInt() else 0
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private val tickRunnable = object : Runnable {
        override fun run() {
            val rem = currentRemainingSeconds()
            if (rem <= 0) {
                onTimerExpired()
                return
            }
            updateNotification(rem)
            onEventListener?.invoke(mapOf("type" to "tick", "remaining" to rem))
            handler.postDelayed(this, 1000L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_CANCEL -> {
                cancelAndStop(notifyListener = true)
                return START_NOT_STICKY
            }
            ACTION_START -> {
                val secs = intent.getIntExtra(EXTRA_DURATION_SECONDS, 0)
                if (secs <= 0) {
                    cancelAndStop(notifyListener = false)
                    return START_NOT_STICKY
                }
                ensureChannel()
                endElapsedRealtimeMs = SystemClock.elapsedRealtime() + secs * 1000L
                val notif = buildNotification(secs)
                if (Build.VERSION.SDK_INT >= 34) {
                    startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
                } else {
                    startForeground(NOTIF_ID, notif)
                }
                handler.removeCallbacks(tickRunnable)
                onEventListener?.invoke(mapOf("type" to "tick", "remaining" to secs))
                handler.postDelayed(tickRunnable, 1000L)
                return START_NOT_STICKY
            }
            else -> {
                stopSelf()
                return START_NOT_STICKY
            }
        }
    }

    private fun onTimerExpired() {
        handler.removeCallbacks(tickRunnable)
        endElapsedRealtimeMs = 0L
        val listener = onEventListener
        if (listener != null) {
            listener.invoke(mapOf("type" to "expired"))
        } else {
            // App UI was swiped away: transmit IR Power directly as hardware fallback.
            try {
                val ir = getSystemService(Context.CONSUMER_IR_SERVICE) as? ConsumerIrManager
                if (ir != null && ir.hasIrEmitter()) {
                    ir.transmit(38000, XIAOMI_POWER_IR)
                }
            } catch (_: Exception) {
            }
        }
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun cancelAndStop(notifyListener: Boolean) {
        handler.removeCallbacks(tickRunnable)
        endElapsedRealtimeMs = 0L
        if (notifyListener) {
            onEventListener?.invoke(mapOf("type" to "cancelled"))
        }
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "ตั้งเวลาปิดทีวี",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "แสดงเวลานับถอยหลังสำหรับปิดทีวีอัตโนมัติ"
                    setShowBadge(false)
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun formatRemaining(totalSecs: Int): String {
        val h = totalSecs / 3600
        val m = (totalSecs % 3600) / 60
        val s = totalSecs % 60
        return if (h > 0) String.format("%02d:%02d:%02d", h, m, s) else String.format("%02d:%02d", m, s)
    }

    private fun buildNotification(remainingSecs: Int): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPi = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val cancelIntent = Intent(this, SleepTimerService::class.java).apply {
            action = ACTION_CANCEL
        }
        val cancelPi = PendingIntent.getService(
            this,
            1,
            cancelIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setSmallIcon(R.drawable.ic_qs_remote)
            .setContentTitle("ตั้งเวลาปิดทีวีอัตโนมัติ")
            .setContentText("เหลือเวลา ${formatRemaining(remainingSecs)}")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openPi)
            .addAction(
                Notification.Action.Builder(null, "ยกเลิก", cancelPi).build()
            )
            .build()
    }

    private fun updateNotification(remainingSecs: Int) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(NOTIF_ID, buildNotification(remainingSecs))
    }

    override fun onDestroy() {
        handler.removeCallbacks(tickRunnable)
        super.onDestroy()
    }
}
