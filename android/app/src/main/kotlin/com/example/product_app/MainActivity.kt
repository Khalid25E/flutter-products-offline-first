package com.example.product_app

import android.media.AudioManager
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val SCANNER_BEEP_CHANNEL = "com.cashierak/scanner_beep"
    }

    private var toneGenerator: ToneGenerator? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCANNER_BEEP_CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "playBeep") {
                try {
                    if (toneGenerator == null) {
                        toneGenerator = ToneGenerator(AudioManager.STREAM_MUSIC, 90)
                    }
                    toneGenerator?.startTone(ToneGenerator.TONE_PROP_BEEP, 120)
                    result.success(true)
                } catch (_: Throwable) {
                    result.success(false)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        try {
            toneGenerator?.release()
        } catch (_: Throwable) {
            // Ignore release errors during activity teardown.
        } finally {
            toneGenerator = null
        }
        super.onDestroy()
    }
}
