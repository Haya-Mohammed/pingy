# Reminder App architecture

This is a map of the current Flutter codebase for agents adding or changing features. Follow the nearest working feature when making a local change; use the boundaries below for new code. `DESIGN.md` covers visual and interaction conventions, and `AGENTS.md` covers repository workflow.

## At a glance

Reminder App is a local-first Flutter application that gives the user small, timely reminders (for example "check your posture", "stretch", "rest your eyes") **while they are using the app**, and optionally as local notifications when the app is in the background. Features separate **presentation** (widgets and Cubits), **domain** (entities, repository contracts, and use cases), and **data** (local sources, models, and repository implementations). `get_it` wires dependencies, `flutter_bloc` supplies UI state, Hive persists app data, and generated localization supplies English and Arabic strings. There is no remote API layer in the current app.

```text
Widget/page -> Cubit -> use case -> repository interface
                                     |
                                     v
                         repository implementation -> local data source -> Hive
```

The reminder timing path is different, because it is driven by time and app lifecycle rather than by a user tap:

```text
App lifecycle + Clock -> ReminderEngine -> SessionCubit -> nudge UI (card / banner)
                              |                                |
                              |                                v
                              |                    user action: Done / Snooze / Dismiss
                              v                                |
                  NotificationService (background only)        v
                                                     LogReminderResponse use case -> history
```

This is the common path, not a rule every feature follows. The session and home features have shorter paths described below.

## Repository layout

| Path                                                       | Responsibility                                                                                                                                                                                    |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `lib/main.dart`                                            | Flutter entry point; initializes dependencies and launches `MyApp`, or `StartupErrorApp` on a startup failure.                                                                                    |
| `lib/app.dart`                                             | Root `MultiBlocProvider` and `MaterialApp`; connects settings to theme and locale, registers localization delegates and routes, and hosts the app lifecycle observer that feeds `ReminderEngine`. |
| `lib/home_shell.dart`                                      | Four-tab `NavigationBar` and `IndexedStack` for Home, Reminders, History, and Settings. Also hosts the `BlocListener` that shows the in-app nudge when a reminder is due.                         |
| `lib/bloc_observer.dart`                                   | App-wide Bloc/Cubit observation.                                                                                                                                                                  |
| `lib/config/routes/`                                       | Named route constants and route creation in `app_routes.dart`; route helper in `lib/core/utils/helpers/route_helper.dart`.                                                                        |
| `lib/core/config/theme/`                                   | Active light/dark themes: `palette.dart` (raw colors), `colors.dart` (semantic tokens), `theme.dart` (component styles), `themes.dart` (barrel export). See `DESIGN.md`.                          |
| `lib/core/config/extensions/`                              | `AppColorsExtension` and context access to theme tokens.                                                                                                                                          |
| `lib/config/localization/`                                 | Source ARB files in `l10n/` and generated Dart in `generated/`.                                                                                                                                   |
| `lib/core/constants/`                                      | Box names, enums (reminder type, response type), Hive type IDs, strings, and shared size constants.                                                                                               |
| `lib/core/shared/widgets/`                                 | Reusable UI components, including `ReminderNudgeCard`, chips, dialogs, loader, banner, and snackbar helper.                                                                                       |
| `lib/core/utils/`                                          | Seed data (default reminder templates), extensions, errors, Hive setup, dependency setup, and routing helpers.                                                                                    |
| `lib/core/services/`                                       | App-level services: `notification_service.dart` (local notifications and permissions) and the injectable `Clock` used for all time logic.                                                         |
| `lib/features/`                                            | Feature-owned data, domain, presentation, and dependency registrations.                                                                                                                           |
| `test/`                                                    | Flutter tests; reminder engine, reminders repository, and history tests.                                                                                                                          |
| `android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/` | Flutter platform projects.                                                                                                                                                                        |
| `pubspec.yaml`                                             | Package dependencies and Flutter/localization configuration.                                                                                                                                      |

## Startup and dependency setup

1. `main.dart` ensures Flutter bindings, calls `initDependencies()`, then runs `MyApp`. It catches startup errors and displays `StartupErrorApp`.
2. `core/utils/helpers/dependencies.dart` sets `AppBlocObserver`, initializes the notification service, awaits Hive initialization, then calls `setupDependencies()`.
3. `core/utils/helpers/init_hive.dart` registers Hive adapters, opens the reminders, history, and settings boxes, and seeds default reminder templates (for example a posture check) if the reminders box is empty. Its box recovery path can recreate a box after an open failure.
4. `core/utils/helpers/injection_container.dart` exposes `sl = GetIt.instance`, registers `SharedPreferences` and the `Clock`, then calls each feature's injection function.
5. `app.dart` provides the long-lived `SettingsCubit`, `RemindersCubit`, and `SessionCubit`. `HomeShell` hosts the main tabs; `AppRoutes` builds pushed pages.

Feature registrations live in `reminders_injection.dart`, `session_injection.dart`, `history_injection.dart`, and `settings_injection.dart` at their feature roots. Follow their registration order: external store or service, data source, repository, use case where present, then Cubit. A page-specific Cubit such as `ReminderFormCubit` is registered as a factory; shared Cubits are registered as lazy singletons and provided near the app root.

## Feature map

| Feature               | Main files and role                                                                                                                                                                                                                                                                                                                                                          |
| --------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `features/reminders/` | Reminder library and form. `domain/entities/reminder.dart` is the app-facing type (title, message, type, interval, active window, enabled flag); `data/model/reminder_model.dart` is the Hive type. `RemindersCubit` loads, creates, edits, enables, and deletes reminders; `ReminderFormCubit` owns form state. Full repository-interface and use-case stack.               |
| `features/session/`   | The "while using the app" engine. `ReminderEngine` (a service under `data/services/`) listens to app lifecycle, ticks on the injected `Clock`, and emits due reminders. `SessionCubit` subscribes to it, holds the current nudge, and handles Done, Snooze, and Dismiss. It reads enabled reminders from `RemindersCubit` and writes responses through the history use case. |
| `features/history/`   | Responses to reminders (done, snoozed, dismissed) with timestamps, plus daily counts and streaks derived from them. `HistoryCubit` uses the repository contract and a `LogReminderResponse` use case.                                                                                                                                                                        |
| `features/home/`      | Presentation-only dashboard assembled from reminders, session, and history state: next reminder, today's progress, and the streak. There is no home repository or domain layer.                                                                                                                                                                                              |
| `features/settings/`  | Theme, language, profile, notification permission and background-reminder toggle, quiet hours, and default snooze length. Settings models serialize to maps in the settings Hive box. `SettingsCubit` drives `MaterialApp` theme and locale through `app.dart`.                                                                                                              |

Within a feature, place persistence code in `data/datasources/` or `data/services/`, serialization types in `data/model/` or `data/models/`, repository implementations in `data/repositories/`, business types and contracts in `domain/`, and Cubits, pages, and widgets in `presentation/`. Preserve a feature's existing singular or plural directory spelling when editing it.

## Reminder engine and in-app nudges

- **Foreground only by default.** `ReminderEngine` runs while the app is resumed. On `AppLifecycleState.paused` it stops ticking and, if background reminders are enabled in settings, asks `NotificationService` to schedule local notifications for the next due times. On resume it cancels those and recomputes due reminders from the current time.
- **One timer owner.** Only `ReminderEngine` owns timers. Widgets and Cubits never create their own `Timer` or `Timer.periodic` for reminders.
- **Injected time.** All time logic uses the `Clock` from `core/services/` so tests can advance time without waiting.
- **Due rules.** A reminder is due when it is enabled, inside its active window and outside quiet hours, and its interval has elapsed since it was last shown, done, or snoozed. Keep these rules in the engine or a domain use case, not in widgets.
- **One nudge at a time.** `SessionCubit` shows a single nudge. If several reminders become due together, queue them by priority and show the next one after the current one is handled.
- **Showing the nudge.** `HomeShell` listens to `SessionCubit` and shows `ReminderNudgeCard` as a non-blocking banner or card. It must not steal focus from forms or interrupt text input. Use the coral accent tokens for the nudge and indigo for its action buttons (see `DESIGN.md`).
- **Responses are logged.** Done, Snooze, and Dismiss each write a history entry through the history use case so progress and streaks stay consistent.

## Data and state flow

For a typical reminder operation, a page calls `RemindersCubit`; the Cubit calls a reminder use case; the use case calls `ReminderRepository`; `ReminderRepositoryImpl` converts between `Reminder` and `ReminderModel`; `RemindersLocalDataSourceImpl` reads or writes `Box<ReminderModel>`. The Cubit emits loading, loaded, and error states for the UI. Add, update, and delete use optimistic list updates and roll back on persistence errors.

Hive box names are in `lib/core/constants/constants.dart`. Reminders use generated Hive adapters (`*.g.dart`). Settings and history entries are stored as maps in dynamic boxes. Default reminder templates live in `lib/core/utils/data/` and are applied only when the reminders box is empty. If a persisted model changes, check its adapter/type ID and migration implications before editing storage code.

The UI reads Cubits with `context.read`, `context.watch`, `BlocBuilder`, or `BlocConsumer`. Keep feature state transitions in Cubits and avoid direct Hive access from widgets. Use repository contracts when the feature already has them. When one feature depends on another (session reads reminders, home reads session and history), inspect the existing registration and subscription behavior so updates propagate without creating duplicate Cubits. Editing or disabling a reminder must immediately update the engine's due list.

## Routing, localization, and platform work

`HomeShell` handles tab switches. Named detail and form routes (reminder form, reminder details) are declared in `config/routes/app_routes.dart` and opened with `Navigator.pushNamed`; route arguments are checked there. Put new route constants and argument handling in that file, and reuse an existing Cubit with `BlocProvider.value` when the route needs the shared instance.

The source strings are `config/localization/l10n/intl_en.arb` and `intl_ar.arb`; generated output is under `config/localization/generated/`. `context.text` from `core/utils/extensions/localization_extension.dart` accesses translated strings. Default reminder titles and messages are localized strings, not hard-coded text. Do not edit generated localization files by hand. Theme and locale settings are applied at the root `MaterialApp`, and text direction follows the locale (Arabic is RTL), so use directional paddings and alignment.

`core/services/notification_service.dart` owns local notification setup, permission requests, scheduling, and cancelation. Platform permissions and configuration live in the relevant platform projects (for example the notification permission on Android 13 and later). Keep platform calls behind services rather than in pages, and handle a denied permission by falling back to in-app reminders only.

## Adding a feature

1. Start under `lib/features/<feature>/`. Add only the layers the feature needs; follow the nearest existing feature's file names and dependency pattern (`reminders/` for the full stack, `home/` for presentation-only).
2. Define domain entities and repository contracts before persistence details when using the full feature pattern. Keep Hive models and conversion in `data/`.
3. Register the new dependencies in a feature injection file and call it from `setupDependencies()` in `injection_container.dart`.
4. Add a Cubit/state and presentation pages/widgets. Provide the Cubit at the narrowest suitable lifetime; use the app root only for state shared across tabs or with the engine.
5. Add a route in `app_routes.dart` if the page is pushed, or update `HomeShell` if it is a top-level destination. Add English and Arabic ARB strings and follow `DESIGN.md` for UI.
6. Add focused `*_test.dart` coverage under `test/`, preferably mirroring the feature path. For anything time-based, drive the `Clock` in tests instead of real delays. Run `dart format lib test`, `flutter analyze`, and `flutter test`. Regenerate Hive adapters after annotated model changes and localization output after ARB changes.

Generated `*.g.dart` adapters and localization Dart files should be regenerated with project tooling, never hand-edited. Keep feature work out of platform directories unless it requires native configuration.
