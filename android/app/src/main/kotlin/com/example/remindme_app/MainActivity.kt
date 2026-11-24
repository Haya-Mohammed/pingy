package com.example.remindme_app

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
                    "reconcileAlarms" -> result.success(ReminderAlarms(applicationContext).reconcile())
                    "replaceSnapshot" -> synchronized(ReminderAlarms.lock) {
                        result.success(store.replaceSnapshot(requireNotNull(call.arguments as? Map<*, *>)))
                    }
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
}
