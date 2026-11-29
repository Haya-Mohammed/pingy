# Notification Readiness Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Android reminder delivery permission state visible and actionable while retaining reminders and falling back to approximate alarms.

**Architecture:** Native Android owns permission and channel checks, settings intents, and exact/inexact alarm choice. The method channel exposes readiness to Dart; the existing scheduler and Cubit reconcile on app resume and after settings changes. Settings displays the resulting status and opens the relevant Android screen.

**Tech Stack:** Flutter/Dart, Kotlin, MethodChannel, AlarmManager, NotificationManager.

**Spec:** `docs/superpowers/specs/2026-11-22-custom-reminder-app-design.md` (Task 6 in the parent plan).

## Global Constraints

- Android first release; reminders remain saved when notification or exact-alarm access is denied.
- `SCHEDULE_EXACT_ALARM` and `POST_NOTIFICATIONS` are the declared permissions.
- Use exact alarms when permitted and inexact alarms otherwise; show approximate timing when exact access is absent.
- Android channel settings remain authoritative. Reconcile after returning from settings and on permission broadcasts.
- All new visible copy must be localized in the existing English and Arabic ARB files.

## Review Focus

1. Notification permission denied: saved data survives and delivery shows blocked.
2. Exact access revoked after an exact alarm: reconciliation replaces it with an inexact alarm and shows approximate.
3. Exact access granted later: reconciliation returns to exact delivery.
4. Reminder channel blocked: readiness is blocked even with app notification access.
5. Settings intent unavailable: app remains usable and shows its last readiness state.

## File map

- `AndroidAlarmBackend.kt`: permission checks, channel status, and exact/inexact installation.
- `MainActivity.kt`: method channel readiness and settings methods.
- `android_alarm_bridge.dart`: typed readiness and settings calls.
- `reminder_scheduler.dart`: expose and return readiness from reconciliation.
- `settings_screen.dart`: actionable status and localized guidance.
- `main.dart`: reconcile when app resumes.
- `test/features/notifications/notification_readiness_test.dart` and Kotlin permission tests: contract and transitions.

---

### Task 1: Native readiness contract

**Interfaces:** `getReadiness` returns `notificationsAllowed`, `exactAlarmsAllowed`, `channelBlocked`, and `delivery` (`precise`, `approximate`, `blocked`). `openExactAlarmSettings` and `openNotificationSettings` return whether an activity was launched.

- [ ] Write failing Kotlin tests for denied notifications, revoked/granted exact access, and a blocked reminder channel.
- [ ] Run `./gradlew.bat :app:testDebugUnitTest --no-daemon --console=plain`; confirm the new tests fail.
- [ ] Implement native readiness checks and method channel methods. Reconcile existing alarms after exact access changes.
- [ ] Rerun Kotlin tests and confirm pass.
- [ ] Commit the native readiness contract.

### Task 2: Dart bridge and lifecycle

**Interfaces:** `AndroidAlarmBridge.getReadiness(): Future<NotificationReadiness>`, `openExactAlarmSettings(): Future<bool>`, and `openNotificationSettings(): Future<bool>`. Scheduler reports blocked, approximate, or scheduled from native readiness.

- [ ] Write failing Dart bridge tests for all readiness fields and settings methods.
- [ ] Run `flutter test test/features/notifications/notification_readiness_test.dart`; confirm failure.
- [ ] Implement bridge decoding and resume reconciliation through the shared `RemindersCubit`.
- [ ] Rerun targeted tests and `flutter analyze`; confirm pass.
- [ ] Commit the bridge and lifecycle wiring.

### Task 3: Settings guidance and verification

**Interfaces:** Settings offers relevant system settings actions from the current status; the existing reminder remains saved under denial.

- [ ] Write failing widget tests for blocked and approximate guidance and actions.
- [ ] Run targeted widget tests; confirm failure.
- [ ] Implement localized guidance/actions in Settings, then run widget tests, `flutter test`, and `flutter build apk --debug`.
- [ ] Commit the UI and verification changes.

## Execution status (2026-11-29)

The native and Dart readiness contracts, settings links, and resume reconciliation are implemented. Targeted Dart tests, Kotlin unit tests, and `:app:assembleDebug` pass. The full Flutter suite still has two failures in existing reminder/widget tests unrelated to readiness; `flutter analyze` reports existing lint findings. The plan checkboxes above retain the original execution recipe rather than representing current project status.
