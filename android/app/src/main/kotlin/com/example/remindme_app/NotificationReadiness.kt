package com.example.remindme_app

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
            val blocked = Build.VERSION.SDK_INT >= 26 &&
                notifications.getNotificationChannel("reminders_v1")?.importance == NotificationManager.IMPORTANCE_NONE
            return NotificationReadiness(
                NotificationManagerCompat.from(context).areNotificationsEnabled(),
                Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms(),
                blocked
            )
        }
    }
}
