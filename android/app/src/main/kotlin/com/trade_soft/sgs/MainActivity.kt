package com.trade_soft.sgs

import android.os.BatteryManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val BATTERY_CHANNEL = "com.trade_soft/battery"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BATTERY_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getBatteryLevel" -> {
                    try {
                        val bm = getSystemService(BATTERY_SERVICE) as BatteryManager
                        val level = bm.getIntProperty(
                            BatteryManager.BATTERY_PROPERTY_CAPACITY
                        )
                        if (level == -1) {
                            result.error(
                                "UNAVAILABLE",
                                "Battery level not available",
                                null
                            )
                        } else {
                            result.success(level)
                        }
                    } catch (e: Exception) {
                        result.error(
                            "ERROR",
                            e.message ?: "Unknown error",
                            null
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
