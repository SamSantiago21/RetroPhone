package com.example.retro_phone

import android.accessibilityservice.AccessibilityService
import android.app.NotificationManager
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import org.json.JSONObject

/**
 * AccessibilityService limited strictly to hardware volume up/down keys.
 * Draws the monochrome RetroPhone volume panel as a TYPE_ACCESSIBILITY_OVERLAY
 * (no SYSTEM_ALERT_WINDOW permission required) using the active theme from
 * SharedPreferences. Never reads screen content.
 */
class VolumeKeyService : AccessibilityService() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val consumedDownKeys = mutableSetOf<Int>()
    private var windowManager: WindowManager? = null
    private var overlayView: VolumeOverlayView? = null
    private var overlayAttached = false
    private val hideRunnable = Runnable { hideOverlay() }

    override fun onServiceConnected() {
        super.onServiceConnected()
        windowManager = getSystemService(Context.WINDOW_SERVICE) as? WindowManager
        isRunning = true
        notifyChanged()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Intentionally unused: this service never reads screen content.
    }

    override fun onInterrupt() {
        consumedDownKeys.clear()
        hideOverlay()
    }

    override fun onUnbind(intent: android.content.Intent?): Boolean {
        consumedDownKeys.clear()
        hideOverlay()
        isRunning = false
        notifyChanged()
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        consumedDownKeys.clear()
        hideOverlay()
        isRunning = false
        notifyChanged()
        super.onDestroy()
    }

    override fun onKeyEvent(event: KeyEvent?): Boolean {
        if (event == null) return false
        val keyCode = event.keyCode
        if (keyCode != KeyEvent.KEYCODE_VOLUME_UP && keyCode != KeyEvent.KEYCODE_VOLUME_DOWN) {
            return false
        }

        return try {
            handleVolumeKey(event, keyCode)
        } catch (_: Exception) {
            consumedDownKeys.remove(keyCode)
            hideOverlay()
            false
        }
    }

    private fun handleVolumeKey(event: KeyEvent, keyCode: Int): Boolean {
        if (event.action == KeyEvent.ACTION_UP) {
            return consumedDownKeys.remove(keyCode)
        }
        if (event.action != KeyEvent.ACTION_DOWN) {
            return false
        }

        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
        if (isCallOrRinging(audioManager) || audioManager.isVolumeFixed || isTotalSilenceRestricted()) {
            consumedDownKeys.remove(keyCode)
            hideOverlay()
            return false
        }

        val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        if (maxVolume <= 0) {
            consumedDownKeys.remove(keyCode)
            return false
        }

        val currentBefore = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        val colors = readActiveThemeColors(this)
        val wasAttached = overlayAttached
        if (!showOrUpdateOverlay(currentBefore, maxVolume, colors.first, colors.second)) {
            consumedDownKeys.remove(keyCode)
            return false
        }

        val direction = if (keyCode == KeyEvent.KEYCODE_VOLUME_UP) {
            AudioManager.ADJUST_RAISE
        } else {
            AudioManager.ADJUST_LOWER
        }

        val adjusted = try {
            audioManager.adjustStreamVolume(AudioManager.STREAM_MUSIC, direction, 0)
            true
        } catch (_: SecurityException) {
            false
        } catch (_: Exception) {
            false
        }

        if (!adjusted) {
            if (!wasAttached) {
                hideOverlay()
            }
            consumedDownKeys.remove(keyCode)
            return false
        }

        val currentAfter = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        overlayView?.updateState(currentAfter, maxVolume, colors.first, colors.second)
        scheduleAutoHide()
        consumedDownKeys.add(keyCode)
        notifyChanged()
        return true
    }

    private fun isCallOrRinging(audioManager: AudioManager): Boolean {
        return when (audioManager.mode) {
            AudioManager.MODE_RINGTONE,
            AudioManager.MODE_IN_CALL,
            AudioManager.MODE_IN_COMMUNICATION -> true
            else -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    audioManager.mode == AudioManager.MODE_CALL_SCREENING
                } else {
                    false
                }
            }
        }
    }

    private fun isTotalSilenceRestricted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        return try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return false
            nm.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_NONE &&
                !nm.isNotificationPolicyAccessGranted
        } catch (_: Exception) {
            false
        }
    }

    private fun showOrUpdateOverlay(
        current: Int,
        max: Int,
        glass: Int,
        ink: Int,
    ): Boolean {
        val wm = windowManager ?: return false
        val existing = overlayView
        if (existing != null && overlayAttached) {
            existing.updateState(current, max, glass, ink)
            return true
        }

        val view = existing ?: VolumeOverlayView(this).also { overlayView = it }
        view.updateState(current, max, glass, ink)
        val density = resources.displayMetrics.density
        val widthPx = (resources.displayMetrics.widthPixels - (32 * density).toInt())
            .coerceAtLeast((160 * density).toInt())
            .coerceAtMost((360 * density).toInt())
        val heightPx = (64 * density).toInt()
        val topOffsetPx = (48 * density).toInt()
        val params = WindowManager.LayoutParams(
            widthPx,
            heightPx,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.OPAQUE,
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = topOffsetPx
        }

        return try {
            wm.addView(view, params)
            overlayAttached = true
            true
        } catch (_: Exception) {
            overlayAttached = false
            false
        }
    }

    private fun scheduleAutoHide() {
        mainHandler.removeCallbacks(hideRunnable)
        mainHandler.postDelayed(hideRunnable, AUTO_HIDE_MS)
    }

    private fun hideOverlay() {
        mainHandler.removeCallbacks(hideRunnable)
        val view = overlayView ?: return
        if (!overlayAttached) return
        try {
            windowManager?.removeViewImmediate(view)
        } catch (_: Exception) {
            // View may already be detached by the window manager.
        } finally {
            overlayAttached = false
        }
    }

    companion object {
        private const val AUTO_HIDE_MS = 2500L
        private const val PREFS_NAME = "retro_phone_settings"
        private const val KEY_SETTINGS = "settings_json"

        @Volatile
        var isRunning: Boolean = false
            private set

        @Volatile
        var onChangeListener: (() -> Unit)? = null

        private fun notifyChanged() {
            onChangeListener?.invoke()
        }

        fun isEffectiveDarkMode(context: Context): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_SETTINGS, null)
            val mode = try {
                if (raw.isNullOrEmpty()) "auto" else JSONObject(raw).optString("themeMode", "auto")
            } catch (_: Exception) {
                "auto"
            }
            return when (mode) {
                "light" -> false
                "dark" -> true
                else -> {
                    val nightMask = context.resources.configuration.uiMode and
                        android.content.res.Configuration.UI_MODE_NIGHT_MASK
                    nightMask == android.content.res.Configuration.UI_MODE_NIGHT_YES
                }
            }
        }

        fun readActiveThemeColors(context: Context): Pair<Int, Int> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_SETTINGS, null)
            val themeName = try {
                if (raw.isNullOrEmpty()) "moss" else JSONObject(raw).optString("theme", "moss")
            } catch (_: Exception) {
                "moss"
            }
            val dark = isEffectiveDarkMode(context)
            return if (dark) {
                when (themeName) {
                    "ember" -> 0xFF21140E.toInt() to 0xFFF0C8A0.toInt()
                    "slate" -> 0xFF141B22.toInt() to 0xFFC8D6E2.toInt()
                    "chalk" -> 0xFF191917.toInt() to 0xFFECE6D8.toInt()
                    "night" -> 0xFF12181F.toInt() to 0xFFEDE6D6.toInt()
                    else -> 0xFF182216.toInt() to 0xFFC5D4AA.toInt()
                }
            } else {
                when (themeName) {
                    "ember" -> 0xFFF0C8A0.toInt() to 0xFF2E1508.toInt()
                    "slate" -> 0xFFC2CED8.toInt() to 0xFF16202A.toInt()
                    "chalk" -> 0xFFF5F1E4.toInt() to 0xFF191919.toInt()
                    "night" -> 0xFFDCE2E8.toInt() to 0xFF12181F.toInt()
                    else -> 0xFFB4C39A.toInt() to 0xFF1C2A18.toInt()
                }
            }
        }
    }
}

private class VolumeOverlayView(context: Context) : View(context) {
    private var current = 0
    private var max = 1
    private var glass = 0xFFB4C39A.toInt()
    private var ink = 0xFF1C2A18.toInt()

    private val bgPaint = Paint().apply {
        style = Paint.Style.FILL
        isAntiAlias = false
    }
    private val inkPaint = Paint().apply {
        style = Paint.Style.FILL
        isAntiAlias = false
    }
    private val borderPaint = Paint().apply {
        style = Paint.Style.STROKE
        isAntiAlias = false
    }
    private val textPaint = Paint().apply {
        isAntiAlias = false
        typeface = Typeface.MONOSPACE
    }

    fun updateState(current: Int, max: Int, glass: Int, ink: Int) {
        this.current = current.coerceIn(0, max.coerceAtLeast(1))
        this.max = max.coerceAtLeast(1)
        this.glass = glass
        this.ink = ink
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val density = resources.displayMetrics.density
        val border = (2 * density).coerceAtLeast(2f)
        val pad = 12 * density
        val w = width.toFloat()
        val h = height.toFloat()

        bgPaint.color = glass
        inkPaint.color = ink
        borderPaint.color = ink
        borderPaint.strokeWidth = border
        textPaint.color = ink
        textPaint.textSize = 14 * density

        canvas.drawRect(0f, 0f, w, h, bgPaint)
        canvas.drawRect(border / 2f, border / 2f, w - border / 2f, h - border / 2f, borderPaint)

        val valueLabel = if (current == 0) "MUTE" else "$current/$max"
        val baseline = pad + 12 * density
        textPaint.textAlign = Paint.Align.LEFT
        canvas.drawText("VOL", pad, baseline, textPaint)
        textPaint.textAlign = Paint.Align.RIGHT
        canvas.drawText(valueLabel, w - pad, baseline, textPaint)

        val barTop = baseline + 10 * density
        val barBottom = h - pad
        val barLeft = pad
        val barRight = w - pad
        val gap = (3 * density).coerceAtLeast(2f)
        val segCount = max.coerceIn(1, 20)
        val filledCount = ((current.toDouble() / max.toDouble()) * segCount).toInt()
            .coerceIn(0, segCount)
        val totalGap = gap * (segCount - 1)
        val segWidth = ((barRight - barLeft) - totalGap) / segCount
        val segOutlineWidth = (1 * density).coerceAtLeast(1f)
        borderPaint.strokeWidth = segOutlineWidth
        for (i in 0 until segCount) {
            val left = barLeft + i * (segWidth + gap)
            val right = left + segWidth
            if (i < filledCount) {
                canvas.drawRect(left, barTop, right, barBottom, inkPaint)
            } else {
                canvas.drawRect(
                    left + segOutlineWidth / 2f,
                    barTop + segOutlineWidth / 2f,
                    right - segOutlineWidth / 2f,
                    barBottom - segOutlineWidth / 2f,
                    borderPaint,
                )
            }
        }
    }
}
