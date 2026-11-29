package com.example.remindme_app

import java.time.Instant
import java.time.ZoneId
import org.junit.Assert.*
import org.junit.Test

class NativeNextOccurrenceTest {
    private fun millis(value: String) = Instant.parse(value).toEpochMilli()
    private fun next(schedule: Map<String, Any>, cutoff: String, zone: String = "UTC",
                     enabled: Boolean = true, status: String = "scheduled"): Long? {
        val rule = NativeRule.parse(mapOf("enabled" to enabled, "oneTimeStatus" to status, "schedule" to schedule))
        return NativeNextOccurrence.next(rule, millis(cutoff), ZoneId.of(zone))
    }
    private val monday = "2026-11-23T00:00:00Z"
    private val interval = mapOf("type" to "interval", "weekdays" to listOf(1),
        "startMinute" to 540, "endMinute" to 1020, "intervalMinutes" to 30)

    @Test fun intervalAcceptsOnlyFourteenMinutesThroughOneDay() {
        for (minutes in listOf(14, 1440)) {
            assertEquals(minutes.toLong(), NativeRule.parse(mapOf(
                "enabled" to true, "oneTimeStatus" to "scheduled",
                "schedule" to (interval + ("intervalMinutes" to minutes))
            )).step)
        }
        for (minutes in listOf(13, 1441)) {
            assertThrows(IllegalArgumentException::class.java) {
                NativeRule.parse(mapOf("enabled" to true, "oneTimeStatus" to "scheduled",
                    "schedule" to (interval + ("intervalMinutes" to minutes))))
            }
        }
    }

    @Test fun intervalBoundariesAndClockJump() {
        assertEquals(millis("2026-11-23T09:00:00Z"), next(interval, monday))
        assertEquals(millis("2026-11-23T09:30:00Z"), next(interval, "2026-11-23T09:00:00Z"))
        assertEquals(millis("2026-11-23T17:00:00Z"), next(interval, "2026-11-23T16:45:00Z"))
        assertEquals(millis("2026-11-30T09:00:00Z"), next(interval, "2026-11-23T17:00:00Z"))
    }
    @Test fun overnightUsesStartDateAndWeekday() {
        val overnight = interval + mapOf("startMinute" to 1320, "endMinute" to 360, "intervalMinutes" to 120,
            "startDate" to monday, "endDate" to monday)
        for (hour in listOf("00" to "02", "02" to "04", "04" to "06")) {
            assertEquals(millis("2026-11-24T${hour.second}:00:00Z"), next(overnight, "2026-11-24T${hour.first}:00:00Z"))
        }
        assertNull(next(overnight, "2026-11-24T06:00:00Z"))
    }
    @Test fun gapAndOverlap() {
        val sunday = mapOf("type" to "fixedTime", "weekdays" to listOf(7), "minute" to 150)
        val ny = "America/New_York"
        assertEquals(millis("2026-03-15T06:30:00Z"), next(sunday, "2026-03-08T00:00:00Z", ny))
        val fold = sunday + ("minute" to 90)
        assertEquals(millis("2026-11-01T05:30:00Z"), next(fold, "2026-11-01T00:00:00Z", ny))
        assertEquals(millis("2026-11-08T06:30:00Z"), next(fold, "2026-11-01T05:30:00Z", ny))
    }
    @Test fun oneTimeAndZoneChange() {
        val once = mapOf("type" to "oneTime", "date" to monday, "minute" to 540)
        assertEquals(millis("2026-11-23T09:00:00Z"), next(once, monday))
        assertEquals(millis("2026-11-23T14:00:00Z"), next(once, monday, "America/New_York"))
        assertNull(next(once, "2026-11-23T09:00:00Z"))
        assertNull(next(once, monday, enabled = false))
        assertNull(next(once, monday, status = "fired"))
    }
}
