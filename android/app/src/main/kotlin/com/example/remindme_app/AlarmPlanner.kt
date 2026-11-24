package com.example.remindme_app

import java.time.ZoneId

internal object AlarmPlanner {
    fun keepSnooze(due: Long, now: Long, regular: Long?) = due > now && due != regular

    fun future(rows: List<Map<*, *>>, now: Long, zone: ZoneId): Map<Long, Long> =
        rows.mapNotNull { row ->
            NativeNextOccurrence.next(NativeRule.parse(row), now, zone)?.let { integer(row["id"]) to it }
        }.toMap()

    fun obsolete(previous: Set<Long>, desired: Map<Long, Long>) = previous - desired.keys
}
