package com.example.remindme_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class ReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        runAlarmWork { ReminderAlarms(context).reconcile() }
    }
}
