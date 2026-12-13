package com.haya.pingy

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import io.flutter.plugin.common.StandardMessageCodec
import java.nio.ByteBuffer
import java.time.ZoneId
import java.util.concurrent.Executors

internal class ReminderAlarms(
    private val store: ReminderScheduleStore,
    private val slots: AlarmSlots,
    private val backend: AlarmBackend,
    private val clock: () -> Long,
    private val currentZone: () -> ZoneId
) {
    constructor(context: Context) : this(ReminderScheduleStore(context.filesDir), AndroidAlarmSlots(context),
        AndroidAlarmBackend(context), System::currentTimeMillis, ZoneId::systemDefault)

    companion object { val lock = Any() }

    fun replaceSnapshot(value: Map<*, *>): Long = synchronized(lock) {
        backend.setRecovery(true)
        store.replaceSnapshot(value)
    }

    private fun schedule(id: Long, due: Long, revision: Long) {
        slots.update(mapOf("due:$id" to due))
        backend.install(id, due, revision)
    }

    // The action handler validates the occurrence and allowed window before calling this.
    fun scheduleSnooze(id: Long, due: Long, revision: Long): Boolean = synchronized(lock) {
        val snapshot = store.readSnapshot() ?: return@synchronized false
        if (integer(snapshot["revision"]) != revision) return@synchronized false
        val row = rows(snapshot).firstOrNull { integer(it["id"]) == id } ?: return@synchronized false
        if (!AlarmPlanner.keepSnooze(due, clock(), slots.read("due:$id") as? Long)) {
            return@synchronized false
        }
        cancelSnooze(id)
        val encoded = requireNotNull(StandardMessageCodec.INSTANCE.encodeMessage(snoozeOwner(row)))
        val bytes = ByteArray(encoded.position())
        encoded.flip()
        encoded.get(bytes)
        slots.update(mapOf("snooze:$id" to due, "owner:$id" to
            bytes.joinToString("") { "%02x".format(it.toInt() and 0xff) }))
        backend.install(id, due, revision, snooze = true)
        true
    }

    private fun snoozeOwner(row: Map<*, *>) = row.filterKeys { it != "enabled" && it != "oneTimeStatus" }

    private fun cancelSnooze(id: Long) {
        backend.cancel(id, snooze = true)
        slots.update(mapOf("snooze:$id" to null, "owner:$id" to null))
    }

    fun handleAction(id: Long, due: Long, kind: String, action: String, token: String): Boolean = synchronized(lock) {
        if (kind !in listOf("regular", "snooze") || action !in listOf("dismiss", "snooze")) return@synchronized false
        val occurrence = "$id:$due:$kind"
        val snapshot = store.readSnapshot() ?: return@synchronized false
        val row = rows(snapshot).firstOrNull { integer(it["id"]) == id } ?: return@synchronized false
        if (slots.read("shown:$id") != occurrence || ReminderActionPolicy.token(row) != token ||
            !store.hasDelivery("$occurrence:fired") || store.hasDelivery("$occurrence:dismissed") ||
            store.hasDelivery("$occurrence:snoozed")) return@synchronized false
        if (action == "snooze") {
            val target = clock() + integer(snapshot["snoozeMinutes"]) * 60_000L
            if (!ReminderActionPolicy.allowsSnooze(row, due, target, currentZone()) ||
                !scheduleSnooze(id, target, integer(snapshot["revision"]))) return@synchronized false
        }
        store.appendDelivery(mapOf("occurrenceId" to occurrence, "reminderId" to id,
            "scheduledAt" to due, "kind" to kind,
            "result" to if (action == "snooze") "snoozed" else "dismissed"))
        slots.update(mapOf("shown:$id" to null))
        backend.cancelNotification(id)
        true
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
        backend.setRecovery(true)
        val snapshot = store.readSnapshot() ?: run {
            backend.setRecovery(false)
            return@synchronized "scheduled"
        }
        reconcileRows(integer(snapshot["revision"]), rows(snapshot), slots.keys())
        backend.reconcileChannels(rows(snapshot), snapshot["defaultSound"] as Map<*, *>)
        val status = backend.status()
        backend.setRecovery(false)
        status
    }

    private fun reconcileRows(revision: Long, rows: List<Map<*, *>>, slotKeys: Collection<String>) {
        val now = clock()
        val zone = currentZone()
        val consumed = store.consumedOneTimes()
        val activeRows = rows.filterNot { row ->
            val schedule = row["schedule"] as Map<*, *>
            schedule["type"] == "oneTime" &&
                "${row["id"]}:${(schedule["date"] as String).substringBefore('T')}:${schedule["minute"]}" in consumed
        }
        val desired = AlarmPlanner.future(activeRows, now, zone)
        val byId = rows.associateBy { integer(it["id"]) }
        for (key in slotKeys.filter { it.startsWith("snooze:") }) {
            val id = key.substringAfter(':').toLong()
            val due = slots.read(key) as Long
            val owner = (slots.read("owner:$id") as? String)?.let {
                StandardMessageCodec.INSTANCE.decodeMessage(ByteBuffer.wrap(
                    it.chunked(2).map { pair -> pair.toInt(16).toByte() }.toByteArray()))
            }
            val row = byId[id]
            if (row != null && (row["enabled"] == true || row["oneTimeStatus"] == "fired") &&
                snoozeOwner(row) == owner && AlarmPlanner.keepSnooze(due, now, desired[id])) {
                backend.install(id, due, revision, snooze = true)
            } else cancelSnooze(id)
        }
        val previous = slotKeys.filter { it.startsWith("due:") }.map { it.substringAfter(':').toLong() }.toSet()
        for (id in AlarmPlanner.obsolete(previous, desired)) {
            backend.cancel(id)
            slots.update(mapOf("due:$id" to null))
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
    }

    fun deliver(id: Long, due: Long, revision: Long, snooze: Boolean) = synchronized(lock) {
        val snapshot = store.readSnapshot() ?: return@synchronized
        val slot = if (snooze) "snooze:$id" else "due:$id"
        if (slots.read(slot) != due) return@synchronized
        val accepted = integer(snapshot["revision"])
        val row = rows(snapshot).firstOrNull { integer(it["id"]) == id }
        if (accepted != revision) {
            // An older alarm may still represent the current rule at this instant.
            if (snooze || row == null ||
                NativeNextOccurrence.next(NativeRule.parse(row), due - 1, currentZone()) != due) {
                val ownSlots = listOf("due:$id", "snooze:$id").filter { slots.read(it) != null }
                reconcileRows(accepted, listOfNotNull(row), ownSlots)
                return@synchronized
            }
        }
        if (row == null) return@synchronized
        val kind = if (snooze) "snooze" else "regular"
        val occurrence = "$id:$due:$kind"
        if (!store.hasDelivery("$occurrence:fired") && !store.hasDelivery("$occurrence:missed")) {
            val posted = backend.post(id, row + mapOf(
                "showOnLockScreen" to (snapshot["showOnLockScreen"] ?: true),
                "defaultSound" to snapshot["defaultSound"],
                "occurrenceDue" to due, "occurrenceKind" to kind,
                "actionToken" to ReminderActionPolicy.token(row),
                "snoozeMinutes" to snapshot["snoozeMinutes"]
            ))
            if (posted) slots.update(mapOf("shown:$id" to occurrence))
            record(row, due, if (posted) "fired" else "missed", kind)
        }
        if (snooze) {
            cancelSnooze(id)
            return@synchronized
        }
        val next = NativeNextOccurrence.next(NativeRule.parse(row), maxOf(due, clock()), currentZone())
        if (next != null && slots.read("snooze:$id") == next) cancelSnooze(id)
        if (next != null) schedule(id, next, accepted)
        else slots.update(mapOf("due:$id" to null))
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

class ReminderActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        runAlarmWork {
            ReminderAlarms(context).handleAction(
                intent.getLongExtra("id", -1), intent.getLongExtra("due", -1),
                intent.getStringExtra("kind").orEmpty(), intent.getStringExtra("action").orEmpty(),
                intent.getStringExtra("token").orEmpty()
            )
        }
    }
}

internal const val SNOOZE = "com.haya.pingy.SNOOZE_ALARM"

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
