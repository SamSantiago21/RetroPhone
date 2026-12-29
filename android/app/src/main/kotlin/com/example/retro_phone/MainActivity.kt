package com.example.retro_phone

import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.WindowInsetsController
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var batteryStreamHandler: BatteryStreamHandler? = null
    private var appCatalogHandler: AppCatalogHandler? = null
    private var appChangeStreamHandler: AppChangeStreamHandler? = null
    private var launcherChannel: MethodChannel? = null
    private var settingsHandler: SettingsHandler? = null
    private var wallpaperHandler: WallpaperHandler? = null
    private var volumeHandler: VolumeHandler? = null
    private var notificationHandler: NotificationHandler? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyLcdSystemBars()
    }

    override fun onPostResume() {
        super.onPostResume()
        applyLcdSystemBars()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        val batteryHandler = BatteryStreamHandler(applicationContext)
        batteryStreamHandler = batteryHandler
        EventChannel(messenger, BATTERY_CHANNEL).setStreamHandler(batteryHandler)

        val catalogHandler = AppCatalogHandler(applicationContext)
        appCatalogHandler = catalogHandler
        MethodChannel(messenger, APPS_CHANNEL).setMethodCallHandler(catalogHandler)

        val appChangeHandler = AppChangeStreamHandler(applicationContext)
        appChangeStreamHandler = appChangeHandler
        EventChannel(messenger, APP_CHANGES_CHANNEL).setStreamHandler(appChangeHandler)

        val settings = SettingsHandler(applicationContext)
        settingsHandler = settings
        MethodChannel(messenger, SETTINGS_CHANNEL).setMethodCallHandler(settings)

        val wallpaper = WallpaperHandler(applicationContext)
        wallpaperHandler = wallpaper
        MethodChannel(messenger, WALLPAPER_CHANNEL).setMethodCallHandler(wallpaper)

        val volume = VolumeHandler(applicationContext)
        volumeHandler = volume
        MethodChannel(messenger, VOLUME_CHANNEL).setMethodCallHandler(volume)
        EventChannel(messenger, VOLUME_CHANGES_CHANNEL).setStreamHandler(volume)

        val notifications = NotificationHandler(applicationContext)
        notificationHandler = notifications
        MethodChannel(messenger, NOTIFICATIONS_CHANNEL).setMethodCallHandler(notifications)
        EventChannel(messenger, NOTIFICATION_CHANGES_CHANNEL).setStreamHandler(notifications)

        launcherChannel = MethodChannel(messenger, LAUNCHER_CHANNEL)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_HOME)) {
            launcherChannel?.invokeMethod("homePressed", null)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        batteryStreamHandler?.dispose()
        batteryStreamHandler = null
        appChangeStreamHandler?.dispose()
        appChangeStreamHandler = null
        appCatalogHandler?.dispose()
        appCatalogHandler = null
        launcherChannel?.setMethodCallHandler(null)
        launcherChannel = null
        settingsHandler = null
        wallpaperHandler = null
        volumeHandler?.dispose()
        volumeHandler = null
        notificationHandler?.dispose()
        notificationHandler = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun applyLcdSystemBars() {
        val window = window
        val isDark = VolumeKeyService.isEffectiveDarkMode(this)
        val glassColor = VolumeKeyService.readActiveThemeColors(this).first
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val mask = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS or
                WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
            val appearance = if (isDark) 0 else mask
            window.insetsController?.setSystemBarsAppearance(appearance, mask)
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) {
                applyLegacyNavigationBarColors(glassColor)
            }
        } else {
            @Suppress("DEPRECATION")
            var flags = window.decorView.systemUiVisibility
            @Suppress("DEPRECATION")
            if (isDark) {
                flags = flags and View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR.inv()
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    flags = flags and View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR.inv()
                }
            } else {
                flags = flags or View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    flags = flags or View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR
                }
            }
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = flags
            applyLegacyNavigationBarColors(glassColor)
        }
    }

    @Suppress("DEPRECATION")
    private fun applyLegacyNavigationBarColors(glassColor: Int) {
        val window = window
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = glassColor
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
        }
    }

    companion object {
        private const val BATTERY_CHANNEL = "retro_phone/battery"
        private const val APPS_CHANNEL = "retro_phone/apps"
        private const val APP_CHANGES_CHANNEL = "retro_phone/apps/changes"
        private const val LAUNCHER_CHANNEL = "retro_phone/launcher"
        private const val SETTINGS_CHANNEL = "retro_phone/settings"
        private const val WALLPAPER_CHANNEL = "retro_phone/wallpaper"
        private const val VOLUME_CHANNEL = "retro_phone/volume"
        private const val VOLUME_CHANGES_CHANNEL = "retro_phone/volume/changes"
        private const val NOTIFICATIONS_CHANNEL = "retro_phone/notifications"
        private const val NOTIFICATION_CHANGES_CHANNEL = "retro_phone/notifications/changes"
    }
}
