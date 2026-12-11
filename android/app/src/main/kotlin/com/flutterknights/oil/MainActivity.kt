package com.flutterknights.oil

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun provideFlutterEngine(context: Context): FlutterEngine =
        engine ?: FlutterEngine(context.applicationContext, flutterShellArgs.toArray()).also { engine = it }

    override fun shouldDestroyEngineWithHost() = false

    override fun onCreate(savedInstanceState: Bundle?) {
        val back = handlesBack
        super.onCreate(savedInstanceState)
        setFrameworkHandlesBack(back)
        description?.let(::setTaskDescription)
    }

    override fun setFrameworkHandlesBack(frameworkHandlesBack: Boolean) {
        handlesBack = frameworkHandlesBack
        super.setFrameworkHandlesBack(frameworkHandlesBack)
    }

    override fun setTaskDescription(taskDescription: ActivityManager.TaskDescription?) {
        if (taskDescription?.label != null) description = ActivityManager.TaskDescription(taskDescription)
        super.setTaskDescription(taskDescription)
    }

    override fun onStart() {
        super.onStart()
        BackupKeepAlive.shown(this)
    }

    override fun onStop() {
        BackupKeepAlive.hidden()
        super.onStop()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        whatsapp(flutterEngine).setMethodCallHandler(null)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        BackupKeepAlive.listen(flutterEngine.dartExecutor.binaryMessenger, this)
        whatsapp(flutterEngine)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sendFile" -> result.success(
                        runCatching {
                            sendFile(
                                call.argument<String>("path")!!,
                                call.argument<String>("text")!!,
                                call.argument<String>("phone"),
                            )
                        }.getOrDefault(false),
                    )
                    "sendText" -> result.success(
                        runCatching {
                            sendText(
                                call.argument<String>("text")!!,
                                call.argument<String>("phone"),
                            )
                        }.getOrDefault(false),
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun sendFile(path: String, text: String, phone: String?): Boolean {
        val intent = Intent(Intent.ACTION_SEND)
            .setType("application/pdf")
            .putExtra(Intent.EXTRA_STREAM, FileProvider.getUriForFile(this, "$packageName.whatsapp", File(path)))
            .putExtra(Intent.EXTRA_TEXT, text)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        if (phone != null) intent.putExtra("jid", "$phone@s.whatsapp.net")
        return listOf("com.whatsapp.w4b", "com.whatsapp").any { app ->
            runCatching { startActivity(Intent(intent).setPackage(app)) }.isSuccess
        }
    }

    private fun sendText(text: String, phone: String?): Boolean {
        val intent = Intent(Intent.ACTION_SEND)
            .setType("text/plain")
            .putExtra(Intent.EXTRA_TEXT, text)
        if (phone != null) intent.putExtra("jid", "$phone@s.whatsapp.net")
        return listOf("com.whatsapp.w4b", "com.whatsapp").any { app ->
            runCatching { startActivity(Intent(intent).setPackage(app)) }.isSuccess
        }
    }

    private fun whatsapp(engine: FlutterEngine) =
        MethodChannel(engine.dartExecutor.binaryMessenger, "com.flutterknights.oil/whatsapp")

    companion object {
        private var engine: FlutterEngine? = null
        private var handlesBack = false
        private var description: ActivityManager.TaskDescription? = null
    }
}
