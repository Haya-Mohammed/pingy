import 'package:get_it/get_it.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';

import '../notifications/data/services/android_alarm_bridge.dart';
import '../notifications/data/services/reminder_scheduler.dart';
import '../notifications/data/services/web_reminder_scheduler.dart';
import '../notifications/data/services/web_notification_bridge.dart';
import '../notifications/data/services/windows_reminder_scheduler.dart';
import '../notifications/data/services/local_notification_service.dart';
import '../notifications/data/services/windows_task_registration.dart';
import '../notifications/data/services/windows_plugin_gateway.dart';
import '../notifications/data/services/windows_foreground_refresh.dart';
import '../settings/presentation/cubit/settings_cubit.dart';

import '../../core/services/clock.dart';
import 'domain/entities/reminder.dart';
import 'domain/services/next_occurrence_calculator.dart';
import 'domain/usecases/delete_reminder.dart';
import 'domain/usecases/load_reminders.dart';
import 'domain/usecases/save_reminder.dart';
import 'domain/usecases/set_reminder_enabled.dart';
import 'presentation/cubit/reminder_form_cubit.dart';
import 'presentation/cubit/reminders_cubit.dart';

void registerReminderDependencies(GetIt sl) {
  sl
    ..registerLazySingleton(
      () => ReminderScheduler(const AndroidAlarmBridge(), sl()),
    )
    ..registerLazySingleton(Clock.new)
    ..registerLazySingleton(() => NextOccurrenceCalculator(clock: sl()))
    ..registerLazySingleton(
      () => WebReminderScheduler(
        bridge: const BrowserNotificationBridge(),
        calculator: sl(),
      ),
    )
    ..registerLazySingleton(
      () => WindowsReminderScheduler(
        gateway: WindowsPluginGateway(sl<LocalNotificationService>()),
        calculator: sl(),
        ensureBackgroundRefresh: WindowsTaskRegistration().ensureRegistered,
      ),
    )
    ..registerLazySingleton(() => LoadReminders(sl()))
    ..registerLazySingleton(() => SaveReminder(sl(), sl()))
    ..registerLazySingleton(() => DeleteReminder(sl()))
    ..registerLazySingleton(() => SetReminderEnabled(sl(), sl()))
    ..registerLazySingleton(
      () => RemindersCubit(
        sl(),
        sl(),
        sl(),
        sl(),
        reconcile: kIsWeb
            ? (items) => sl<WebReminderScheduler>().reconcile(
                items,
                sl<SettingsCubit>().state,
              )
            : defaultTargetPlatform == TargetPlatform.android
            ? (items) => sl<ReminderScheduler>().reconcile(
                items,
                sl<SettingsCubit>().state,
              )
            : defaultTargetPlatform == TargetPlatform.windows
            ? (items) => sl<WindowsReminderScheduler>().reconcile(
                items,
                sl<SettingsCubit>().state,
              )
            : null,
      ),
      dispose: (cubit) => cubit.close(),
    )
    ..registerFactoryParam<ReminderFormCubit, Reminder?, void>(
      (reminder, _) => ReminderFormCubit(reminder: reminder),
    );
}

void startReminderReconciliation(GetIt sl) {
  if (kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.windows) {
    final cubit = sl<RemindersCubit>();
    sl.registerSingleton(
      AppLifecycleListener(onResume: cubit.load),
      dispose: (listener) => listener.dispose(),
    );
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      sl.registerSingleton(
        WindowsForegroundRefresh(() async {
          await cubit.load();
        }),
        dispose: (refresh) => refresh.dispose(),
      );
    }
    cubit.load();
  }
}
