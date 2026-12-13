package com.haya.pingy

import java.security.MessageDigest

internal object ReminderChannelIdentity {
    fun id(reminderId: Long, soundType: String, soundUri: String?, vibrate: Boolean): String {
        val value = "$reminderId|$soundType|${soundUri.orEmpty()}|$vibrate"
        val digest = MessageDigest.getInstance("SHA-256").digest(value.toByteArray(Charsets.UTF_8))
        val revision = digest.take(8).joinToString("") { "%02x".format(it.toInt() and 0xff) }
        return "reminder_${reminderId}_$revision"
    }
}
