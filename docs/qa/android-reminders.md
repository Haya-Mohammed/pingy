# Android reminder device checks

Run on a physical Android phone with notification and exact-alarm permissions in both allowed and denied states. Record device model, Android API level, app version, date, and results for each row.

| Scenario | Expected result | Result on 2026-12-05 |
| --- | --- | --- |
| One-time alert with app closed | One alert; reminder becomes inactive when the app opens | Pending: ADB in this workspace lists no device |
| Recurring alert with app closed | Alert appears; next regular occurrence remains scheduled | Pending |
| Reboot before a due alert | Future alert is restored without replaying old alerts | Pending |
| Change time zone or device clock | Future alerts follow local wall time; past alerts do not replay | Pending |
| Deny notifications, then grant | Reminder data remains; readiness and delivery recover | Pending |
| Deny or revoke exact alarms, then grant | Approximate status while denied; precise scheduling resumes | Pending |
| Pick audio and close the app | Alert plays the selected file | Pending: Task 7 device gate |
| Reboot after picking audio | Selected file still plays | Pending: Task 7 device gate |
| Delete or move a picked file | Default sound plays; editor offers repair | Pending |
| Change app default sound | Reminders using the default switch channels and play the new sound | Pending |
| Change reminder sound and vibration | New channel reflects both choices; previous channel is retired | Pending |
| Override a channel sound in system settings | User choice survives a reminder channel revision | Pending |
| Tap a notification | Opens that reminder and refreshes its status | Pending |
| Dismiss | Clears only the shown alert; future regular alert remains | Pending |
| Snooze | One delayed alert appears; regular anchor is unchanged | Pending |
| Snooze at the end of an interval window | Snooze action is unavailable beyond the allowed window or date range | Pending |
| Two reminders at the same time | Two distinct notifications appear | Pending |
| Snooze and next regular alert coincide | One alert for that reminder | Pending |

Device access attempt on 2026-12-05: both ordinary and elevated `adb devices -l` returned an empty device list; Windows PnP reported no present Pixel, Google, Android, or ADB interface in this workspace. The user reports that a separate PC terminal lists the Pixel, but its device connection is unavailable to this session. No physical Android scenario above was run.

Device access attempt on 2026-12-07: `adb devices -l` again returned an empty device list in this workspace. The physical scenarios remain pending. A PnP query was denied access, so it provided no additional device evidence.
The user confirmed the Pixel cannot be connected to this workspace for this check.

Automated evidence: Flutter and Android JVM suites cover scheduling, snapshot reconciliation, channel identity, action validation, and persisted settings. They cannot verify System UI audio playback, reboot recovery, or the phone's notification permission UI. Explicit Android force-stop is an OS limit: alarms cannot restart the app until it is opened again.

Automated check on 2026-12-07: `flutter test --no-pub` passed 51 tests; `flutter analyze --no-pub` found no issues; Android debug APK, Windows release, and web builds completed. These results do not change the pending physical-device rows above.
