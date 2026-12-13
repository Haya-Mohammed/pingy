# Pingy architecture

## Data and state

`Reminder` and its one-time, fixed-time, and interval schedules live in `lib/features/reminders/domain/entities/`. `NextOccurrenceCalculator` computes upcoming occurrences using an injected `Clock` and a time-zone location. The form keeps a draft in `ReminderFormCubit`; `RemindersCubit` loads and mutates reminders through use cases and `ReminderRepository`. Hive stores reminders locally. `SettingsCubit` stores app-wide snooze duration, default sound, workdays, week start, time format, and lock-screen preference in shared preferences.

The app does not keep a response history. Delivery events in the Android native journal exist only to reconcile one-time state and retry interrupted synchronization; acknowledged entries retain stable IDs so duplicate deliveries are recognized.

## Scheduling by platform

| Platform | Scheduler | Delivery limit |
| --- | --- | --- |
| Android | A native alarm receiver holds one regular alarm per reminder and at most one snooze. A persisted snapshot lets it post and schedule the next occurrence without Flutter running. | Explicit force-stop prevents OS background restart until the app is opened. Device notification and exact-alarm permissions affect delivery. |
| Windows | A local OS notification queue is renewed by a per-user Task Scheduler task every 30 minutes while signed in. | The executable must stay at the path registered with Task Scheduler; Windows may suppress notifications. |
| Web | A page timer chooses the next occurrence and a service worker displays it. | The page must remain open on HTTPS or localhost with browser notification permission. Closing it stops delivery. |

`RemindersCubit` reconciles schedules after saves, deletes, and loads. Settings changes that affect notifications trigger a reload and reconciliation. The home screen reads Cubit state; it performs no direct persistence or platform scheduling.

## Android snapshot and delivery

`AndroidAlarmBridge` sends the complete reminder rules, default sound, snooze duration, and lock-screen setting over a method channel. `ReminderScheduleStore` atomically replaces the native snapshot and keeps a delivery journal. `ReminderAlarms` owns alarm reconciliation, one-time consumption, duplicate suppression, and action validation. The boot receiver reconciles after reboot, package replacement, time or time-zone changes, and exact-alarm permission changes.

`ReminderChannelManager` creates a channel whose ID includes reminder ID, effective sound, and vibration choice. It retires the old channel when those settings change and preserves a person's sound or importance override. A missing picked file falls back to the app default. The Android picker requests a persisted document read grant and previews audio before save. Device playback after app closure and reboot remains a required manual gate; see [Android QA](docs/qa/android-reminders.md).

Notification actions are native broadcasts, so Dismiss and Snooze work while Flutter is closed. They carry a reminder ID, scheduled instant, occurrence kind, and token for the source reminder state. The receiver rejects stale or duplicate actions. Snooze preserves the regular anchor and is unavailable outside the rule's allowed date or interval window. Notification taps open the matching reminder through the Android launch bridge; app resume reloads current state.

## UI and localization

`HomeScreen` orders active upcoming reminders by next alert and places inactive reminders afterward. The full-screen editor exposes schedule fields, date range, weekdays, icon, sound, vibration, next-alert preview, pause/resume, and confirmed deletion. Settings exposes the app default sound, snooze length, readiness guidance, and appearance and language choices. English and Arabic text comes from `l10n/app_en.arb` and `l10n/app_ar.arb`; generated files are refreshed with `flutter gen-l10n`. Directional layout follows the locale.

## Verification

Flutter tests cover pure schedules, persistence, Cubits, Windows and web scheduling, form widgets, and English/Arabic presentation. Android JVM tests cover native snapshots, recurrence, channel identity and policy, and notification action decisions. Build checks cover Android, Windows, and web. Physical Android notification/audio/reboot checks are tracked in [Android QA](docs/qa/android-reminders.md); passing unit tests alone does not establish those behaviors.
