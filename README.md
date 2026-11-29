# Remind Me

A Flutter reminder app for Android, iOS, Windows, and web.

## Run

From the project directory, install dependencies with `flutter pub get`, then run:

```sh
flutter run -d windows
flutter run -d chrome
```

Build distributable output with `flutter build windows` or `flutter build web`.
The web files are written to `build/web`; serve that directory over HTTP(S).

Reminders and preferences are stored locally on each device or browser. Android
uses native alarms. Browsers do not support delivery of scheduled local
notifications, so the web version stores and displays reminders without
background alarms. Windows also stores and displays reminders, but the current
Windows runner does not schedule background alarms. Its notification plugin
requires an installed package identity for reliable cancellation of previously
shown notifications; this runner is an unpackaged executable.
