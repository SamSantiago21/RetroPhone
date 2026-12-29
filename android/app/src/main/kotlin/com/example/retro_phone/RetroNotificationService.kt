package com.example.retro_phone

import android.app.ActivityOptions
import android.app.Notification
import android.app.PendingIntent
import android.content.pm.PackageManager
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * NotificationListenerService that exposes active notification summaries in
 * memory only while RetroPhone requests them. Never stores or logs contents.
 */
class RetroNotificationService : NotificationListenerService() {
    override fun onListenerConnected() {
        super.onListenerConnected()
        instance = this
        notifyChanged()
    }

    override fun onListenerDisconnected() {
        if (instance === this) {
            instance = null
        }
        notifyChanged()
        super.onListenerDisconnected()
    }

    override fun onDestroy() {
        if (instance === this) {
            instance = null
        }
        notifyChanged()
        super.onDestroy()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        notifyChanged()
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        notifyChanged()
    }

    fun readActive(): List<Map<String, Any>> {
        val list = try {
            activeNotifications
        } catch (_: SecurityException) {
            return emptyList()
        } catch (_: Exception) {
            return emptyList()
        } ?: return emptyList()

        val ownPackage = packageName
        val items = mutableListOf<Map<String, Any>>()
        for (sbn in list) {
            val key = sbn.key ?: continue
            val pkg = sbn.packageName ?: continue
            if (pkg == ownPackage) continue
            val extras = sbn.notification?.extras
            val title = extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
            val text = extras?.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim().orEmpty()
            val appLabel = resolveAppLabel(pkg)
            items.add(
                mapOf(
                    "key" to key,
                    "packageName" to pkg,
                    "appLabel" to appLabel,
                    "title" to title,
                    "text" to text,
                    "postTime" to sbn.postTime,
                    "clearable" to sbn.isClearable,
                ),
            )
        }
        items.sortByDescending { (it["postTime"] as? Long) ?: 0L }
        return items
    }

    fun openByKey(key: String): Boolean {
        val sbn = findByKey(key) ?: return false
        val intent = sbn.notification?.contentIntent ?: return false
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                val options = ActivityOptions.makeBasic()
                    .setPendingIntentBackgroundActivityStartMode(
                        ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED,
                    )
                intent.send(null, 0, null, null, null, null, options.toBundle())
            } else {
                intent.send()
            }
            true
        } catch (_: PendingIntent.CanceledException) {
            false
        } catch (_: SecurityException) {
            false
        } catch (_: Exception) {
            false
        }
    }

    fun dismissByKey(key: String): Boolean {
        val sbn = findByKey(key) ?: return false
        if (!sbn.isClearable) return false
        return try {
            cancelNotification(key)
            true
        } catch (_: SecurityException) {
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun findByKey(key: String): StatusBarNotification? {
        val list = try {
            activeNotifications
        } catch (_: Exception) {
            return null
        } ?: return null
        return list.firstOrNull { it.key == key }
    }

    private fun resolveAppLabel(pkg: String): String {
        return try {
            val info = packageManager.getApplicationInfo(pkg, PackageManager.GET_META_DATA)
            packageManager.getApplicationLabel(info).toString().trim().ifEmpty { pkg }
        } catch (_: Exception) {
            pkg
        }
    }

    companion object {
        @Volatile
        var instance: RetroNotificationService? = null
            private set

        @Volatile
        var onChangeListener: (() -> Unit)? = null

        private fun notifyChanged() {
            onChangeListener?.invoke()
        }
    }
}
