package com.example.retro_phone

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import io.flutter.plugin.common.EventChannel

class AppChangeStreamHandler(private val context: Context) : EventChannel.StreamHandler {
    private var eventSink: EventChannel.EventSink? = null
    private var receiverRegistered = false

    private val packageFilter = IntentFilter().apply {
        addAction(Intent.ACTION_PACKAGE_ADDED)
        addAction(Intent.ACTION_PACKAGE_REMOVED)
        addAction(Intent.ACTION_PACKAGE_REPLACED)
        addAction(Intent.ACTION_PACKAGE_CHANGED)
        addDataScheme("package")
    }

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            eventSink?.success(true)
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        if (receiverRegistered) {
            return
        }
        registerPackageReceiver()
        receiverRegistered = true
    }

    override fun onCancel(arguments: Any?) {
        unregisterPackageReceiver()
        eventSink = null
    }

    fun dispose() {
        unregisterPackageReceiver()
        eventSink = null
    }

    @Suppress("UnspecifiedRegisterReceiverFlag")
    private fun registerPackageReceiver() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // Package broadcasts come from the system and only trigger a refresh.
            context.registerReceiver(receiver, packageFilter, Context.RECEIVER_EXPORTED)
        } else {
            context.registerReceiver(receiver, packageFilter)
        }
    }

    private fun unregisterPackageReceiver() {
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
}
