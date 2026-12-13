# Local Windows and Web Notifications Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver local reminder notifications after the Windows app closes and while the web page remains open.

**Architecture:** Keep Hive authoritative and reuse `NextOccurrenceCalculator`. Platform-specific reconcilers plug into the app-scoped `RemindersCubit`: Windows schedules OS toasts and a hidden relaunch every 30 minutes replenishes future occurrences, while web maintains a single active timer and displays through a service worker. Android retains its existing scheduler.

**Tech Stack:** Flutter/Dart, flutter_local_notifications, Windows C++/Task Scheduler, browser Notification and Service Worker APIs, JavaScript interop.

**Spec:** `docs/superpowers/specs/2026-12-03-local-windows-web-notifications-design.md`

## Execution record

The local Windows and web paths, platform wiring, localized status, and usage
documentation are implemented. Focused scheduler tests, the Windows release
build, and the web release build pass. A hidden Windows refresh process exited
successfully and registered `PingyReminderRefresh` as a 30-minute interactive
task pointing to the built executable. A later check found Windows had disabled
task execution on battery; registration now enables it, and the installed task's
two battery restrictions both read `False`. The generated web bootstrap
registers only the reminder service worker.

The user observed a Windows toast after closing the app and a web alert while
the page stayed open. Reboot renewal and mobile browser behavior still need
device observation. The browser automation host was unavailable in this
environment. The two stale tests were updated to verify schedule fields
and the current Home screen flow; the full Flutter suite now passes (41 tests).
The JavaScript bridge check passes for permission, worker registration, and
notification display calls. `flutter analyze` reports existing warnings/info
findings and no errors.

## Global Constraints

- Reminder data stays local; no server or push subscription.
- Windows alerts must survive closing the Flutter process after installed setup.
- Web alerts run only while the page is open, on desktop and mobile browsers with notification support.
- Preserve existing Android behavior, wall-clock recurrence rules, and the 15-minute interval minimum.
- Save/edit/pause/delete must cancel or replace stale alerts. Missed alerts are not burst-replayed.
- New visible copy goes in English and Arabic ARB files.

## Review Focus

1. A recurring 15-minute Windows reminder cannot exhaust the OS queue or silently stop at a fixed horizon.
2. Editing a Windows reminder while older toasts are queued must not show stale content.
3. Closing and reopening a web tab after missed occurrences must arm only future alerts.
4. Mobile browsers that reject page-level `Notification()` must use service-worker `showNotification()`.
5. Permission denial or unavailable APIs must keep reminder data and show blocked/unscheduled status.

## File map

- `lib/features/notifications/domain/services/platform_reminder_scheduler.dart`: shared scheduler contract.
- `lib/features/notifications/data/services/web_reminder_scheduler.dart`: nearest occurrence timer and reconciliation.
- `lib/features/notifications/data/services/web_notification_bridge.dart` plus conditional stub: browser permission and service-worker calls.
- `web/reminder_notifications_sw.js` and `web/index.html`: service worker registration and click handling.
- `lib/features/notifications/data/services/windows_reminder_scheduler.dart`: OS toast reconciliation.
- `windows/runner/` and `lib/main.dart`: hidden refresh entry point; `windows_task_registration.dart`: periodic Task Scheduler registration.
- `lib/features/reminders/injections.dart`, `lib/features/home/presentation/screens/home_screen.dart`, Settings, ARB files: platform wiring and status.
- Tests under `test/features/notifications/` and Windows helper tests: transition and boundary coverage.

---

### Task 1: Shared platform contract

**Interfaces:** `PlatformReminderScheduler.reconcile(List<Reminder>, AppReminderSettings): Future<ScheduleStatus>` and `dispose(): Future<void>`. Android adapter calls the existing `ReminderScheduler`.

- [ ] Write a failing injection test asserting Android, Windows, and web select the appropriate scheduler and other platforms remain harmless.
- [ ] Run `flutter test test/features/notifications/platform_scheduler_test.dart`; expect failure.
- [ ] Add the contract and platform selection in `lib/features/reminders/injections.dart`, including startup/resume reconciliation and disposal.
- [ ] Rerun the targeted test and `flutter analyze`; expect pass.
- [ ] Commit the shared integration.

### Task 2: Open-page web delivery

**Interfaces:** `WebNotificationBridge.requestPermission(): Future<bool>`, `show({required int id, required String title, required String body}): Future<void>`, and `WebReminderScheduler.reconcile(...)`.

- [ ] Write failing fake-clock tests for nearest one-time/fixed/interval alert, edit/delete/pause cancellation, missed-occurrence skip, permission denial, and repeated visibility reconciliation.
- [ ] Run `flutter test test/features/notifications/web_reminder_scheduler_test.dart`; expect failure.
- [ ] Implement one timer, service-worker display, permission request from creation gesture, and blocked/approximate status. Register the worker from `web/index.html`; use `showNotification` on desktop and mobile.
- [ ] Rerun targeted tests and `flutter build web`; expect pass. Manually verify desktop and mobile browser permissions and close/reopen behavior.
- [ ] Commit web delivery.

### Task 3: Windows OS toast scheduling

**Interfaces:** `WindowsReminderScheduler.reconcile(...)` creates stable occurrence IDs and replaces scheduled requests for a one-day horizon. The hidden refresh entry point owns replenishment.

- [ ] Write failing tests for distinct simultaneous reminders, edit/delete/pause cancellation, one-time status, and a dense 15-minute rule staying within the bounded queue.
- [ ] Run `flutter test test/features/notifications/windows_reminder_scheduler_test.dart`; expect failure.
- [ ] Implement OS toast scheduling via the existing plugin.
- [ ] Rerun tests and `flutter build windows`; expect pass. Close the app and verify an alert.
- [ ] Commit Windows scheduling.

### Task 4: Windows local replenishment helper

**Interfaces:** `--refresh-reminders` starts the same Flutter executable without showing its window, loads Hive, and reconciles Windows toasts. `WindowsTaskRegistration.ensureRegistered()` installs a 30-minute interactive task for the current user. Failure returns approximate status.

- [ ] Write failing refresh-mode tests for restart, time-zone/clock change, missed alert skip, and renewal beyond the initial horizon.
- [ ] Run targeted tests; expect failure.
- [ ] Implement hidden runner mode and scheduled-task registration. Keep all data in Hive.
- [ ] Rerun tests; close the app, then verify renewal beyond the initial horizon and after reboot.
- [ ] Commit the helper.

### Task 5: Status, docs, and final verification

**Interfaces:** Settings/home show platform-specific blocked, approximate, and unscheduled states with local permission guidance.

- [ ] Write failing widget tests for Windows helper failure, web permission denial, and web page-open guidance in English/Arabic.
- [ ] Run widget tests; expect failure.
- [ ] Implement UI/ARB copy and update README/ARCHITECTURE.md with precise platform limits.
- [ ] Run `dart format lib test`, `flutter analyze`, `flutter test`, `flutter build windows`, and `flutter build web`. Record manual browser and Windows scheduled-task evidence.
- [ ] Commit docs and verification artifacts.
