# Custom Reminder App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the approved offline Android reminder app with independent schedules, sounds, reliable closed-app alerts, and English/Arabic UI.

**Architecture:** Extend the current Flutter checkout incrementally into the presentation → Cubit → use case → repository → Hive structure described in `ARCHITECTURE.md`. A pure Dart schedule calculator owns app-side previews; a small Android alarm receiver uses a versioned native snapshot to deliver and advance the next alert while Flutter is closed. Hive is authoritative and reconciliation repairs the native snapshot.

**Tech Stack:** Flutter/Dart, flutter_bloc, get_it, Hive, SharedPreferences for existing theme/locale, flutter_local_notifications, Android Kotlin AlarmManager/NotificationManager, Android document picker, ARB localization.

**Spec:** `docs/superpowers/specs/2026-11-22-custom-reminder-app-design.md`

## Global Constraints

- Android first release; core use is fully offline. No account, sync, backend, history, completion score, or streak.
- Interval minimum is 15 whole minutes. The first alert is at the window start; the window end is included only when an interval lands on it.
- Weekdays and date bounds apply to the start day of an overnight window. Snooze never shifts regular occurrences.
- One-time reminders remain visible and inactive after firing or being missed. Do not replay missed alerts in a burst.
- One app-wide snooze duration defaults to 10 minutes. Vibration is on/off per reminder. App default sound changes affect reminders that select Default.
- Android notification/channel settings remain authoritative. Denied permissions retain reminder data and surface blocked or approximate delivery.
- Use the existing theme and localization system; all new visible copy goes into `l10n/app_en.arb` and `l10n/app_ar.arb`. Use directional layout APIs.
- Preserve `reminders_v1` IDs and text through migration. Do not remove old JSON until the new store is verified.
- Update `ARCHITECTURE.md` to document the completed structure and background-first behavior.

## Review Focus

1. A picked sound document is moved or deleted: Task 7 tests that the reminder remains scheduled with default sound and exposes repair status.
2. Exact-alarm permission is revoked after scheduling: Task 6 tests inexact reconciliation and an approximate-timing status.
3. Device restarts inside an overnight window: Task 5 tests the next future occurrence without replaying elapsed ones.
4. Two reminders and a snooze are due at once: Task 8 tests distinct notification IDs and one alert for a same-reminder overlap.
5. Migration is interrupted after Hive writes but before its completion marker: Task 2 tests idempotent restart without duplicates or lost legacy records.

## File map

| Area | Files and responsibility |
| --- | --- |
| Domain | `lib/features/reminders/domain/entities/{reminder,reminder_schedule,reminder_occurrence,reminder_sound}.dart` define immutable types; `lib/features/settings/domain/entities/app_reminder_settings.dart` defines shared notification defaults; `lib/features/reminders/domain/services/next_occurrence_calculator.dart` computes times; `lib/core/services/clock.dart` injects time. |
| Data | `lib/features/reminders/data/models/reminder_model.dart` and generated adapter serialize Hive; `lib/features/reminders/data/datasources/reminders_local_data_source.dart` owns the box and migration; `lib/features/reminders/data/repositories/reminder_repository_impl.dart` implements the domain contract. |
| App logic | `lib/features/reminders/domain/repositories/reminder_repository.dart`, `domain/usecases/{save_reminder,delete_reminder,set_reminder_enabled}.dart`, `presentation/cubit/{reminders_cubit,reminder_form_cubit}.dart`, `lib/features/reminders/injections.dart`. |
| Android scheduling | `lib/features/notifications/data/services/reminder_scheduler.dart` coordinates snapshots and alarm reconciliation; `lib/features/notifications/data/services/android_alarm_bridge.dart` owns the method channel; `android/app/src/main/kotlin/com/example/remindme_app/{ReminderAlarmReceiver,ReminderBootReceiver,ReminderScheduleStore,NativeNextOccurrence,ReminderChannelManager}.kt` hold only platform work. `MainActivity.kt` installs the channel. |
| Notifications | Extend `lib/features/notifications/data/services/local_notification_service.dart` and its contract/implementation for permission readiness, sound, channels, and actions. |
| UI | `lib/features/reminders/presentation/screens/reminder_form_screen.dart`, focused form widgets under `presentation/widgets/`, `lib/features/home/presentation/screens/home_screen.dart`, `lib/features/settings/presentation/screens/settings_screen.dart`, routes, ARB files. |
| Verification | Dart tests under `test/features/reminders/` and `test/features/notifications/`; Kotlin tests under `android/app/src/test/kotlin/com/example/remindme_app/`; device checklist under `docs/qa/`. |

---

### Task 1: Reminder types and time calculation

**Files:** Create the domain and clock files in the file map; test `test/features/reminders/next_occurrence_calculator_test.dart`.

**Interfaces:** Produce `Clock.now(): DateTime`; `ReminderSchedule` variants `OneTimeSchedule`, `FixedTimeSchedule`, `IntervalSchedule`; `ReminderSound` variants Default, DeviceUri, PickedDocument; `AppReminderSettings` with `ReminderSound defaultSound` and `int snoozeMinutes = 10`; `Reminder` with `int id`, `String title`, `String message`, `String? iconKey`, `bool enabled`, `OneTimeStatus oneTimeStatus` (`scheduled`, `fired`, `missed`), `ReminderSchedule schedule`, `ReminderSound sound`, `bool vibrate`; `NextOccurrenceCalculator.next(Reminder reminder, DateTime after): DateTime?` where `after` is exclusive; `preview(..., count: int): List<DateTime>`.

- [ ] **Step 1: Write failing schedule tests** for 9:00–17:00 every 30 minutes (first 9:00, last 17:00), 22:00–06:00 selected Monday, end-date anchoring, selected weekdays, one-time fired, DST skipped/repeated local times, and a time-zone change that keeps local wall-clock time.
- [ ] **Step 2: Run** `flutter test test/features/reminders/next_occurrence_calculator_test.dart`; expect failures for missing types/calculator.
- [ ] **Step 3: Implement** the immutable types, injected clock, validation (title, future one-time date, weekday choice, date bounds, interval ≥15), and calculator. Store local schedule fields rather than a fixed UTC recurrence instant.
- [ ] **Step 4: Rerun** that test; expect all schedule cases to pass. Commit domain and test files.

### Task 2: Hive store and legacy migration

**Files:** Create data files in the file map and `lib/core/utils/helpers/init_hive.dart`; modify `pubspec.yaml`, `lib/core/di/injection_container.dart`; test `test/features/reminders/reminder_migration_test.dart` and `reminder_repository_test.dart`.

**Interfaces:** Produce `ReminderLocalDataSource.loadAll(): Future<List<ReminderModel>>`, `put(ReminderModel): Future<void>`, `delete(int): Future<void>`; `ReminderRepository.getAll(): Future<List<Reminder>>`, `save(Reminder): Future<void>`, `delete(int): Future<void>`. Migration marker `reminders_schema_v2_complete`; existing `reminders_v1` JSON remains as rollback source.

- [ ] **Step 1: Write failing tests** for JSON round-trip, future and past legacy one-time records, preserved IDs/text, and interrupted migration rerun without duplicates or data loss.
- [ ] **Step 2: Run** `flutter test test/features/reminders/reminder_migration_test.dart test/features/reminders/reminder_repository_test.dart`; expect missing implementation failures.
- [ ] **Step 3: Add Hive dependencies, model/adapters, box initialization, migration, and repository implementation.** Register adapters before opening boxes; use stable type IDs; mark migration complete only after verifying count/IDs. Keep `reminders_v1` untouched.
- [ ] **Step 4: Generate adapters with project tooling, rerun tests, and run** `flutter analyze`; expect pass. Commit storage and tests.

### Task 3: Reminder use cases and Cubits

**Files:** Create use cases/Cubits and `lib/features/reminders/injections.dart`; modify `lib/core/di/injection_container.dart`; test `test/features/reminders/reminders_cubit_test.dart`.

**Interfaces:** Consume Task 2 repository. Produce `RemindersCubit.load()`, `save(Reminder)`, `delete(int)`, `setEnabled(int,bool)`; `ReminderFormCubit` exposes draft validation and `preview(Clock, NextOccurrenceCalculator)`; `RemindersState` carries items and persistence/scheduling error status.

- [ ] **Step 1: Write failing Cubit tests** for load, add/edit/delete, pause/resume, rollback on repository failure, and a form preview that matches Task 1.
- [ ] **Step 2: Run** `flutter test test/features/reminders/reminders_cubit_test.dart`; expect failures.
- [ ] **Step 3: Implement** use cases, Cubits, and get_it registrations. Keep the shared Cubit at app scope and the form Cubit page-scoped. Do not read Hive from widgets.
- [ ] **Step 4: Rerun** Cubit tests and `flutter analyze`; expect pass. Commit app logic and tests.

### Task 4: Native rule snapshot and parity

**Files:** Create `ReminderScheduleStore.kt`, `NativeNextOccurrence.kt`, `android_alarm_bridge.dart`, Kotlin tests `NativeNextOccurrenceTest.kt`; modify `MainActivity.kt`.

**Interfaces:** Method channel `remindme/reminder_scheduler` accepts `replaceSnapshot` with `schemaVersion`, monotonic `revision`, reminder rule records, default sound, and snooze minutes; returns accepted revision or an error. It exposes `drainDeliveryJournal` for native fired/missed one-time states and action results. `NativeNextOccurrence.next(rule, afterEpochMillis, zoneId): Long?` agrees with Task 1. Hive remains authoritative; native storage is a derived cache plus an append-only delivery journal until Flutter acknowledges it.

- [ ] **Step 1: Write failing Kotlin parity tests** for interval boundaries, overnight weekday/date rules, DST gaps/overlaps, and no replay after a clock jump. Use the same fixed test vectors as Task 1.
- [ ] **Step 2: Run** `./gradlew.bat :app:testDebugUnitTest --no-daemon --console=plain`; expect missing Kotlin classes.
- [ ] **Step 3: Implement** snapshot encoding/version checks, delivery journal, native rule calculator, and method-channel handler. Reject stale revisions; write a snapshot atomically before acknowledging it. Journal entries use stable occurrence IDs so a retry is idempotent.
- [ ] **Step 4: Rerun** Kotlin tests and `flutter analyze`; expect pass. Commit native snapshot and parity tests.

### Task 5: Alarm delivery, reboot, and reconciliation

**Files:** Create `ReminderAlarmReceiver.kt`, `ReminderBootReceiver.kt`, `reminder_scheduler.dart`; modify `AndroidManifest.xml`, notification service and repository contract; test `test/features/notifications/reminder_scheduler_test.dart` and Kotlin receiver tests.

**Interfaces:** `ReminderScheduler.reconcile(List<Reminder>, AppReminderSettings): Future<ScheduleStatus>` first applies unacknowledged native delivery events to Hive, writes the Task 4 snapshot, and requests `reconcileAlarms`; native schedules one next regular alarm per enabled reminder and at most one snooze. Stable persisted request-code allocation prevents ID collision. Each receiver delivery records its occurrence ID, posts when allowed, and advances its own reminder with a revision check against the snapshot.

- [ ] **Step 1: Write failing tests** for edit/delete cancelation, distinct simultaneous reminders, reboot inside an overnight window, app upgrade, time-zone/clock change, native one-time delivery journal applied once to Hive, and a platform write failure that returns retryable unscheduled status.
- [ ] **Step 2: Run** targeted Dart and Kotlin tests; expect failures.
- [ ] **Step 3: Implement** exact `AlarmManager` receiver delivery, next-occurrence rescheduling, boot/package/time-change receivers, and Dart reconciliation. Persist reminder data before handing off its snapshot; retry reconciliation at startup and on resume. Import and acknowledge journal events before calculating future alarms. Do not post elapsed recurring alerts at reboot; mark missed one-time alerts in the journal.
- [ ] **Step 4: Rerun** targeted tests and assemble with `./gradlew.bat :app:assembleDebug --no-daemon --console=plain`; expect pass. Commit alarm delivery and tests.

### Task 6: Permission readiness and fallback

**Files:** Modify native bridge, alarm scheduler, `local_notification_service.dart`, notification repository contract, and manifest; test `test/features/notifications/notification_readiness_test.dart` and Kotlin permission tests.

**Interfaces:** `NotificationReadiness` reports notification permission, exact-alarm access, blocked channel, and `precise`, `approximate`, or `blocked` delivery. Bridge methods `getReadiness`, `openExactAlarmSettings`, `openNotificationSettings`.

- [ ] **Step 1: Write failing tests** for notification denial, exact-alarm denial/revocation, later grant, and blocked per-reminder channel. A denied permission never deletes reminder data.
- [ ] **Step 2: Run** targeted tests; expect failures.
- [ ] **Step 3: Implement** permission checks and contextual requests. Use `SCHEDULE_EXACT_ALARM` and `exactAllowWhileIdle` when granted, `inexactAllowWhileIdle` otherwise. Reconcile on return from settings and permission-change broadcasts.
- [ ] **Step 4: Rerun** tests and Android build; expect pass. Commit readiness and tests.

### Task 7: Sounds, vibration, and channel lifecycle

**Files:** Create `ReminderChannelManager.kt` and a Dart sound-picker adapter under `features/notifications/data/services/`; modify notification service and reminder form draft; test `test/features/notifications/sound_selection_test.dart` and Kotlin channel tests.

**Interfaces:** `ReminderSound` is Default, DeviceUri, or PickedDocument with stable URI/display name. `pickAudio(): Future<ReminderSound?>`; `previewSound(ReminderSound): Future<void>`; channel identity includes reminder ID and sound/vibration revision.

- [ ] **Step 1: Write failing tests** for sound selection round-trip, changed default, channel replacement after a sound/vibration edit, deleted audio fallback plus repair status, and a user-overridden channel sound remaining authoritative.
- [ ] **Step 2: Run** targeted Dart/Kotlin tests; expect failures.
- [ ] **Step 3: Implement** Android document picker with persistent read access, sound preview, format validation, channel creation/retirement, and fallback. If device validation shows document URIs fail in channels, copy to controlled storage with a stable readable URI before finishing this task.
- [ ] **Step 4: Rerun** tests; device-check selected audio after app termination and reboot, then commit. A failed device check keeps this task open.

### Task 8: Notification actions and snooze

**Files:** Modify native receiver/channel manager, notification tap handler, `lib/features/notifications/data/models/notification_payload.dart`; test Dart action and Kotlin receiver tests.

**Interfaces:** Actions carry reminder ID, occurrence ID, revision, and action `dismiss` or `snooze`. Snooze uses app-wide minutes, schedules at most one extra alarm, and never updates the regular schedule anchor.

- [ ] **Step 1: Write failing tests** for dismiss, snooze, same-reminder snooze/regular overlap, two reminders due together, stale action after edit, and one-time transition to inactive on delivery.
- [ ] **Step 2: Run** targeted tests; expect failures.
- [ ] **Step 3: Implement** background-capable action handling and deep link to the correct reminder; refresh Cubit state on open/resume. Disable Snooze when its target exceeds the permitted window/date range.
- [ ] **Step 4: Rerun** tests and Android build; expect pass. Commit actions and tests.

### Task 9: Reminder editor and home

**Files:** Create `reminder_form_screen.dart` and focused form widgets; modify `home_screen.dart`, router/routes, app providers, and ARB files; test `test/features/reminders/reminder_form_widget_test.dart` and `test/features/home/home_screen_test.dart`.

**Interfaces:** Form accepts optional reminder ID and returns save/delete result through Cubit. Home reads `RemindersCubit` plus scheduling/readiness status; it performs no direct repository or platform calls.

- [ ] **Step 1: Write failing widget tests** for one-time/fixed/interval fields, 15-minute validation, next-alert preview, optional icon and sound choice, create/edit, pause/resume, delete confirmation, inactive one-time visibility, and blocked/approximate status.
- [ ] **Step 2: Run** targeted widget tests; expect failures.
- [ ] **Step 3: Implement** progressive full-screen editor and ordered home list using theme tokens and directional paddings. Add all English/Arabic ARB keys and regenerate localization; replace inline hard-coded Arabic/English strings.
- [ ] **Step 4: Rerun** widget tests, `flutter gen-l10n`, and `flutter analyze`; expect pass. Commit UI and localization.

### Task 10: Settings and end-to-end verification

**Files:** Modify settings screen/storage and dependency setup; create `docs/qa/android-reminders.md`; update `ARCHITECTURE.md`; test `test/features/settings/reminder_settings_test.dart` and Arabic/RTL widget test.

**Interfaces:** `AppReminderSettings` holds default sound and `snoozeMinutes` (default 10); a settings change triggers notification reconciliation without altering unrelated user reminders.

- [ ] **Step 1: Write failing tests** for app-wide snooze, default-sound propagation, saved settings restart, and English/Arabic direction/date presentation.
- [ ] **Step 2: Run** targeted tests; expect failures.
- [ ] **Step 3: Implement** settings controls, persistence, permission guidance, and architecture documentation. Write a device checklist for closed app, reboot, time-zone change, permissions, channel overrides, notification actions, and custom audio after reboot.
- [ ] **Step 4: Run** `dart format lib test`, `flutter analyze`, `flutter test`, and `flutter build apk --debug`; expect pass. Complete the Android device checklist; record device/API results and unresolved OS-specific limits. Commit settings, documentation, and verification artifacts.

## Execution notes

Perform tasks in order because later tasks consume earlier interfaces. At each task, run the specified failing test before implementation and the passing test afterward, then commit. After Task 10, compare all behavior against the spec and review the whole branch before integration. Do not claim production reliability from unit tests alone: Task 7 and Task 10 require Android device evidence.
