package com.example.remindme_app

import org.junit.Assert.*
import org.junit.Test
import java.time.Instant
import java.time.ZoneId

class AlarmPlannerTest {
    private fun time(s: String) = Instant.parse(s).toEpochMilli()
    private val rule = mapOf("enabled" to true, "oneTimeStatus" to "scheduled", "schedule" to mapOf(
        "type" to "interval", "weekdays" to listOf(1), "startMinute" to 1380, "endMinute" to 60, "intervalMinutes" to 30))
    private val utc = ZoneId.of("UTC")
    @Test fun aPendingSnoozeSurvivesUntilDueUnlessTheRegularAlarmCoversIt() {
        assertTrue(AlarmPlanner.keepSnooze(200, 100, 250))
        assertFalse(AlarmPlanner.keepSnooze(200, 200, 250))
        assertFalse(AlarmPlanner.keepSnooze(200, 100, 200))
        assertTrue(AlarmPlanner.keepSnooze(200, 100, null))
    }
    @Test fun rebootUpgradeAndClockChangesRecomputeBothRemindersInsideOvernightWindow() {
        val now = time("2026-11-24T00:01:00Z")
        val rows = listOf(rule + ("id" to 1), rule + ("id" to 2))
        val expected = mapOf(1L to time("2026-11-24T00:30:00Z"), 2L to time("2026-11-24T00:30:00Z"))
        assertEquals(expected, AlarmPlanner.future(rows, now, utc))
        assertEquals(expected, AlarmPlanner.future(rows, now, utc))
        assertNotEquals(expected, AlarmPlanner.future(rows, now, ZoneId.of("Asia/Tokyo")))
        assertNotEquals(expected, AlarmPlanner.future(rows, now + 3600000L, utc))
    }

    @Test fun deletedAndPausedAlarmsAreCanceledAndEditedAlarmMoves() {
        val rows = listOf(rule + ("id" to 1) + ("enabled" to false), rule + ("id" to 3))
        val desired = AlarmPlanner.future(rows, time("2026-11-24T00:01:00Z"), utc)
        assertEquals(setOf(1L,2L), AlarmPlanner.obsolete(setOf(1L,2L,3L), desired))
        assertEquals(setOf(3L), desired.keys)
    }
}
