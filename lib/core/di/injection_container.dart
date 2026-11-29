import 'package:remindme_app/core/config/locale/cubit/locale_cubit.dart';
import 'package:remindme_app/core/config/locale/storage/locale_storage_service.dart';
import 'package:remindme_app/core/config/theme/cubit/theme_cubit.dart';
import 'package:remindme_app/core/config/theme/service/theme_storage_service.dart';
import 'package:remindme_app/core/services/storage/shared_preferences_service.dart';
import 'package:remindme_app/features/home/injections.dart';

import '../utils/helpers/init_hive.dart';
import '../services/clock.dart';
import '../../features/reminders/data/datasources/reminders_local_data_source.dart';
import '../../features/reminders/data/repositories/reminder_repository_impl.dart';
import '../../features/reminders/domain/repositories/reminder_repository.dart'
    as domain;

import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/notifications/injections.dart';
import '../../features/notifications/domain/repositories/local_notification_repository.dart';
import '../../features/reminders/injections.dart';
import '../../features/reminders/reminder_repository.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/reminders/presentation/cubit/reminders_cubit.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  await _initStorage();
  _initLocale();
  _initTheme();

  /// Features
  registerNotificationDependencies();
  await sl<LocalNotificationRepository>().initialize();
  sl.registerLazySingleton<ReminderRepository>(
    () => ReminderRepository(sl(), sl()),
  );
  registerReminderDependencies(sl);
  sl.registerLazySingleton<SettingsCubit>(
    () => SettingsCubit(sl(), reschedule: () => sl<RemindersCubit>().load()),
    dispose: (cubit) => cubit.close(),
  );
  initHomeFeature(sl);
  startReminderReconciliation(sl);
}

Future<void> _initStorage() async {
  final sharedPreferences = await SharedPreferences.getInstance();
  final source = HiveReminderLocalDataSource(await initHive());

  sl.registerSingleton<ReminderLocalDataSource>(source);
  sl.registerLazySingleton<domain.ReminderRepository>(
    () => ReminderRepositoryImpl(
      source,
      migrate: () => migrateLegacyReminders(
        sharedPreferences,
        source,
        const Clock().now(),
      ),
    ),
  );
  sl
    ..registerLazySingleton<SharedPreferences>(() => sharedPreferences)
    ..registerLazySingleton<SharedPreferencesService>(
      () => SharedPreferencesService(sl()),
    );
}

void _initLocale() {
  sl
    ..registerLazySingleton<LocaleStorageService>(
      () => LocaleStorageServiceImpl(sl()),
    )
    ..registerLazySingleton<LocaleCubit>(() => LocaleCubit(sl()));
}

void _initTheme() {
  sl
    ..registerLazySingleton<ThemeStorageService>(
      () => ThemeStorageServiceImpl(sl()),
    )
    ..registerLazySingleton<ThemeCubit>(() => ThemeCubit(sl()));
}
