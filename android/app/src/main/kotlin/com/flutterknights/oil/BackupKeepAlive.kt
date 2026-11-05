package com.flutterknights.oil

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

object BackupKeepAlive {
    private const val HOLD_MS = 10_000L

    private val main = Handler(Looper.getMainLooper())
    private val lapse = Runnable {
        holding = false
        sync()
    }
    private lateinit var context: Context
    private var due = false
    private var uploading = false
    private var holding = false
    private var shown = 0

    var title = ""
        private set
    var text = ""
        private set

    val wanted get() = shown == 0 && (uploading || holding)

    fun listen(messenger: BinaryMessenger, context: Context) {
        this.context = context.applicationContext
        MethodChannel(messenger, "com.flutterknights.oil/backup").setMethodCallHandler { call, result ->
            val ended = uploading
            due = call.argument<Boolean>("due") == true
            uploading = call.argument<Boolean>("uploading") == true
            title = call.argument<String>("title") ?: title
            text = call.argument<String>("text") ?: text
            if (uploading) letGo() else if (ended && due && shown == 0) hold()
            sync()
            result.success(null)
        }
    }

    fun shown(context: Context) {
        this.context = context.applicationContext
        shown++
        letGo()
        sync()
    }

    fun hidden() {
        shown--
        if (shown == 0 && due && !uploading) hold()
        sync()
    }

    private fun hold() {
        holding = true
        main.removeCallbacks(lapse)
        main.postDelayed(lapse, HOLD_MS)
    }

    private fun letGo() {
        holding = false
        main.removeCallbacks(lapse)
    }

    private fun sync() {
        val running = BackupService.running
        if (!wanted) {
            running?.finish()
            return
        }
        if (running != null) return
        val intent = Intent(context, BackupService::class.java)
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
    }
}
