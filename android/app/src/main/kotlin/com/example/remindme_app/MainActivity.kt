package com.example.remindme_app

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val store = ReminderScheduleStore(applicationContext.filesDir)
        MethodChannel(messenger, "remindme/reminder_scheduler",
            io.flutter.plugin.common.StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "snapshotRevision" -> result.success(store.readSnapshot()?.get("revision") ?: 0)
                    "getReadiness" -> result.success(NotificationReadiness.from(applicationContext).asMap())
                    "openExactAlarmSettings" -> runOnUiThread { result.success(openSettings(
                        Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).setData(
                            android.net.Uri.parse("package:$packageName")))) }
                    "openNotificationSettings" -> runOnUiThread { result.success(openSettings(
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName))) }
                    "reconcileAlarms" -> result.success(ReminderAlarms(applicationContext).reconcile())
                    "replaceSnapshot" -> result.success(
                        ReminderAlarms(applicationContext).replaceSnapshot(requireNotNull(call.arguments as? Map<*, *>))
                    )
                    "drainDeliveryJournal" -> {
                        val ids = call.argument<List<*>>("acknowledgedEventIds").orEmpty()
                        result.success(store.drainDeliveryJournal(ids.map { requireNotNull(it as? String) }))
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("scheduler_error", e.message ?: "Scheduler operation failed", null)
            }
        }
    }

    private fun openSettings(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (_: android.content.ActivityNotFoundException) {
        false
    } catch (_: SecurityException) {
        false
    }
}
