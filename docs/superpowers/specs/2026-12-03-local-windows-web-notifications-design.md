# Local Windows and web reminders — design

## Intent

Make the existing Flutter reminder editor deliver alerts on Windows and web before Task 7. Keep reminder data on the user's device. Windows alerts should arrive after the Flutter app closes; web alerts should arrive while the page remains open. The user explicitly chose local-only operation and accepted the browser-open limit for web.

## Current state

The shared Hive repository saves reminders on both platforms. Only Android wires `ReminderScheduler` into `RemindersCubit`. `LocalNotificationService` initializes the Windows notification plugin but no current reminder mutation calls its scheduler. Web initialization returns early, and no browser notification scheduler exists. The pure Dart `NextOccurrenceCalculator` already defines one-time, fixed, and interval occurrence rules.

## Approaches

1. **Chosen: local OS scheduling on Windows and page-lifetime scheduling on web.** Reuse the Dart occurrence calculator, store no reminder data on a server, and expose delivery limitations clearly.
2. Web push through a hosted service. This would notify after browser closure, but requires internet hosting and remote schedule/subscription data. Rejected because the user wants local-only operation and has no host.
3. In-page timers on both platforms. This is simpler but Windows alerts stop when the app closes. Rejected because the user requires closed-app Windows delivery.

## Windows behavior

- Reconcile after every save, edit, pause, resume, delete, settings change, launch, and resume. Use stable notification IDs derived from reminder ID and occurrence so edits cancel old pending alerts.
- Use OS-scheduled Windows toast notifications for individual occurrences. Windows has no repeating scheduled-toast primitive; schedule the next day and register a local Windows Task Scheduler job every 30 minutes. The job relaunches the same Flutter executable in a hidden `--refresh-reminders` mode, reads Hive, and replenishes the next day using the shared Dart rule calculator. It does not need a network connection or a second rule engine.
- Scheduled toast cancellation uses the plugin's pending-notification APIs. An MSIX package identity is useful for managing notifications that have already appeared, but is not required for the scheduled-toast path. If task registration or scheduling fails, show an approximate or unscheduled status and preserve the reminder.
- Do not burst-replay missed occurrences after the computer was off. A scheduled Windows notification may be dropped after its five-minute delivery window; the next helper run advances to future occurrences.
- Notification taps open the app and select the reminder where supported. Snooze and Dismiss actions remain Task 8 work; Task 7 sound work remains separate.

## Web behavior

- After a user gesture, request browser notification permission. On denial, keep the reminder and show blocked status.
- While the page is open, maintain one timer for the nearest future occurrence across all enabled reminders. On firing, use a registered service worker's notification API (required by many mobile browsers), then calculate and arm the next occurrence. Save/edit/pause/delete immediately rearm; visibility and clock/time-zone changes reconcile from the current time without a missed-alert burst.
- When the page closes, stop delivery. Reopening computes only future occurrences. Show a persistent explanation that web alerts require this page to remain open. No server, service worker push subscription, or remote storage is added.
- If the browser lacks notification support, keep reminders editable and show blocked status. Browsers may throttle background tabs, so timing is approximate when the tab is hidden.

## Shared integration

- Add a platform scheduler interface called by the app-scoped `RemindersCubit` reconciliation hook. Android keeps its existing native scheduler. Windows and web implementations return `scheduled`, `approximate`, `blocked`, or `unscheduled` without changing persistence semantics.
- Keep the same title/message text, locale, wall-clock recurrence rules, and 15-minute interval minimum. The notification platform decides only delivery; Hive remains authoritative.
- Add English and Arabic strings for platform status and permission guidance. Update README and architecture documentation once verified.

## Verification

- Dart tests cover one-time and recurring scheduling, edit/delete cancellation, pause/resume, permission denial, hidden web tab, clock/time-zone change, and no missed-alert burst.
- Windows tests cover refresh-mode startup, collision-free IDs, cancellation, and renewal after a restart. Build the Windows executable, close its normal window, and confirm a scheduled alert plus recurrence after the original horizon.
- Browser tests run in desktop Chrome/Edge and mobile Chrome/Safari where supported over localhost/HTTPS, grant and deny notification permission, keep the page open through an occurrence, then close/reopen and confirm no burst replay. Unsupported browser APIs show blocked status.
- Run `flutter analyze`, `flutter test`, `flutter build windows`, and `flutter build web`. Existing unrelated test/lint failures must be reported or fixed before claiming a clean gate.

## Limits and deployment

No browser can guarantee a local scheduled notification after the browser closes. The web app therefore requires an open page. Windows scheduling is local and survives app closure after scheduled-task registration, subject to Windows notification settings and power state. A powered-off device cannot display an alert; elapsed alerts are skipped on return.
