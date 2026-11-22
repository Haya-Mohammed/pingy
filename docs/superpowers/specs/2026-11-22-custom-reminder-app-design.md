# Custom Reminder App — design

## Intent

Turn the current Flutter Android app into an offline personal reminder assistant. A user defines each reminder's purpose, timing, and alert sound. The first release favors dependable local alerts and a quick creation flow over task tracking.

## Current project and approach

The checkout currently has a one-time `Reminder` (`id`, `title`, `notes`, `dueAt`), JSON in SharedPreferences, a home list and dialog editor, and `flutter_local_notifications`. Theme and locale state already exist. `ARCHITECTURE.md` describes Hive, session, and history features that are absent from this checkout; its intended feature boundaries are guidance, not the current implementation. `DESIGN.md` and `AGENTS.md` mentioned there are absent too.

The user chose **incremental extension of the current Flutter app**. Keep its theme, locale system, notification package, routing, and existing reminder data. As each affected feature is developed, move it toward the presentation/domain/data boundaries in `ARCHITECTURE.md` rather than replacing the whole app at once. In particular, the current direct widget-to-repository path becomes widget → Cubit → use case → repository interface → implementation → local source. The existing repository class is adapted behind that interface; the current one-time records are migrated. The document's description of foreground-first nudges conflicts with the explicit requirement for closed-app notifications, so notification scheduling becomes active by default. Update `ARCHITECTURE.md` during implementation to record the resulting behavior.

### Approaches considered

1. **Extend this Flutter app (chosen).** Reuse code and data, and add the documented feature boundaries as each piece changes. This reduces a wholesale rewrite but needs careful migration of storage and notification behavior.
2. Build out the layered feature structure described in `ARCHITECTURE.md`. Cleaner separation for future growth, but it creates more migration and scaffolding work now.
3. Rebuild as native Android. Direct access to alarm and audio APIs, at the cost of discarding most of the Flutter app.

## Goals and scope

- Android first release, entirely offline. No account, server, sync, history, completion score, or habit streak.
- Create, view, edit, delete, pause, and resume independent reminders.
- Each reminder has a required title, optional message, optional icon, a per-reminder vibration on/off switch, and an alert sound that is either the app default, an available device sound, or an audio file the user picks from the phone. A changed app default affects reminders set to use the default. Vibration patterns are deferred.
- Support one-time date and time; fixed daily time; and an interval within user-selected daily hours. Recurring schedules can select weekdays and optional start and end dates. Daily windows may cross midnight.
- Show title and message in a local notification with Dismiss and Snooze actions. A single app-wide snooze duration is configurable in Settings; propose 10 minutes as its initial value.
- Show a clean home view with upcoming and inactive reminders, quick creation, clear schedule summaries, light and dark themes, English and Arabic translations, and RTL layout.
- Preserve existing saved one-time reminders through a versioned migration.

## Scheduling rules

- All chosen times are local wall-clock times in the device's current time zone. Recompute future occurrences when the time zone or device clock changes and after reboot or app upgrade.
- One-time reminders fire once. After firing, they remain visible as inactive and can be edited and reused. Re-enabling one requires choosing a future time.
- A fixed-time recurring reminder fires once on each selected day at its chosen time.
- An interval window fires at the start time, then at `start + n × interval` while the time remains inside the window. The end time is inclusive if an interval lands exactly on it; no extra alert is added merely because the window ends. An overnight window is anchored to its selected start weekday: Monday 22:00–Tuesday 06:00 belongs to Monday. Start and end dates constrain the window's start date. A one-day date range may therefore have its final alert after midnight.
- Intervals are whole minutes with a 15-minute minimum to respect Android alarm and battery limits. The form shows a preview of the next few alerts before saving. If no weekdays are selected, the form requires a choice rather than silently disabling the reminder.
- Pause cancels pending alerts and keeps the schedule; resume recomputes from the current time. Editing or deleting cancels the old alarm and schedules the new next occurrence.
- Snooze delays only the current occurrence. The regular schedule remains anchored. If a snoozed alert and the next regular occurrence coincide, show one alert for that reminder. A snooze that would fall outside the reminder's allowed window or after its end date is unavailable.
- A skipped local time at a daylight-saving transition is skipped; an ambiguous repeated local time alerts once. These rules and week/date/window boundaries are covered by deterministic schedule tests. If the device time zone changes, future occurrences follow the selected wall-clock time in the new zone; past alerts are not replayed.

## Android notification behavior

Use near-exact alarms because the user wants delivery at the chosen minute. Request notification permission and Android's Alarms & reminders special access at an appropriate point in the creation flow, explain their purpose, and recheck on resume. If notification permission is denied, keep the reminder saved and visibly indicate that alerts are blocked. If exact-alarm access is denied or revoked, fall back to inexact scheduling, mark timing as approximate in the UI, and reschedule precisely if access returns. The app cannot override device power management, Do Not Disturb, force-stop, or user channel settings.

A recurring reminder must continue when Flutter is not running. Extend the existing notification service with a minimal Android alarm receiver or equivalent background-capable path that can post the current notification and schedule that reminder's next occurrence from persisted rules. Do not rely on a finite batch of future alarms that expires while the app stays closed. Schedule only the next regular occurrence per reminder plus at most one snooze, limiting pending alarms on devices with alarm caps. Reschedule after reboot, package replacement, permission changes, and relevant clock/time-zone changes. Keep notification identifiers stable and avoid duplicate pending occurrences after edits or restarts. An explicit user force-stop clears alarms and prevents background restart until the user opens the app again; reconcile then.

Android 8+ channels fix sound and vibration behavior when created. Give each reminder a channel identity tied to its sound/vibration configuration; create a new channel identity when that configuration changes, retire the old channel after its pending alerts are canceled, and reflect any user changes made in Android system settings. For picked audio, use Android's document picker and retain durable access to a stable URI, or copy it to controlled storage behind a stable URI if device testing shows that direct document URIs cannot be played reliably by notification channels. Validate audio format and preview playback before saving. If the file becomes unavailable, show a repair prompt and use the default sound until the user chooses again. Device testing must establish this path before declaring custom-file sounds complete. Do not promise the app can override a sound the user has changed in Android channel settings.

Notification actions use background-capable handlers. Tapping opens the corresponding reminder. Dismiss clears only the shown occurrence; Snooze schedules one delayed alert without shifting the recurring timetable. The UI refreshes status after opening from a notification.

## Data and code changes

- `features/reminders/domain/entities/`: a reminder has stable ID, title, message, icon key, enabled state, sound choice, vibration flag, schedule, and one-time fired state. A schedule is one of: one-time local date/time, recurring fixed local time, or recurring interval with start/end local times and whole-minute interval. Recurring rules also carry weekdays and optional start/end local dates. A notification occurrence has its own stable ID, reminder ID, scheduled instant, and `regular` or `snooze` kind. Keep schedule calculation pure and inject a `Clock` as `ARCHITECTURE.md` specifies.
- `features/reminders/data/`: migrate `reminders_v1` JSON into Hive models with stable adapter/type IDs. Future records live in the reminders box; preserve legacy IDs and text. Future one-time reminders migrate enabled, past ones inactive. Keep the old JSON until migration succeeds and is verified. Put persistence behind a local source and repository implementation; widgets never read Hive. The current `ReminderRepository` API can be wrapped or replaced internally as callers move to the repository contract.
- `features/reminders/presentation/`: `RemindersCubit` loads and mutates reminders through use cases. A page-scoped `ReminderFormCubit` holds validation, sound selection, and preview state. Both follow the lifetimes and dependency registration pattern in `ARCHITECTURE.md`. Optimistic updates roll back if persistence or scheduling fails.
- `features/notifications/`: keep the existing notification service as the platform boundary. `ReminderEngine`/schedule coordinator calculates the next occurrence using the injected `Clock`, reconciles Android alarms after mutations and startup, and exposes readiness status. The Android receiver needs a durable schedule snapshot for cold delivery. Hive is authoritative; a versioned native snapshot is a derived cache updated after every successful reminder mutation. On startup, reboot, and failed writes, compare versions and rebuild the snapshot and alarms from Hive when Flutter can run. Never show a reminder as fully scheduled if this handoff failed.
- `features/home/` remains presentation-only, reading reminder and notification state. `features/settings/` persists the app default sound and snooze duration alongside theme and locale, and displays notification readiness. Registration stays in `get_it` and is called from the root injection container. Routing uses the existing router. No history/session response logging is added because the user explicitly wants reminders without tracking.
- Replace the small dialog with a dedicated creation/editing screen so basic fields appear first and schedule/sound options expand progressively. Keep a clear next-alert preview and validation before save.
- Update home to show active/upcoming reminders first, inactive reminders below, recognizable one-time/repeating labels, and direct pause/resume/edit/delete controls. Keep Settings for the app default sound, snooze duration, theme, language, and Android permission guidance.
- Put all visible strings in the existing ARB localization files and use directional Flutter layout APIs. Reuse current color, typography, spacing, and motion tokens. Optional icons come from a small built-in set; custom image uploads are out of scope.

## Interaction design

Home opens on the next upcoming reminder and a scrollable list ordered by next alert; inactive reminders follow, with a clear inactive badge. The main action opens the full-screen form. Its first view asks for title, message, and schedule type. Choosing one-time reveals date/time; fixed-time recurring reveals time, weekdays, and date range; interval reveals interval, window, weekdays, and date range. Sound, icon, and vibration sit in a compact personalization section. A human-readable summary and next-alert preview stay visible near Save. Tapping a reminder opens the same form with Edit, Pause/Resume, and Delete. Delete requires confirmation. Settings has default sound and snooze duration above the existing theme and language controls. Permission problems appear as specific, actionable status, with links to Android settings.

All controls use the existing theme tokens and localized ARB strings. Arabic uses RTL order, directional padding, and localized date/time formatting. Animations are brief and do not delay saving or hide validation. The form never requires selecting an icon or sound to save.

## Edge cases and failure behavior

- Two reminders due together create two independent notifications; IDs and channels cannot collide. A snooze overlaps its next regular alert only for the same reminder.
- If the app or phone is off at an occurrence, do not emit a burst of missed notifications on return. Schedule the next future occurrence. A one-time reminder missed while the device is off becomes inactive and is marked missed in its status, without creating history.
- Saving a reminder while notification permission is denied preserves the data but marks alerts blocked. Granting later triggers reconciliation. If exact alarm access is missing, the app uses an approximate alarm and says so.
- Audio files may be moved or removed, cloud-backed files may be temporarily unavailable, and channels may retain an old sound after edits. Validate access, use a stable URI/channel identity, and surface repair; fall back to the default sound when needed.
- Reboot clears alarms; boot handling rebuilds them after the user has launched the app at least once. Time-zone and manual-clock changes recompute future wall-clock occurrences. DST gaps are skipped and overlaps fire once.
- Persist reminder data before changing platform alarms, then reconcile. If the platform operation fails, show a retryable scheduling status and retry on next launch/boot/readiness change. Do not silently claim success.

## Verification and delivery

- Unit tests for schedule generation: intervals, selected weekdays, midnight windows, date boundaries, one-time state, snooze overlap, and daylight-saving cases.
- Repository/migration tests that load old JSON and verify round-trip persistence and notification reconciliation.
- Widget tests for creation, validation, editing, pause/resume, inactive one-time reminders, and English/Arabic layout.
- Android device tests for exact-alarm grant/denial/revocation, notification grant/denial, app terminated, reboot, clock/time-zone change, each notification action, and picked audio after reboot. Confirm notification channels use the selected sound on target Android versions.
- Run formatting, `flutter analyze`, `flutter test`, and an Android debug build. Production signing and Play publication are separate deployment steps.

## Builder decisions and constraints

Choose a bounded set of bundled/default sounds after checking audio compatibility. Pick the smallest native bridge that makes recurring delivery and selected-file sound reliable. Keep persistence migration reversible during development. Make no cloud or account dependency. Android system notification/channel settings remain authoritative.
