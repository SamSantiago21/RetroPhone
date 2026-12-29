package com.example.retro_phone

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Bridges active notification reads, open/dismiss actions, and access
 * settings to Flutter without storing or logging notification contents.
 */
class NotificationHandler(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isEnabled" -> result.success(isListenerEnabled())
            "openSettings" -> result.success(openListenerSettings())
            "getNotifications" -> {
                val service = RetroNotificationService.instance
                result.success(service?.readActive() ?: emptyList<Map<String, Any>>())
            }
            "openNotification" -> {
                val key = call.argument<String>("key")
                val service = RetroNotificationService.instance
                result.success(if (key.isNullOrEmpty() || service == null) false else service.openByKey(key))
            }
            "dismissNotification" -> {
                val key = call.argument<String>("key")
                val service = RetroNotificationService.instance
                result.success(if (key.isNullOrEmpty() || service == null) false else service.dismissByKey(key))
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        // Signal-only event: no notification content is ever pushed over the stream.
        RetroNotificationService.onChangeListener = {
            mainHandler.post { eventSink?.success(true) }
        }
    }

    override fun onCancel(arguments: Any?) {
        RetroNotificationService.onChangeListener = null
        eventSink = null
    }

    fun dispose() {
        RetroNotificationService.onChangeListener = null
        eventSink = null
    }

    private fun isListenerEnabled(): Boolean {
        if (RetroNotificationService.instance != null) return true
        return try {
            val flat = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners",
            ) ?: return false
            val target = ComponentName(context, RetroNotificationService::class.java)
            flat.split(":").any { entry ->
                ComponentName.unflattenFromString(entry) == target
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun openListenerSettings(): Boolean {
        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            context.startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }
}
