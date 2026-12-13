# Release readiness

The public display name is **Pingy** across Android, Windows, and web.
The Flutter package and executable retain their internal `remindme_app` names.

## Required before distribution

- Complete and record the physical Android matrix in `android-reminders.md`.
- Keep the Android application ID `com.haya.pingy` and the release signing key
  stable across releases. Back up the keystore and credentials outside Git.
- Confirm the final app name, icon, screenshots, and store description with
  the publisher. Check the Play Console declaration for exact alarms against
  the app's actual reminder behavior.
- Run the first-user pilot in `first-user-pilot.md`, resolve delivery or
  comprehension failures, then rerun the affected device checks.

Do not describe the app as reliably delivering closed-app Android alerts until
the physical checks have results. The web build requires its page to stay open.
