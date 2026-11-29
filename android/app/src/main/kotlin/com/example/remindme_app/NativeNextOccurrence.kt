package com.example.remindme_app

import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

internal fun integer(value: Any?): Long = when (value) {
    is Int -> value.toLong()
    is Long -> value
    else -> throw IllegalArgumentException("Expected an integer")
}

internal data class NativeRule(
    val active: Boolean, val firstMinute: Int, val lastMinute: Int, val step: Long,
    val weekdays: Set<Int>, val start: LocalDate?, val end: LocalDate?
) {
    companion object {
        fun parse(record: Map<*, *>): NativeRule {
            val schedule = requireNotNull(record["schedule"] as? Map<*, *>)
            fun minute(key: String) = integer(schedule[key]).also { require(it in 0..1439) }.toInt()
            fun date(key: String) = schedule[key]?.let { LocalDate.parse((it as String).substringBefore('T')) }
            val enabled = requireNotNull(record["enabled"] as? Boolean)
            val status = record["oneTimeStatus"]
            require(status in listOf("scheduled", "fired", "missed"))
            if (schedule["type"] == "oneTime") {
                val day = requireNotNull(date("date"))
                val time = minute("minute")
                return NativeRule(enabled && status == "scheduled", time, time, 1, setOf(day.dayOfWeek.value), day, day)
            }
            val days = requireNotNull(schedule["weekdays"] as? List<*>).map {
                integer(it).also { day -> require(day in 1..7) }.toInt()
            }.toSet()
            val start = date("startDate")
            val end = date("endDate")
            require(days.isNotEmpty() && (start == null || end == null || start <= end))
            if (schedule["type"] == "fixedTime") {
                val time = minute("minute")
                return NativeRule(enabled, time, time, 1, days, start, end)
            }
            require(schedule["type"] == "interval")
            val first = minute("startMinute")
            val last = minute("endMinute")
            val step = integer(schedule["intervalMinutes"])
            require(step in 14..1440)
            return NativeRule(enabled, first, if (last < first) last + 1440 else last, step, days, start, end)
        }
    }
}

internal object NativeNextOccurrence {
    fun next(rule: NativeRule, afterEpochMillis: Long, zoneId: ZoneId): Long? {
        if (!rule.active) return null
        var anchor = Instant.ofEpochMilli(afterEpochMillis).atZone(zoneId).toLocalDate().minusDays(1)
        rule.start?.let { if (anchor < it) anchor = it }
        while (rule.end == null || anchor <= rule.end) {
            if (anchor.dayOfWeek.value in rule.weekdays) {
                var minute = rule.firstMinute
                while (true) {
                    val wall = anchor.atStartOfDay().plusMinutes(minute.toLong())
                    // ZoneRules returns no offsets for a gap, earliest instant first for a fold.
                    val offset = zoneId.rules.getValidOffsets(wall).firstOrNull()
                    val time = offset?.let { wall.toInstant(it).toEpochMilli() }
                    if (time != null && time > afterEpochMillis) return time
                    if (rule.step > rule.lastMinute - minute) break
                    minute += rule.step.toInt()
                }
            }
            anchor = anchor.plusDays(1)
        }
        return null
    }
}
