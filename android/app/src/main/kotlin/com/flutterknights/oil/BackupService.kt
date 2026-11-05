package com.flutterknights.oil

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

class BackupService : Service() {
    private var lock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        lock = getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "oil:backup")
            .apply { acquire(LOCK_MS) }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        running = this
        if (runCatching { showNotice() }.isFailure || !BackupKeepAlive.wanted) finish()
        return START_NOT_STICKY
    }

    override fun onTimeout(startId: Int, fgsType: Int) = finish()

    override fun onDestroy() {
        if (running === this) running = null
        lock?.takeIf { it.isHeld }?.release()
        super.onDestroy()
    }

    fun finish() {
        if (running === this) running = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun showNotice() {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, BackupKeepAlive.title, NotificationManager.IMPORTANCE_LOW),
            )
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val open = Intent(this, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
        val notice = builder
            .setSmallIcon(android.R.drawable.stat_sys_upload)
            .setContentTitle(BackupKeepAlive.title)
            .setContentText(BackupKeepAlive.text)
            .setOngoing(true)
            .setContentIntent(PendingIntent.getActivity(this, 0, open, PendingIntent.FLAG_IMMUTABLE))
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTICE_ID, notice, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(NOTICE_ID, notice)
        }
    }

    companion object {
        private const val CHANNEL = "backup"
        private const val NOTICE_ID = 1
        private const val LOCK_MS = 10 * 60 * 1000L

        var running: BackupService? = null
            private set
    }
}
