package com.example.retro_phone

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import io.flutter.plugin.common.EventChannel
import kotlin.math.roundToInt

class BatteryStreamHandler(private val context: Context) : EventChannel.StreamHandler {
    private var eventSink: EventChannel.EventSink? = null
    private var receiverRegistered = false

    private val batteryFilter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            emit(intent)
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        if (receiverRegistered) {
            return
        }

        val stickyIntent = registerBatteryReceiver()
        receiverRegistered = true
        emit(stickyIntent)
    }

    override fun onCancel(arguments: Any?) {
        unregisterBatteryReceiver()
        eventSink = null
    }

    fun dispose() {
        unregisterBatteryReceiver()
        eventSink = null
    }

    @Suppress("UnspecifiedRegisterReceiverFlag")
    private fun registerBatteryReceiver(): Intent? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // ACTION_BATTERY_CHANGED is a protected system broadcast, so only
            // the system can send it to this exported receiver.
            context.registerReceiver(receiver, batteryFilter, Context.RECEIVER_EXPORTED)
        } else {
            context.registerReceiver(receiver, batteryFilter)
        }
    }

    private fun unregisterBatteryReceiver() {
        if (!receiverRegistered) {
            return
        }
        receiverRegistered = false
        try {
            context.unregisterReceiver(receiver)
        } catch (_: IllegalArgumentException) {
            // The system already unregistered the receiver.
        }
    }

    private fun emit(intent: Intent?) {
        val sink = eventSink ?: return
        val level = intent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = intent?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
        if (level < 0 || scale <= 0) {
            sink.error("BATTERY_UNAVAILABLE", "Battery level is unavailable.", null)
            return
        }

        val percent = ((level.toDouble() * 100.0) / scale).roundToInt().coerceIn(0, 100)
        sink.success(percent)
    }
}
