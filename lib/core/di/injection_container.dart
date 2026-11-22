import 'package:remindme_app/core/config/locale/cubit/locale_cubit.dart';
import 'package:remindme_app/core/config/locale/storage/locale_storage_service.dart';
import 'package:remindme_app/core/config/theme/cubit/theme_cubit.dart';
import 'package:remindme_app/core/config/theme/service/theme_storage_service.dart';
import 'package:remindme_app/core/services/storage/shared_preferences_service.dart';
import 'package:remindme_app/core/services/storage/storage_keys.dart';
import 'package:remindme_app/features/home/injections.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/notifications/injections.dart';
import '../../features/notifications/domain/repositories/local_notification_repository.dart';
import '../../features/reminders/reminder_repository.dart';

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
  initHomeFeature(sl);
}

Future<void> _initStorage() async {
  final sharedPreferences = await SharedPreferences.getInstance();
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
