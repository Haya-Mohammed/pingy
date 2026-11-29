package com.example.remindme_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

internal interface AlarmBackend {
    fun install(id: Long, due: Long, revision: Long, snooze: Boolean = false)
    fun cancel(id: Long, snooze: Boolean = false)
    fun post(id: Long, row: Map<*, *>): Boolean
    fun status(): String
    fun setRecovery(enabled: Boolean)
}

internal interface AlarmSlots {
    fun read(key: String): Any?
    fun keys(): Set<String>
    fun update(changes: Map<String, Any?>)
}

internal class AndroidAlarmSlots(context: Context) : AlarmSlots {
    private val prefs = context.getSharedPreferences("reminder_alarm_ids", Context.MODE_PRIVATE)
    override fun read(key: String): Any? = prefs.all[key]
    override fun keys() = prefs.all.keys
    override fun update(changes: Map<String, Any?>) {
        val edit = prefs.edit()
        changes.forEach { (key, value) ->
            when (value) {
                null -> edit.remove(key)
                is Long -> edit.putLong(key, value)
                is String -> edit.putString(key, value)
                else -> error("Unexpected alarm slot value")
            }
        }
        check(edit.commit())
    }
}

internal class AndroidAlarmBackend(private val context: Context) : AlarmBackend {
    private companion object { const val CHANNEL = "reminders_v1" }
    private val prefs = context.getSharedPreferences("reminder_alarm_ids", Context.MODE_PRIVATE)
    private val manager = context.getSystemService(AlarmManager::class.java)
    private fun code(id: Long): Int {
        val key = "code:$id"
        if (prefs.contains(key)) return prefs.getInt(key, 0)
        val next = Math.addExact(prefs.getInt("last", 0), 1)
        check(prefs.edit().putInt(key, next).putInt("last", next).commit())
        return next
    }

    private fun pending(id: Long, due: Long, revision: Long, snooze: Boolean = false): PendingIntent {
        val intent = Intent(context, ReminderAlarmReceiver::class.java)
            .putExtra("id", id).putExtra("due", due).putExtra("revision", revision)
        if (snooze) intent.action = SNOOZE
        return PendingIntent.getBroadcast(context, code(id), intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun exact() = NotificationReadiness.from(context).exactAlarmsAllowed
    override fun install(id: Long, due: Long, revision: Long, snooze: Boolean) {
        val alarm = pending(id, due, revision, snooze)
        if (exact()) {
            try {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, alarm)
            } catch (_: SecurityException) {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, alarm)
            }
        } else manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, alarm)
    }

    override fun cancel(id: Long, snooze: Boolean) {
        manager.cancel(pending(id, 0, 0, snooze))
    }

    // The OS owns this wakeup before a new snapshot can invalidate old alarms.
    override fun setRecovery(enabled: Boolean) {
        val intent = Intent(context, ReminderBootReceiver::class.java).setAction("reminders.RECOVER")
        val alarm = PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
        if (enabled) {
            manager.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP,
                android.os.SystemClock.elapsedRealtime() + 30_000, alarm)
        } else manager.cancel(alarm)
    }

    override fun status() = when (NotificationReadiness.from(context).delivery) {
        "precise" -> "scheduled"
        else -> NotificationReadiness.from(context).delivery
    }

    override fun post(id: Long, row: Map<*, *>): Boolean {
        val notifications = context.getSystemService(NotificationManager::class.java)
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= 26) {
            notifications.createNotificationChannel(NotificationChannel(CHANNEL, "Reminders", NotificationManager.IMPORTANCE_HIGH))
            if (notifications.getNotificationChannel(CHANNEL).importance == NotificationManager.IMPORTANCE_NONE) return false
        }
        val notification = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(row["title"] as String).setContentText(row["message"] as String)
            .setVisibility(if (row["showOnLockScreen"] == false)
                NotificationCompat.VISIBILITY_SECRET else NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true).build()
        return try {
            notifications.notify("reminder", code(id), notification)
            true
        } catch (_: SecurityException) { false }
    }
}
