package com.haya.pingy

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.media.RingtoneManager
import android.net.Uri
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

internal interface AlarmBackend {
    fun install(id: Long, due: Long, revision: Long, snooze: Boolean = false)
    fun cancel(id: Long, snooze: Boolean = false)
    fun post(id: Long, row: Map<*, *>): Boolean
    fun cancelNotification(id: Long) {}
    fun status(): String
    fun setRecovery(enabled: Boolean)
    fun reconcileChannels(rows: List<Map<*, *>>, defaultSound: Map<*, *>) {}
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
    private val channels = ReminderChannelManager(context)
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

    override fun cancelNotification(id: Long) {
        context.getSystemService(NotificationManager::class.java).cancel("reminder", code(id))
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

    override fun reconcileChannels(rows: List<Map<*, *>>, defaultSound: Map<*, *>) {
        channels.reconcile(rows, defaultSound)
    }

    override fun post(id: Long, row: Map<*, *>): Boolean {
        val notifications = context.getSystemService(NotificationManager::class.java)
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return false
        val channel = channels.channelFor(row, row["defaultSound"] as Map<*, *>)
        if (channel == null) return false
        val builder = NotificationCompat.Builder(context, channel)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(row["title"] as String).setContentText(row["message"] as String)
            .setVisibility(if (row["showOnLockScreen"] == false)
                NotificationCompat.VISIBILITY_SECRET else NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
        val due = integer(row["occurrenceDue"])
        val kind = row["occurrenceKind"] as String
        val token = row["actionToken"] as String
        fun action(name: String): PendingIntent {
            val intent = Intent(context, ReminderActionReceiver::class.java)
                .setAction("reminders.ACTION")
                .setData(Uri.parse("pingy://action/$id/$due/$kind/$name"))
                .putExtra("id", id).putExtra("due", due).putExtra("kind", kind)
                .putExtra("action", name).putExtra("token", token)
            return PendingIntent.getBroadcast(context, 0, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }
        val open = Intent(context, MainActivity::class.java)
            .setAction("reminders.OPEN.$id")
            .putExtra("reminderId", id)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        builder.setContentIntent(PendingIntent.getActivity(context, code(id), open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
        builder.addAction(android.R.drawable.ic_menu_close_clear_cancel,
            context.getString(R.string.reminder_action_dismiss), action("dismiss"))
        val target = System.currentTimeMillis() + integer(row["snoozeMinutes"]) * 60_000L
        if (ReminderActionPolicy.allowsSnooze(row, due, target, java.time.ZoneId.systemDefault())) {
            builder.addAction(android.R.drawable.ic_popup_reminder,
                context.getString(R.string.reminder_action_snooze), action("snooze"))
        }
        if (Build.VERSION.SDK_INT < 26) {
            val selected = channels.soundFor(row, row["defaultSound"] as Map<*, *>)
            val sound = selected.uri?.let(Uri::parse)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            builder.setSound(sound)
            builder.setVibrate(if (row["vibrate"] == true) longArrayOf(0, 250, 150, 250)
                else longArrayOf(0))
        }
        val notification = builder.build()
        return try {
            notifications.notify("reminder", code(id), notification)
            true
        } catch (_: SecurityException) { false }
    }
}
