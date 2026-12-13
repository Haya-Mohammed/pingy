package com.haya.pingy

import android.content.Intent
import android.app.Activity
import android.media.MediaMetadataRetriever
import android.media.Ringtone
import android.media.RingtoneManager
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private companion object {
        const val PICK_AUDIO = 7101
        const val PICK_DEVICE_SOUND = 7102
    }
    private var pendingSoundResult: MethodChannel.Result? = null
    private var preview: Ringtone? = null
    private var launchChannel: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        reminderFrom(intent)?.let { launchChannel?.invokeMethod("openReminder", it) }
    }

    private fun reminderFrom(intent: Intent?): Long? =
        intent?.getLongExtra("reminderId", -1)?.takeIf { it > 0 }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        launchChannel = MethodChannel(messenger, "remindme/notification_launch")
        launchChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeInitialReminder" -> {
                    result.success(reminderFrom(intent))
                    intent?.removeExtra("reminderId")
                }
                else -> result.notImplemented()
            }
        }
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
        MethodChannel(messenger, "remindme/sound_picker").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "pickAudio" -> startSoundPicker(result, PICK_AUDIO)
                    "pickDeviceSound" -> startSoundPicker(result, PICK_DEVICE_SOUND)
                    "previewSound" -> {
                        val args = call.arguments as? Map<*, *> ?: error("Missing sound")
                        val uri = if (args["type"] == "default")
                            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                        else android.net.Uri.parse(args["uri"] as String)
                        preview?.stop()
                        preview = requireNotNull(RingtoneManager.getRingtone(this, uri))
                        preview?.play()
                        result.success(null)
                    }
                    "soundAvailable" -> {
                        val uri = android.net.Uri.parse(call.arguments as String)
                        val available = try {
                            contentResolver.openFileDescriptor(uri, "r")?.use { true } ?: false
                        } catch (_: Exception) { false }
                        result.success(available)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("sound_error", error.message ?: "Sound operation failed", null)
            }
        }
    }

    private fun startSoundPicker(result: MethodChannel.Result, requestCode: Int) {
        if (pendingSoundResult != null) {
            result.error("picker_busy", "A sound picker is already open", null)
            return
        }
        pendingSoundResult = result
        val intent = if (requestCode == PICK_AUDIO) {
            Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                .setType("audio/*")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        } else {
            Intent(RingtoneManager.ACTION_RINGTONE_PICKER)
                .putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_NOTIFICATION)
                .putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, false)
        }
        try {
            startActivityForResult(intent, requestCode)
        } catch (error: Exception) {
            pendingSoundResult = null
            result.error("picker_unavailable", error.message ?: "Sound picker unavailable", null)
        }
    }

    @Deprecated("Activity result callback for Android's document and ringtone pickers")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_AUDIO && requestCode != PICK_DEVICE_SOUND) return
        val result = pendingSoundResult ?: return
        pendingSoundResult = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            result.success(null)
            return
        }
        try {
            @Suppress("DEPRECATION")
            val uri = if (requestCode == PICK_AUDIO) data.data
                else data.getParcelableExtra<android.net.Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
            if (uri == null) {
                result.success(null)
                return
            }
            if (requestCode == PICK_AUDIO) {
                val mime = contentResolver.getType(uri)
                require(mime == null || mime.startsWith("audio/")) { "Selected file is not audio" }
                contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                MediaMetadataRetriever().use { media ->
                    media.setDataSource(this, uri)
                    require(!media.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION).isNullOrBlank()) {
                        "Selected audio cannot be played"
                    }
                }
            }
            val displayName = if (requestCode == PICK_AUDIO) contentResolver.query(uri,
                arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) cursor.getString(0) else null
                } else null
            result.success(mapOf("uri" to uri.toString(), "displayName" to displayName))
        } catch (error: Exception) {
            result.error("invalid_audio", error.message ?: "Selected audio unavailable", null)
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
