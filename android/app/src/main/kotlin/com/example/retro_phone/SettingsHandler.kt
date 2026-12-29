package com.example.retro_phone

import android.content.Context
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Persists the single RetroPhone settings JSON blob in SharedPreferences.
 * No permission is required for private app storage.
 */
class SettingsHandler(context: Context) : MethodChannel.MethodCallHandler {
    private val preferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getSettings" -> result.success(preferences.getString(KEY_SETTINGS, null))
            "setSettings" -> {
                val value = call.argument<String>("value")
                if (value == null) {
                    result.success(false)
                } else {
                    preferences.edit().putString(KEY_SETTINGS, value).apply()
                    result.success(true)
                }
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        private const val PREFS_NAME = "retro_phone_settings"
        private const val KEY_SETTINGS = "settings_json"
    }
}
