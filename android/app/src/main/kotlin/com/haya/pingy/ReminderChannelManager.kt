package com.haya.pingy

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build

internal class ReminderChannelManager(private val context: Context) {
    private val manager = context.getSystemService(NotificationManager::class.java)
    private val saved = context.getSharedPreferences("reminder_channels", Context.MODE_PRIVATE)

    private fun readable(uri: String): Boolean = try {
        context.contentResolver.openFileDescriptor(Uri.parse(uri), "r")?.use { true } ?: false
    } catch (_: Exception) {
        false
    }

    fun soundFor(row: Map<*, *>, defaultSound: Map<*, *>): ResolvedReminderSound =
        ReminderSoundResolver.resolve(row["sound"] as Map<*, *>, defaultSound, ::readable)

    fun channelFor(row: Map<*, *>, defaultSound: Map<*, *>): String? {
        val reminderId = integer(row["id"])
        val vibrate = row["vibrate"] == true
        val sound = soundFor(row, defaultSound)
        val type = sound.type
        val uri = sound.uri
        val channelId = ReminderChannelIdentity.id(reminderId, type, uri, vibrate)
        if (Build.VERSION.SDK_INT < 26) return channelId

        val key = "channel:$reminderId"
        val expectedKey = "expectedSound:$reminderId"
        val previous = saved.getString(key, null)
        val oldChannel = previous?.let(manager::getNotificationChannel)
        // An existing channel may have been customized in Android settings.
        // Never recreate or edit it while its identity is unchanged.
        val channelWasCreated = manager.getNotificationChannel(channelId) == null
        if (channelWasCreated) {
            val userSetSound = (Build.VERSION.SDK_INT >= 30 && oldChannel?.hasUserSetSound() == true) ||
                (oldChannel != null && saved.contains(expectedKey) &&
                    ReminderChannelPolicy.wasUserSoundChanged(
                        oldChannel.sound?.toString(), saved.getString(expectedKey, null)
                    ))
            val policy = ReminderChannelPolicy.next(
                requestedSound = uri,
                oldSound = oldChannel?.sound?.toString(),
                userSetSound = userSetSound,
                oldImportance = oldChannel?.importance
            )
            val channel = NotificationChannel(
                channelId, row["title"] as String, policy.importance
            )
            channel.enableVibration(vibrate)
            if (policy.sound != null || userSetSound) {
                channel.setSound(policy.sound?.let(Uri::parse), AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION).build())
            }
            manager.createNotificationChannel(channel)
        }
        val edit = saved.edit().putString(key, channelId)
        if (channelWasCreated || !saved.contains(expectedKey)) {
            edit.putString(expectedKey, manager.getNotificationChannel(channelId)?.sound?.toString())
        }
        check(edit.commit())
        if (previous != null && previous != channelId) manager.deleteNotificationChannel(previous)
        return if (manager.getNotificationChannel(channelId)?.importance == NotificationManager.IMPORTANCE_NONE)
            null else channelId
    }

    fun reconcile(rows: List<Map<*, *>>, defaultSound: Map<*, *>) {
        if (Build.VERSION.SDK_INT < 26) return
        val active = rows.filter { it["enabled"] == true }.map { integer(it["id"]) }.toSet()
        for (row in rows) {
            if (row["enabled"] == true) channelFor(row, defaultSound)
        }
        for (key in saved.all.keys.filter { it.startsWith("channel:") }) {
            val id = key.substringAfter(':').toLongOrNull() ?: continue
            if (id !in active) {
                saved.getString(key, null)?.let(manager::deleteNotificationChannel)
                check(saved.edit().remove(key).remove("expectedSound:$id").commit())
            }
        }
    }
}
