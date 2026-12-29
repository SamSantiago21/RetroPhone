package com.example.retro_phone

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

class AppCatalogHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    private val packageManager: PackageManager = context.packageManager
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "listApps" -> listApps(result)
            "launchApp" -> launchApp(call, result)
            "openSettings" -> launchSettings(result)
            else -> result.notImplemented()
        }
    }

    private fun listApps(result: MethodChannel.Result) {
        try {
            executor.execute {
                try {
                    val apps = queryApps()
                    mainHandler.post { result.success(apps) }
                } catch (error: Exception) {
                    mainHandler.post { result.error("APP_LIST_FAILED", error.message, null) }
                }
            }
        } catch (error: RejectedExecutionException) {
            result.error("APP_LIST_FAILED", error.message, null)
        }
    }

    private fun queryApps(): List<Map<String, String?>> {
        val launcherIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val ownPackage = context.packageName
        val apps = mutableListOf<Map<String, String?>>()
        val seenComponents = mutableSetOf<String>()

        for (resolveInfo in packageManager.queryIntentActivities(launcherIntent, 0)) {
            val activityInfo = resolveInfo.activityInfo ?: continue
            val packageName = activityInfo.packageName
            val activityName = activityInfo.name
            if (packageName.isNullOrEmpty() || activityName.isNullOrEmpty()) {
                continue
            }
            if (packageName == ownPackage) {
                continue
            }
            if (!seenComponents.add("$packageName/$activityName")) {
                continue
            }

            val label = resolveInfo.loadLabel(packageManager)?.toString()?.trim().orEmpty()
                .ifEmpty { packageName }
            apps.add(entry(label, packageName, activityName))
        }

        val settingsIntent = Intent(Settings.ACTION_SETTINGS)
        val settingsResolve = packageManager.resolveActivity(
            settingsIntent,
            PackageManager.MATCH_DEFAULT_ONLY,
        )
        val settingsPackage = settingsResolve?.activityInfo?.packageName ?: "com.android.settings"
        if (apps.none { it["package"] == settingsPackage }) {
            val label = settingsResolve?.loadLabel(packageManager)?.toString()?.trim().orEmpty()
                .ifEmpty { "Settings" }
            // A null activity marks the fallback: launch with ACTION_SETTINGS.
            apps.add(entry(label, settingsPackage, null))
        }

        return apps
    }

    private fun entry(label: String, packageName: String, activityName: String?): Map<String, String?> {
        return mapOf(
            "label" to label,
            "package" to packageName,
            "activity" to activityName,
        )
    }

    private fun launchApp(call: MethodCall, result: MethodChannel.Result) {
        val packageName = call.argument<String>("package")
        val activityName = call.argument<String>("activity")
        if (packageName.isNullOrBlank()) {
            result.success(false)
            return
        }

        if (activityName.isNullOrBlank()) {
            launchSettings(result)
            return
        }

        val intent = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .setComponent(ComponentName(packageName, activityName))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED)
        startActivitySafely(intent, result)
    }

    private fun launchSettings(result: MethodChannel.Result) {
        val intent = Intent(Settings.ACTION_SETTINGS)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivitySafely(intent, result)
    }

    private fun startActivitySafely(intent: Intent, result: MethodChannel.Result) {
        try {
            context.startActivity(intent)
            result.success(true)
        } catch (_: ActivityNotFoundException) {
            result.success(false)
        } catch (_: SecurityException) {
            result.success(false)
        }
    }

    fun dispose() {
        executor.shutdownNow()
    }
}
