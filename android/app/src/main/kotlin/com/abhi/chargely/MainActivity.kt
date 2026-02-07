package com.abhi.chargely

import android.content.*
import android.os.BatteryManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "battery_stream"
    private var receiver: BroadcastReceiver? = null
    private var eventSink: EventChannel.EventSink? = null
    private lateinit var batteryManager: BatteryManager

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        batteryManager =
            getSystemService(Context.BATTERY_SERVICE) as BatteryManager

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {

            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                registerBatteryReceiver()
            }

            override fun onCancel(arguments: Any?) {
                unregisterReceiver(receiver)
                receiver = null
            }
        })
    }

    private fun registerBatteryReceiver() {
        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {

                val level = intent.getIntExtra(
                    BatteryManager.EXTRA_LEVEL, -1
                )
                val scale = intent.getIntExtra(
                    BatteryManager.EXTRA_SCALE, -1
                )
                val statusInt = intent.getIntExtra(
                    BatteryManager.EXTRA_STATUS, -1
                )
                val pluggedInt = intent.getIntExtra(
                    BatteryManager.EXTRA_PLUGGED, -1
                )
                val healthInt = intent.getIntExtra(
                    BatteryManager.EXTRA_HEALTH, -1
                )
                val temperature = intent.getIntExtra(
                    BatteryManager.EXTRA_TEMPERATURE, -1
                ) / 10.0

                val percentage = (level * 100) / scale

                val status = when (statusInt) {
                    BatteryManager.BATTERY_STATUS_CHARGING -> "Charging"
                    BatteryManager.BATTERY_STATUS_DISCHARGING -> "Discharging"
                    BatteryManager.BATTERY_STATUS_FULL -> "Full"
                    BatteryManager.BATTERY_STATUS_NOT_CHARGING -> "Not Charging"
                    else -> "Unknown"
                }

                val source = when (pluggedInt) {
                    BatteryManager.BATTERY_PLUGGED_USB -> "USB"
                    BatteryManager.BATTERY_PLUGGED_AC -> "AC"
                    BatteryManager.BATTERY_PLUGGED_WIRELESS -> "Wireless"
                    else -> "None"
                }

                val health = when (healthInt) {
                    BatteryManager.BATTERY_HEALTH_GOOD -> "Good"
                    BatteryManager.BATTERY_HEALTH_OVERHEAT -> "Overheating"
                    BatteryManager.BATTERY_HEALTH_DEAD -> "Dead"
                    BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE -> "Over Voltage"
                    BatteryManager.BATTERY_HEALTH_COLD -> "Cold"
                    BatteryManager.BATTERY_HEALTH_UNSPECIFIED_FAILURE -> "Failure"
                    else -> "Unknown"
                }

                val chargeCounter =
                    batteryManager.getIntProperty(
                        BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER
                    ) // µAh (may be 0)

                val data = mapOf(
                    "level" to percentage,
                    "status" to status,
                    "source" to source,
                    "health" to health,
                    "chargeCounter" to chargeCounter,
                    "timestamp" to System.currentTimeMillis(),
                    "temperature" to temperature
                )

                eventSink?.success(data)
            }
        }

        registerReceiver(
            receiver,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        )
    }
}