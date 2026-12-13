package com.haya.pingy

import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import androidx.core.app.NotificationManagerCompat

internal data class NotificationReadiness(
    val notificationsAllowed: Boolean,
    val exactAlarmsAllowed: Boolean,
    val channelBlocked: Boolean
) {
    val delivery: String get() = when {
        !notificationsAllowed || channelBlocked -> "blocked"
        !exactAlarmsAllowed -> "approximate"
        else -> "precise"
    }

    fun asMap() = mapOf(
        "notificationsAllowed" to notificationsAllowed,
        "exactAlarmsAllowed" to exactAlarmsAllowed,
        "channelBlocked" to channelBlocked,
        "delivery" to delivery
    )

    companion object {
        fun from(context: Context): NotificationReadiness {
            val notifications = context.getSystemService(NotificationManager::class.java)
            val alarms = context.getSystemService(AlarmManager::class.java)
            val channels = context.getSharedPreferences("reminder_channels", Context.MODE_PRIVATE)
            val blocked = Build.VERSION.SDK_INT >= 26 && channels.all.values.any { value ->
                value is String &&
                    notifications.getNotificationChannel(value)?.importance == NotificationManager.IMPORTANCE_NONE
            }
            return NotificationReadiness(
                NotificationManagerCompat.from(context).areNotificationsEnabled(),
                Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms(),
                blocked
            )
        }
    }
}
