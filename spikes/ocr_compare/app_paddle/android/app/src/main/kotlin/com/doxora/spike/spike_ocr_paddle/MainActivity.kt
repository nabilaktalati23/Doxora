package com.doxora.spike.spike_ocr_paddle

import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

/** Starts a plan when launched with `--es plan plan_<id>.json` (see Runner). */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The runs take minutes with nobody touching the phone: keep the screen on (this window only).
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        start(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        start(intent)
    }

    private fun start(intent: Intent?) {
        val plan = intent?.getStringExtra("plan") ?: return
        intent.removeExtra("plan")
        Thread { Runner(applicationContext, PaddleEngine(applicationContext)).run(plan) }.start()
    }
}
