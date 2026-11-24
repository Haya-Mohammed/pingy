package com.example.remindme_app

import java.io.IOException
import java.nio.file.Files
import java.nio.file.StandardCopyOption.ATOMIC_MOVE
import java.nio.file.StandardCopyOption.REPLACE_EXISTING
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class ReminderScheduleStoreTest {
    @get:Rule val folder = TemporaryFolder()
    private fun store(sync: (java.io.File) -> Unit = {}) = ReminderScheduleStore(folder.root, syncDirectory = sync) { source, target ->
        Files.move(source.toPath(), target.toPath(), ATOMIC_MOVE, REPLACE_EXISTING)
    }
    private val snapshot = mapOf("schemaVersion" to 1, "revision" to 3L, "reminders" to emptyList<Any>(),
        "defaultSound" to mapOf("type" to "default"), "snoozeMinutes" to 10)

    @Test fun rejectsStaleRevisionAndUnknownSchemaAndKeepsDurableSnapshot() {
        assertEquals(3L, store().replaceSnapshot(snapshot))
        for (invalid in listOf(snapshot + ("revision" to 2), snapshot + ("schemaVersion" to 2))) {
            assertThrows(IllegalArgumentException::class.java) { store().replaceSnapshot(invalid) }
        }
        assertEquals(snapshot, store().readSnapshot())
    }

    @Test fun failedAtomicReplacementPreservesPreviousRevision() {
        store().replaceSnapshot(snapshot)
        val failing = ReminderScheduleStore(folder.root) { _, _ -> throw IOException("write failed") }
        assertThrows(IOException::class.java) { failing.replaceSnapshot(snapshot + ("revision" to 4)) }
        assertEquals(snapshot, store().readSnapshot())
        assertEquals(4L, store().replaceSnapshot(snapshot + ("revision" to 4)))
    }

    @Test fun journalSurvivesReplaceAndRetriesUntilExplicitAcknowledgement() {
        val fired = mapOf("occurrenceId" to "1:100:regular", "result" to "fired")
        val dismissed = fired + ("result" to "dismissed")
        store().appendDelivery(fired)
        store().appendDelivery(fired)
        store().appendDelivery(dismissed)
        store().replaceSnapshot(snapshot)
        val entries = store().drainDeliveryJournal()
        assertEquals(listOf("fired", "dismissed"), entries.map { it["result"] })
        assertEquals(entries, store().drainDeliveryJournal())
        assertEquals(entries.drop(1), store().drainDeliveryJournal(listOf(entries.first()["eventId"] as String)))
    }

    @Test fun acknowledgedSnoozeCannotBeReplayedAfterReopening() {
        val event = mapOf("occurrenceId" to "1:100:regular", "result" to "snoozed")
        store().appendDelivery(event)
        val id = store().drainDeliveryJournal().single()["eventId"] as String
        assertTrue(store().drainDeliveryJournal(listOf(id)).isEmpty())
        store().appendDelivery(event)
        assertTrue(store().drainDeliveryJournal().isEmpty())
    }

    @Test fun identicalSnapshotRetrySyncsPreviouslyRenamedFile() {
        val failed = store { directory ->
            assertEquals(folder.root, directory)
            assertEquals(snapshot, store().readSnapshot())
            throw IOException("directory sync failed")
        }
        assertThrows(IOException::class.java) { failed.replaceSnapshot(snapshot) }
        assertThrows(IOException::class.java) { failed.replaceSnapshot(snapshot) }
        var synced = false
        assertEquals(3L, store { synced = true }.replaceSnapshot(snapshot))
        assertTrue(synced)
    }

    @Test fun blockedOneTimeStaysConsumedAcrossZoneChangesAndJournalAcknowledgement() {
        val entry = mapOf("occurrenceId" to "8:100:regular", "kind" to "regular",
            "result" to "missed", "reminderId" to 8L, "oneTimeDate" to "2026-11-24",
            "oneTimeMinute" to 540)
        store().appendDelivery(entry)
        assertTrue(store().consumedOneTimes().contains("8:2026-11-24:540"))
        store().drainDeliveryJournal(listOf("8:100:regular:missed"))
        assertTrue(store().consumedOneTimes().contains("8:2026-11-24:540"))
    }

    @Test fun journalRetriesSyncPreviouslyRenamedState() {
        val event = mapOf("occurrenceId" to "1:100:regular", "result" to "snoozed")
        val failed = store { throw IOException("directory sync failed") }
        repeat(2) { assertThrows(IOException::class.java) { failed.appendDelivery(event) } }
        val id = store().drainDeliveryJournal().single()["eventId"] as String
        repeat(2) {
            assertThrows(IOException::class.java) { failed.drainDeliveryJournal(listOf(id)) }
        }
        assertTrue(store().drainDeliveryJournal(listOf(id)).isEmpty())
        store().appendDelivery(event)
        assertTrue(store().drainDeliveryJournal().isEmpty())
    }
}
