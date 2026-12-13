package com.haya.pingy

import java.nio.file.Files
import java.nio.file.StandardCopyOption.REPLACE_EXISTING
import java.time.Instant
import java.time.ZoneId
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class ReminderAlarmReceiverTest {
    @get:Rule val folder = TemporaryFolder()
    private val backend = FakeBackend()
    private var now = Instant.parse("2026-11-24T08:00:00Z").toEpochMilli()
    private val due = now + 3_600_000
    private val values = mutableMapOf<String, Any>()
    private val slots = object : AlarmSlots {
        override fun read(key: String) = values[key]
        override fun keys() = values.keys.toSet()
        override fun update(changes: Map<String, Any?>) {
            changes.forEach { (key, value) -> if (value == null) values.remove(key) else values[key] = value }
        }
    }
    private fun store() = ReminderScheduleStore(folder.root, {}) { source, target ->
        Files.move(source.toPath(), target.toPath(), REPLACE_EXISTING)
    }
    private fun receiver() = ReminderAlarms(store(), slots, backend, { now }, { ZoneId.of("UTC") })
    private val sound = mapOf("type" to "default")
    private fun snapshot(revision: Long, oneTime: Boolean = false) = mapOf(
        "revision" to revision, "schemaVersion" to 1, "defaultSound" to sound, "snoozeMinutes" to 10,
        "reminders" to listOf(mapOf("id" to 8, "enabled" to true, "oneTimeStatus" to "scheduled",
            "title" to "Walk", "message" to "", "vibrate" to true, "sound" to sound,
            "schedule" to if (oneTime) mapOf("type" to "oneTime", "minute" to 540, "date" to "2026-11-24")
            else mapOf("type" to "fixedTime", "minute" to 540, "weekdays" to (1..7).toList()))))

    @Test fun blockedOneTimeIsMissedAndNeverReplayed() {
        backend.allowed = false
        receiver().replaceSnapshot(snapshot(1, true))
        assertEquals("blocked", receiver().reconcile())
        now = due
        receiver().deliver(8, due, 1, false)
        val result = store().drainDeliveryJournal().single()
        assertEquals("missed", result["result"])
        backend.allowed = true
        receiver().reconcile()
        receiver().deliver(8, due, 1, false)
        assertEquals(1, backend.posts)
        assertNull(slots.read("due:8"))
    }

    @Test fun lockScreenPreferenceReachesPostedNotification() {
        receiver().replaceSnapshot(snapshot(1) + ("showOnLockScreen" to false))
        receiver().reconcile()
        now = due
        receiver().deliver(8, due, 1, false)
        assertEquals(false, backend.lastPostedRow?.get("showOnLockScreen"))
    }

    @Test fun oldRevisionDeliveryAfterSnapshotReplacementPostsAndInstallsItsSuccessor() {
        receiver().replaceSnapshot(snapshot(1))
        receiver().reconcile()
        receiver().replaceSnapshot(snapshot(2))
        assertTrue(backend.recoveryArmed)
        now = due
        receiver().deliver(8, due, 1, false)
        assertEquals(1, backend.posts)
        assertEquals(due + 86_400_000 to 2L, backend.alarms[8L])
    }

    @Test fun recoveryAlarmInstallsFirstAlarmAfterProcessDiesAtSnapshotReplacement() {
        receiver().replaceSnapshot(snapshot(1))
        assertTrue(backend.recoveryArmed)
        assertTrue(backend.alarms.isEmpty())
        receiver().reconcile()
        assertEquals(due to 1L, backend.alarms[8L])
        assertFalse(backend.recoveryArmed)
    }

    @Test fun recoveryRetriesAnInterruptedAlarmInstallation() {
        receiver().replaceSnapshot(snapshot(1))
        backend.failInstall = true
        assertThrows(IllegalStateException::class.java) { receiver().reconcile() }
        assertTrue(backend.recoveryArmed)
        backend.failInstall = false
        receiver().reconcile()
        assertEquals(due to 1L, backend.alarms[8L])
        assertFalse(backend.recoveryArmed)
    }

    @Test fun supersededAlarmCannotDeliverADeletedReminder() {
        receiver().replaceSnapshot(snapshot(1))
        receiver().reconcile()
        receiver().replaceSnapshot(snapshot(2) + ("reminders" to emptyList<Any>()))
        now = due
        receiver().deliver(8, due, 1, false)
        assertEquals(0, backend.posts)
        assertFalse(backend.alarms.containsKey(8L))
    }

    @Test fun reconcileRetiresDeletedReminderChannels() {
        receiver().replaceSnapshot(snapshot(1))
        receiver().reconcile()
        assertEquals(listOf(8L), backend.channelReminders)
        receiver().replaceSnapshot(snapshot(2) + ("reminders" to emptyList<Any>()))
        receiver().reconcile()
        assertEquals(emptyList<Long>(), backend.channelReminders)
    }

    @Test fun deletedReminderCannotConsumeAnotherQueuedOccurrenceAtTheSameTime() {
        val current = snapshot(2)
        val survivor = (current["reminders"] as List<*>).single() as Map<*, *>
        val deleted = survivor + ("id" to 9)
        receiver().replaceSnapshot(snapshot(1) + ("reminders" to listOf(deleted, survivor)))
        receiver().reconcile()
        receiver().replaceSnapshot(current)
        now = due
        receiver().deliver(9, due, 1, false)
        receiver().deliver(8, due, 1, false)
        assertEquals(1, backend.posts)
        assertEquals(due + 86_400_000 to 2L, backend.alarms[8L])
        assertFalse(backend.alarms.containsKey(9L))
        assertEquals(8L, store().drainDeliveryJournal().single()["reminderId"])
    }

    @Test fun dismissClearsOnlyTheShownOccurrenceAndKeepsTheRegularAnchor() {
        receiver().replaceSnapshot(snapshot(1))
        receiver().reconcile()
        now = due
        receiver().deliver(8, due, 1, false)
        val token = backend.lastPostedRow?.get("actionToken") as String
        assertTrue(receiver().handleAction(8, due, "regular", "dismiss", token))
        assertFalse(receiver().handleAction(8, due, "regular", "dismiss", token))
        assertEquals(due + 86_400_000 to 1L, backend.alarms[8L])
        assertEquals(1, backend.clearedNotifications)
    }

    @Test fun staleActionAfterReminderEditCannotSnooze() {
        receiver().replaceSnapshot(snapshot(1))
        receiver().reconcile()
        now = due
        receiver().deliver(8, due, 1, false)
        val token = backend.lastPostedRow?.get("actionToken") as String
        val edited = (snapshot(2)["reminders"] as List<*>).single() as Map<*, *>
        receiver().replaceSnapshot(snapshot(2) + ("reminders" to listOf(edited + ("title" to "Run"))))
        assertFalse(receiver().handleAction(8, due, "regular", "snooze", token))
    }

    @Test fun snoozeKeepsRegularAlarmAndOnlyOneDelayedSlot() {
        receiver().replaceSnapshot(snapshot(1))
        receiver().reconcile()
        now = due
        receiver().deliver(8, due, 1, false)
        val token = backend.lastPostedRow?.get("actionToken") as String
        assertTrue(receiver().handleAction(8, due, "regular", "snooze", token))
        assertEquals(due + 600_000, slots.read("snooze:8"))
        assertEquals(due + 86_400_000, slots.read("due:8"))
        assertFalse(receiver().handleAction(8, due, "regular", "snooze", token))
    }

    @Test fun twoDueRemindersKeepSeparateShownOccurrences() {
        val first = (snapshot(1)["reminders"] as List<*>).single() as Map<*, *>
        receiver().replaceSnapshot(snapshot(1) + ("reminders" to listOf(first, first + ("id" to 9))))
        receiver().reconcile()
        now = due
        receiver().deliver(8, due, 1, false)
        receiver().deliver(9, due, 1, false)
        assertEquals(2, backend.posts)
        assertEquals("8:$due:regular", slots.read("shown:8"))
        assertEquals("9:$due:regular", slots.read("shown:9"))
    }

    private class FakeBackend : AlarmBackend {
        var recoveryArmed = false
        var allowed = true
        var failInstall = false
        var posts = 0
        var clearedNotifications = 0
        var lastPostedRow: Map<*, *>? = null
        var channelReminders = emptyList<Long>()
        val alarms = mutableMapOf<Long, Pair<Long, Long>>()
        override fun setRecovery(enabled: Boolean) { recoveryArmed = enabled }
        override fun install(id: Long, due: Long, revision: Long, snooze: Boolean) {
            check(!failInstall)
            alarms[id] = due to revision
        }
        override fun cancel(id: Long, snooze: Boolean) { alarms.remove(id) }
        override fun post(id: Long, row: Map<*, *>): Boolean {
            posts++
            lastPostedRow = row
            return allowed
        }
        override fun cancelNotification(id: Long) { clearedNotifications++ }
        override fun status() = if (allowed) "scheduled" else "blocked"
        override fun reconcileChannels(rows: List<Map<*, *>>, defaultSound: Map<*, *>) {
            channelReminders = rows.map { integer(it["id"]) }
        }
    }
}
