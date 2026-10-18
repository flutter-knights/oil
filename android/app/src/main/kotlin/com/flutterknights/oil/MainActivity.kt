package com.flutterknights.oil

import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.flutterknights.oil/whatsapp")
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
}
