package com.example.mp3

import android.annotation.SuppressLint
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mp360/battery")
            .setMethodCallHandler { call, result ->
                if (call.method == "askToKeepRunning") {
                    askToKeepRunning()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    /** Asks to leave the app out of battery saving, or shows the list of apps if it already is. */
    @SuppressLint("BatteryLife")
    private fun askToKeepRunning() {
        val power = getSystemService(PowerManager::class.java)
        startActivity(
            if (power.isIgnoringBatteryOptimizations(packageName)) {
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            } else {
                Intent(
                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                    Uri.parse("package:$packageName")
                )
            }
        )
    }
}
