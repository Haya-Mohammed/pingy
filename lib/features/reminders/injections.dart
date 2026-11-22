import 'package:get_it/get_it.dart';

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
    ..registerLazySingleton(Clock.new)
    ..registerLazySingleton(() => NextOccurrenceCalculator(clock: sl()))
    ..registerLazySingleton(() => LoadReminders(sl()))
    ..registerLazySingleton(() => SaveReminder(sl(), sl()))
    ..registerLazySingleton(() => DeleteReminder(sl()))
    ..registerLazySingleton(() => SetReminderEnabled(sl(), sl()))
    ..registerLazySingleton(
      () => RemindersCubit(sl(), sl(), sl(), sl()),
      dispose: (cubit) => cubit.close(),
    )
    ..registerFactoryParam<ReminderFormCubit, Reminder?, void>(
      (reminder, _) => ReminderFormCubit(reminder: reminder),
    );
}
