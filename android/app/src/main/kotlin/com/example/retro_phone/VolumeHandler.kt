package com.example.retro_phone

import android.accessibilityservice.AccessibilityServiceInfo
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Exposes VolumeKeyService status, Accessibility Settings navigation, and
 * safe STREAM_MUSIC volume controls to Flutter over retro_phone/volume.
 */
class VolumeHandler(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private var previousMusicVolume: Int? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isEnabled" -> result.success(isServiceEnabled())
            "openSettings" -> result.success(openAccessibilitySettings())
            "getVolume" -> result.success(readVolumeState())
            "adjustVolume" -> {
                val direction = call.argument<String>("direction")
                result.success(adjustVolume(direction))
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        VolumeKeyService.onChangeListener = {
            mainHandler.post { eventSink?.success(true) }
        }
    }

    override fun onCancel(arguments: Any?) {
        VolumeKeyService.onChangeListener = null
        eventSink = null
    }

    fun dispose() {
        VolumeKeyService.onChangeListener = null
        eventSink = null
    }

    private fun isServiceEnabled(): Boolean {
        if (VolumeKeyService.isRunning) return true
        return try {
            val am = context.getSystemService(Context.ACCESSIBILITY_SERVICE) as? AccessibilityManager
                ?: return false
            val enabled = am.getEnabledAccessibilityServiceList(
                AccessibilityServiceInfo.FEEDBACK_ALL_MASK,
            )
            enabled.any { info ->
                val si = info.resolveInfo?.serviceInfo ?: return@any false
                si.packageName == context.packageName && si.name == VolumeKeyService::class.java.name
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun openAccessibilitySettings(): Boolean {
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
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

    private fun readVolumeState(): Map<String, Any> {
        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val max = audioManager?.getStreamMaxVolume(AudioManager.STREAM_MUSIC)?.coerceAtLeast(1) ?: 1
        val current = audioManager?.getStreamVolume(AudioManager.STREAM_MUSIC)?.coerceIn(0, max) ?: 0
        return mapOf(
            "enabled" to isServiceEnabled(),
            "current" to current,
            "max" to max,
            "muted" to (current == 0),
            "dndRestricted" to isDndTotalSilence(),
        )
    }

    private fun adjustVolume(direction: String?): Map<String, Any> {
        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            ?: return readVolumeState()
        if (audioManager.isVolumeFixed || isDndTotalSilence()) {
            return readVolumeState()
        }
        try {
            when (direction) {
                "up" -> audioManager.adjustStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    AudioManager.ADJUST_RAISE,
                    0,
                )
                "down" -> audioManager.adjustStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    AudioManager.ADJUST_LOWER,
                    0,
                )
                "toggleMute" -> {
                    val current = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                    if (current > 0) {
                        previousMusicVolume = current
                        audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, 0, 0)
                    } else {
                        val restore = previousMusicVolume
                            ?: (audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC) / 2)
                                .coerceAtLeast(1)
                        audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, restore, 0)
                    }
                }
            }
        } catch (_: SecurityException) {
            // Respect Do Not Disturb restrictions without crashing.
        } catch (_: Exception) {
            // Ignore platform volume failures safely.
        }
        return readVolumeState()
    }

    private fun isDndTotalSilence(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        return try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return false
            nm.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_NONE &&
                !nm.isNotificationPolicyAccessGranted
        } catch (_: Exception) {
            false
        }
    }
}
