package com.example.retro_phone

import android.app.WallpaperManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Renders a generated two-colour pixel pattern and sets it as the lock
 * screen wallpaper only (FLAG_LOCK). Requires SET_WALLPAPER permission.
 */
class WallpaperHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "setLockWallpaper" -> setLockWallpaper(call, result)
            else -> result.notImplemented()
        }
    }

    private fun setLockWallpaper(call: MethodCall, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            result.success(false)
            return
        }
        val columns = call.argument<Int>("columns") ?: 0
        val rows = call.argument<Int>("rows") ?: 0
        val cells = call.argument<List<String>>("cells")
        val glass = call.argument<Int>("glass") ?: 0
        val ink = call.argument<Int>("ink") ?: 0
        if (columns <= 0 || rows <= 0 || cells == null || cells.size != rows) {
            result.success(false)
            return
        }

        try {
            val width = 1080
            val height = 1920
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            val paint = Paint().apply { color = glass }
            canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
            paint.color = ink
            val cellWidth = width.toFloat() / columns
            val cellHeight = height.toFloat() / rows
            for (row in 0 until rows) {
                val line = cells[row]
                for (column in 0 until minOf(columns, line.length)) {
                    if (line[column] == '1') {
                        canvas.drawRect(
                            column * cellWidth,
                            row * cellHeight,
                            (column + 1) * cellWidth,
                            (row + 1) * cellHeight,
                            paint,
                        )
                    }
                }
            }
            val manager = WallpaperManager.getInstance(context)
            manager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_LOCK)
            bitmap.recycle()
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }
}
