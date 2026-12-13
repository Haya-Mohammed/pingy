package com.haya.pingy

internal data class ResolvedReminderSound(
    val type: String,
    val uri: String?,
    val repairRequired: Boolean
)

internal object ReminderSoundResolver {
    fun resolve(
        selected: Map<*, *>,
        defaultSound: Map<*, *>,
        readable: (String) -> Boolean
    ): ResolvedReminderSound {
        fun usable(value: Map<*, *>): ResolvedReminderSound? {
            val type = value["type"] as? String ?: return null
            if (type == "default") return ResolvedReminderSound("default", null, false)
            val uri = value["uri"] as? String ?: return null
            return if (readable(uri)) ResolvedReminderSound(type, uri, false) else null
        }

        if (selected["type"] == "default") {
            return usable(defaultSound) ?: ResolvedReminderSound("default", null, true)
        }
        usable(selected)?.let { return it }
        val fallback = usable(defaultSound) ?: ResolvedReminderSound("default", null, false)
        return fallback.copy(repairRequired = true)
    }
}
