package com.doxora.app

import android.app.ActivityManager
import android.content.Context
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Text reading (OCR, Phase 9): Tesseract on the device.
        OcrChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // The free space of a volume (StatFs) and the memory the system has
        // available (ActivityManager.MemoryInfo): read before a heavy PDF tool.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.doxora.app/resources")
            .setMethodCallHandler { call, result ->
                if (call.method != "snapshot") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    var dir = File(call.argument<String>("path") ?: filesDir.path)
                    while (!dir.exists() && dir.parentFile != null) dir = dir.parentFile!!
                    val info = ActivityManager.MemoryInfo()
                    (getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).getMemoryInfo(info)
                    result.success(
                        mapOf(
                            "freeBytes" to StatFs(dir.path).availableBytes,
                            "availMem" to info.availMem,
                            "threshold" to info.threshold,
                            "lowMemory" to info.lowMemory,
                        ),
                    )
                } catch (e: Exception) {
                    result.error("resources", e.javaClass.simpleName, null)
                }
            }
    }
}
