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
    private fun store() = ReminderScheduleStore(folder.root) { source, target ->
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
}
