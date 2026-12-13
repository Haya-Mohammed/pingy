# Pingy

Pingy is a local reminder app built with Flutter. Create one-time reminders, repeating reminders at a fixed time, or reminders at an interval within a time window. Reminders can be paused, edited, deleted, and snoozed. The interface supports English and Arabic, light and dark themes, and configurable sounds on Android.

Reminder data and preferences stay on the device or in the browser. The app has no account or sync service.

## Get the Android app

Download the APK from this repository's **Releases** page when a release is available. Install it on your Android device, then allow notifications and, for precise alert times, exact alarms when prompted or through the app's readiness settings. Android may require you to allow installation from the app used to open the downloaded APK.

An APK installs the app directly; it is not a Play Store update. To receive future updates without losing local reminders, install an APK with the same application ID and release signing key over the existing app. Do not uninstall the app to update it, because reminders are stored locally.

Android uses native alarms so scheduled reminders can alert while the app window is closed. A force-stop prevents Android from restarting the app for alarms until it is opened again. Notification permission, exact-alarm access, and device notification settings can affect delivery.

## Other platforms

| Platform | Reminder delivery |
| --- | --- |
| Windows | Schedules local notifications for the next day and registers a per-user Task Scheduler refresh every 30 minutes while signed in. Keep the app executable at its installed path and allow Windows notifications. |
| Web | Uses a page timer and service worker. The page must stay open, notification permission must be granted, and the site must use HTTPS or localhost. Closing the page stops alerts; elapsed alerts are skipped when it opens again. |

The repository contains an iOS runner, but reminder scheduling is not wired up for iOS. No iOS release is provided.

## Build from source

Install the Flutter SDK and platform tooling, then run from the repository root:

```sh
flutter pub get
flutter run -d android
flutter test
flutter analyze
```

To build an Android APK:

```sh
flutter build apk --release
```

The output is `build/app/outputs/flutter-apk/app-release.apk`. The Android application ID is `com.haya.pingy`. Release builds require `android/key.properties` and a private keystore; both are ignored by Git. The local signing files created for this project must be backed up outside the repository. Every future APK update must use the same keystore, alias, and application ID. Increment the version in `pubspec.yaml` for each release.

On another machine, restore the private keystore and create `android/key.properties` with these fields:

```properties
storeFile=pingy-release.jks
storePassword=<private password>
keyAlias=pingy
keyPassword=<private password>
```

`storeFile` is relative to the `android` directory, or it may be an absolute path. Keep the actual passwords out of Git.

Windows and web builds can be produced with `flutter build windows` and `flutter build web`. Serve `build/web` over HTTPS or localhost for browser notifications. On Windows, the background refresh task is named `PingyReminderRefresh`; inspect it with `schtasks /Query /TN PingyReminderRefresh /V /FO LIST`.

## Before publishing an APK

- Back up the release keystore and signing credentials outside this repository.
- Run `flutter analyze`, `flutter test`, and the Android JVM tests, then build the release APK.
- Complete the [physical Android reminder checks](docs/qa/android-reminders.md), including closed-app alerts, reboot, permissions, notification actions, and selected audio. These checks are still pending in this repository.
- Install the exact APK intended for the GitHub Release on a physical device and verify an update over the previous release.

See [Architecture](ARCHITECTURE.md) for the storage and scheduling design and [release readiness](docs/qa/release-readiness.md) for the remaining distribution checks.
