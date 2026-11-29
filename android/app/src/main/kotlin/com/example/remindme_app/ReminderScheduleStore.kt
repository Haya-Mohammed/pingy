package com.example.remindme_app

import android.system.Os
import android.system.OsConstants
import io.flutter.plugin.common.StandardMessageCodec
import java.io.File
import java.nio.ByteBuffer

internal class ReminderScheduleStore(
    private val directory: File,
    private val syncDirectory: (File) -> Unit = { parent ->
        val fd = Os.open(parent.path, OsConstants.O_RDONLY, 0)
        try {
            Os.fsync(fd)
        } finally {
            Os.close(fd)
        }
    },
    private val replaceFile: (File, File) -> Unit = { source, target -> Os.rename(source.path, target.path) }
) {
    private val snapshot = File(directory, "reminder-rules-v1")
    private val journal = File(directory, "reminder-delivery-v1")

    companion object {
        // The activity and background receivers may open distinct store instances.
        private val lock = Any()
    }

    private fun read(file: File): Any? {
        if (!file.exists()) return null
        return StandardMessageCodec.INSTANCE.decodeMessage(ByteBuffer.wrap(file.readBytes()))
    }

    private fun write(file: File, value: Any) {
        val encoded = requireNotNull(StandardMessageCodec.INSTANCE.encodeMessage(value))
        val bytes = ByteArray(encoded.position())
        encoded.flip()
        encoded.get(bytes)
        val temporary = File.createTempFile(file.name, ".tmp", file.parentFile)
        try {
            temporary.outputStream().use {
                it.write(bytes)
                it.fd.sync()
            }
            // Android's same-directory rename atomically replaces the old file.
            replaceFile(temporary, file)
            syncDirectory(directory)
        } finally {
            temporary.delete()
        }
    }

    fun readSnapshot(): Map<*, *>? = synchronized(lock) { read(snapshot) as Map<*, *>? }

    fun replaceSnapshot(value: Map<*, *>): Long = synchronized(lock) {
        require(integer(value["schemaVersion"]) == 1L) { "Unsupported schemaVersion" }
        val revision = integer(value["revision"])
        require(revision >= 0)
        val previous = readSnapshot()
        if (previous != null) {
            val accepted = integer(previous["revision"])
            if (revision == accepted && previous == value) {
                // Rename may have succeeded on a previous attempt whose directory sync failed.
                syncDirectory(directory)
                return@synchronized revision
            }
            require(revision > accepted) { "Stale or conflicting snapshot revision" }
        }
        require(integer(value["snoozeMinutes"]) > 0)
        require(value["showOnLockScreen"] == null || value["showOnLockScreen"] is Boolean)
        validateSound(value["defaultSound"])
        val ids = mutableSetOf<Long>()
        for (row in requireNotNull(value["reminders"] as? List<*>)) {
            require(row is Map<*, *>)
            require(ids.add(integer(row["id"]))) { "Duplicate reminder id" }
            require(!(row["title"] as? String).isNullOrBlank())
            require(row["message"] is String && row["vibrate"] is Boolean)
            require(row["iconKey"] == null || row["iconKey"] is String)
            validateSound(row["sound"])
            NativeRule.parse(row)
        }
        write(snapshot, value)
        revision
    }

    private fun validateSound(value: Any?) {
        require(value is Map<*, *>)
        when (value["type"]) {
            "default" -> Unit
            "deviceUri", "pickedDocument" -> require(!(value["uri"] as? String).isNullOrBlank())
            else -> throw IllegalArgumentException("Unknown sound type")
        }
    }

    @Suppress("UNCHECKED_CAST")
    private fun entries() = read(journal) as List<Map<String, Any?>>? ?: emptyList()

    fun hasDelivery(eventId: String) = synchronized(lock) { entries().any { it["eventId"] == eventId } }

    private fun completedRule(entry: Map<String, Any?>): String? {
        (entry["oneTimeKey"] as? String)?.let { return it }
        if (entry["kind"] != "regular" || entry["result"] !in listOf("fired", "missed")) return null
        val date = entry["oneTimeDate"] as? String ?: return null
        return "${entry["reminderId"]}:$date:${entry["oneTimeMinute"]}"
    }

    fun consumedOneTimes() = synchronized(lock) { entries().mapNotNull(::completedRule).toSet() }

    fun appendDelivery(entry: Map<String, Any?>) = synchronized(lock) {
        val occurrence = entry["occurrenceId"]
        require(occurrence is String && occurrence.isNotBlank())
        val result = entry["result"]
        require(result in listOf("fired", "missed", "dismissed", "snoozed"))
        val eventId = "$occurrence:$result"
        val current = entries()
        if (current.none { it["eventId"] == eventId }) {
            write(journal, current + (entry + ("eventId" to eventId)))
        } else {
            syncDirectory(directory)
        }
    }

    fun drainDeliveryJournal(acknowledgedEventIds: List<String> = emptyList()): List<Map<String, Any?>> =
        synchronized(lock) {
            val current = entries()
            val acknowledged = acknowledgedEventIds.toSet()
            val pending = current.filter { it.containsKey("result") }
            if (pending.any { it["eventId"] in acknowledged }) {
                // Retain only the stable ID once Hive has committed the event.
                write(journal, current.map { entry ->
                    if (entry["eventId"] !in acknowledged) entry
                    else buildMap {
                        put("eventId", entry["eventId"])
                        completedRule(entry)?.let { put("oneTimeKey", it) }
                    }
                })
            } else if (journal.exists()) {
                syncDirectory(directory)
            }
            pending.filterNot { it["eventId"] in acknowledged }
        }
}
