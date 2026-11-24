package com.example.remindme_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Base64
import android.util.Log
import io.flutter.plugin.common.StandardMessageCodec
import java.nio.ByteBuffer
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.time.ZoneId
import java.util.concurrent.Executors

internal class ReminderAlarms(private val context: Context) {
    companion object {
        val lock = Any()
        private const val CHANNEL = "reminders_v1"
    }

    private val store = ReminderScheduleStore(context.filesDir)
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

    private fun exact() = Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms()
    private fun setAlarm(id: Long, due: Long, revision: Long, snooze: Boolean = false) {
        val alarm = pending(id, due, revision, snooze)
        if (exact()) manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, alarm)
        else manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, alarm)
    }

    private fun schedule(id: Long, due: Long, revision: Long) {
        check(prefs.edit().putLong("due:$id", due).commit())
        setAlarm(id, due, revision)
    }

    // The action handler validates the occurrence and allowed window before calling this.
    fun scheduleSnooze(id: Long, due: Long, revision: Long): Boolean = synchronized(lock) {
        val snapshot = store.readSnapshot() ?: return@synchronized false
        if (integer(snapshot["revision"]) != revision) return@synchronized false
        val row = rows(snapshot).firstOrNull { integer(it["id"]) == id } ?: return@synchronized false
        cancelSnooze(id, revision)
        if (!AlarmPlanner.keepSnooze(due, System.currentTimeMillis(), prefs.getLong("due:$id", -1))) {
            return@synchronized false
        }
        val encoded = requireNotNull(StandardMessageCodec.INSTANCE.encodeMessage(snoozeOwner(row)))
        val bytes = ByteArray(encoded.position())
        encoded.flip()
        encoded.get(bytes)
        check(prefs.edit().putLong("snooze:$id", due)
            .putString("owner:$id", Base64.encodeToString(bytes, Base64.NO_WRAP)).commit())
        setAlarm(id, due, revision, snooze = true)
        true
    }

    private fun snoozeOwner(row: Map<*, *>) = row.filterKeys { it != "enabled" && it != "oneTimeStatus" }

    private fun cancelSnooze(id: Long, revision: Long) {
        manager.cancel(pending(id, 0, revision, snooze = true))
        check(prefs.edit().remove("snooze:$id").remove("owner:$id").commit())
    }

    private fun record(row: Map<*, *>, due: Long, result: String, kind: String = "regular") {
        val schedule = row["schedule"] as Map<*, *>
        val id = integer(row["id"])
        store.appendDelivery(mapOf("occurrenceId" to "$id:$due:$kind", "reminderId" to id,
            "scheduledAt" to due, "kind" to kind, "result" to result,
            "oneTimeDate" to (schedule["date"] as? String)?.substringBefore('T'),
            "oneTimeMinute" to schedule["minute"]))
    }

    @Suppress("UNCHECKED_CAST")
    private fun rows(snapshot: Map<*, *>) = snapshot["reminders"] as List<Map<*, *>>

    fun reconcile(): String = synchronized(lock) {
        val snapshot = store.readSnapshot() ?: return@synchronized "scheduled"
        val revision = integer(snapshot["revision"])
        val now = System.currentTimeMillis()
        val zone = ZoneId.systemDefault()
        val rows = rows(snapshot)
        val consumed = store.consumedOneTimes()
        val activeRows = rows.filterNot { row ->
            val schedule = row["schedule"] as Map<*, *>
            schedule["type"] == "oneTime" &&
                "${row["id"]}:${(schedule["date"] as String).substringBefore('T')}:${schedule["minute"]}" in consumed
        }
        val desired = AlarmPlanner.future(activeRows, now, zone)
        val byId = rows.associateBy { integer(it["id"]) }
        for (key in prefs.all.keys.filter { it.startsWith("snooze:") }) {
            val id = key.substringAfter(':').toLong()
            val due = prefs.getLong(key, -1)
            val owner = prefs.getString("owner:$id", null)?.let {
                StandardMessageCodec.INSTANCE.decodeMessage(ByteBuffer.wrap(Base64.decode(it, Base64.NO_WRAP)))
            }
            val row = byId[id]
            if (row != null && (row["enabled"] == true || row["oneTimeStatus"] == "fired") &&
                snoozeOwner(row) == owner && AlarmPlanner.keepSnooze(due, now, desired[id])) {
                setAlarm(id, due, revision, snooze = true)
            } else cancelSnooze(id, revision)
        }
        val previous = prefs.all.keys.filter { it.startsWith("due:") }.map { it.substringAfter(':').toLong() }.toSet()
        for (id in AlarmPlanner.obsolete(previous, desired)) {
            manager.cancel(pending(id, 0, revision))
            check(prefs.edit().remove("due:$id").commit())
        }
        for (row in activeRows) {
            val id = integer(row["id"])
            val due = desired[id]
            if (due != null) schedule(id, due, revision)
            else {
                val rule = NativeRule.parse(row)
                if (rule.active && (row["schedule"] as Map<*, *>)["type"] == "oneTime") {
                    val local = rule.start!!.atStartOfDay().plusMinutes(rule.firstMinute.toLong())
                    val missed = local.atZone(zone).toInstant().toEpochMilli()
                    if (!store.hasDelivery("$id:$missed:regular:fired")) record(row, missed, "missed")
                }
            }
        }
        when {
            !NotificationManagerCompat.from(context).areNotificationsEnabled() -> "blocked"
            !exact() -> "approximate"
            else -> "scheduled"
        }
    }

    fun deliver(id: Long, due: Long, revision: Long, snooze: Boolean) = synchronized(lock) {
        val snapshot = store.readSnapshot() ?: return@synchronized
        val slot = if (snooze) "snooze:$id" else "due:$id"
        if (integer(snapshot["revision"]) != revision || prefs.getLong(slot, -1) != due) return@synchronized
        val row = rows(snapshot).firstOrNull { integer(it["id"]) == id } ?: return@synchronized
        val kind = if (snooze) "snooze" else "regular"
        val occurrence = "$id:$due:$kind"
        if (!store.hasDelivery("$occurrence:fired") && !store.hasDelivery("$occurrence:missed")) {
            val posted = post(id, row)
            record(row, due, if (posted) "fired" else "missed", kind)
        }
        if (snooze) {
            cancelSnooze(id, revision)
            return@synchronized
        }
        val next = NativeNextOccurrence.next(NativeRule.parse(row), maxOf(due, System.currentTimeMillis()), ZoneId.systemDefault())
        if (prefs.contains("snooze:$id") && prefs.getLong("snooze:$id", -1) == next) cancelSnooze(id, revision)
        if (next != null) schedule(id, next, revision)
        else check(prefs.edit().remove("due:$id").commit())
    }

    private fun post(id: Long, row: Map<*, *>): Boolean {
        val notifications = context.getSystemService(NotificationManager::class.java)
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= 26) {
            notifications.createNotificationChannel(NotificationChannel(CHANNEL, "Reminders", NotificationManager.IMPORTANCE_HIGH))
            if (notifications.getNotificationChannel(CHANNEL).importance == NotificationManager.IMPORTANCE_NONE) return false
        }
        val notification = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(row["title"] as String).setContentText(row["message"] as String)
            .setAutoCancel(true).build()
        return try {
            notifications.notify("reminder", code(id), notification)
            true
        } catch (_: SecurityException) { false }
    }
}

class ReminderAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        runAlarmWork {
            ReminderAlarms(context).deliver(intent.getLongExtra("id", -1),
                intent.getLongExtra("due", -1), intent.getLongExtra("revision", -1), intent.action == SNOOZE)
        }
    }
}

private const val SNOOZE = "com.example.remindme_app.SNOOZE_ALARM"

private val receiverExecutor = Executors.newSingleThreadExecutor()

internal fun BroadcastReceiver.runAlarmWork(operation: () -> Unit) {
    val result = goAsync()
    receiverExecutor.execute {
        try {
            operation()
        } catch (error: Exception) {
            Log.e("ReminderAlarms", "Alarm operation failed and will be retried on reconciliation", error)
        } finally {
            result.finish()
        }
    }
}
