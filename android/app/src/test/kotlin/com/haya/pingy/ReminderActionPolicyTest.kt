package com.haya.pingy

import java.time.Instant
import java.time.ZoneId
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ReminderActionPolicyTest {
    private val zone = ZoneId.of("UTC")
    private val monday = Instant.parse("2026-11-23T00:00:00Z").toEpochMilli()

    @Test fun intervalSnoozeStaysInsideOriginalWindowIncludingOvernight() {
        val row = row(mapOf("type" to "interval", "startMinute" to 1320,
            "endMinute" to 60, "intervalMinutes" to 30, "weekdays" to listOf(1)))
        assertTrue(ReminderActionPolicy.allowsSnooze(row, monday + 23 * hour, monday + 24 * hour, zone))
        assertFalse(ReminderActionPolicy.allowsSnooze(row, monday + 23 * hour, monday + 26 * hour, zone))
    }

    @Test fun oneTimeSnoozeCannotLeaveItsSelectedDay() {
        val row = row(mapOf("type" to "oneTime", "date" to "2026-11-23", "minute" to 1430))
        assertTrue(ReminderActionPolicy.allowsSnooze(row, monday + 1430 * minute, monday + 1435 * minute, zone))
        assertFalse(ReminderActionPolicy.allowsSnooze(row, monday + 1430 * minute, monday + 1440 * minute, zone))
    }

    private fun row(schedule: Map<String, Any>) = mapOf(
        "id" to 8, "enabled" to true, "oneTimeStatus" to "scheduled", "schedule" to schedule)
    private companion object { const val minute = 60_000L; const val hour = 3_600_000L }
}
