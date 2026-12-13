# Reminder plan checkpoint — 2026-12-05

Task 6 and the local Windows/web notification prerequisite are implemented. The user observed both the closed-app Windows alert and the page-open web alert.

Tasks 7–10 have code and automated coverage in this worktree:

- Task 7: persisted picked sound, preview and availability check, fallback and repair prompt, per-reminder channels, and preservation of user sound overrides.
- Task 8: native Dismiss/Snooze actions, source-state validation, one delayed snooze, overlap suppression, notification tap routing, and refresh on app resume.
- Task 9: editor fields for one-time/fixed/interval schedules, date range, icon, sound and vibration, preview, pause/resume, confirmed deletion; home ordering and status guidance.
- Task 10: persisted default sound and snooze, Android snapshot propagation, Arabic/RTL test, architecture update, and device QA checklist.

Recent automated evidence: `flutter analyze --no-pub` reported no issues; `flutter test --no-pub` passed 50 tests; `:app:testDebugUnitTest` passed after the native notification-tap intent and resource changes. Android debug APK, Windows release, and web builds passed after the final editor date-control change. A fresh code review found one important open-ended date UI gap; it was fixed with a widget test that selects only a start date and verifies the end date remains empty.

**Open gate:** No Android phone appears in this workspace's `adb devices -l`, although the user reports that their PC sees a Google Pixel. Therefore Task 7 selected-audio playback after app termination and reboot and the Task 10 physical Android matrix in `docs/qa/android-reminders.md` are unverified. Do not claim production reliability or close these task gates without device evidence. No commit was made because the plan places the Task 7 commit after the device check.
