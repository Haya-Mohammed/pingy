package com.haya.pingy

import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit
import io.flutter.plugin.common.StandardMessageCodec
import java.security.MessageDigest

internal object ReminderActionPolicy {
    fun token(row: Map<*, *>): String {
        val owner = row.filterKeys { it !in listOf("enabled", "oneTimeStatus") }
        val encoded = requireNotNull(StandardMessageCodec.INSTANCE.encodeMessage(owner))
        val bytes = ByteArray(encoded.position())
        encoded.flip()
        encoded.get(bytes)
        return MessageDigest.getInstance("SHA-256").digest(bytes)
            .joinToString("") { "%02x".format(it.toInt() and 0xff) }
    }

    fun allowsSnooze(row: Map<*, *>, occurrence: Long, target: Long, zone: ZoneId): Boolean {
        if (target <= occurrence) return false
        val schedule = row["schedule"] as? Map<*, *> ?: return false
        val original = Instant.ofEpochMilli(occurrence).atZone(zone).toLocalDateTime()
        val delayed = Instant.ofEpochMilli(target).atZone(zone).toLocalDateTime()
        val type = schedule["type"]
        if (type == "oneTime") {
            val date = LocalDate.parse((schedule["date"] as String).substringBefore('T'))
            return original.toLocalDate() == date && delayed.toLocalDate() == date
        }
        val first = if (type == "interval") integer(schedule["startMinute"]).toInt()
            else integer(schedule["minute"]).toInt()
        val last = if (type == "interval") integer(schedule["endMinute"]).toInt()
            else 1439
        val originalMinute = original.hour * 60 + original.minute
        val anchor = if (type == "interval" && last < first && originalMinute < first)
            original.toLocalDate().minusDays(1) else original.toLocalDate()
        val start = (schedule["startDate"] as? String)?.substringBefore('T')?.let(LocalDate::parse)
        val end = (schedule["endDate"] as? String)?.substringBefore('T')?.let(LocalDate::parse)
        if (start != null && anchor < start || end != null && anchor > end) return false
        if (anchor.dayOfWeek.value !in (schedule["weekdays"] as List<*>).map(::integer).map(Long::toInt)) return false
        val offset = ChronoUnit.MINUTES.between(anchor.atStartOfDay(), delayed)
        return if (type == "interval") offset in first.toLong()..(if (last < first) last + 1440L else last.toLong())
            else delayed.toLocalDate() == original.toLocalDate()
    }
}
