import 'package:remindme_app/features/notifications/presentation/notification_tap_handler.dart';
import 'package:get_it/get_it.dart';

import 'data/repositories/local_notification_repository_impl.dart';
import 'data/services/local_notification_service.dart';
import 'domain/repositories/local_notification_repository.dart';
import 'domain/usecases/cancel_all_notifications.dart';
import 'domain/usecases/cancel_notification.dart';
import 'domain/usecases/initialize_notifications.dart';
import 'domain/usecases/schedule_notification.dart';
import 'domain/usecases/show_notification.dart';

final sl = GetIt.instance;

void registerNotificationDependencies() {
  sl.registerLazySingleton<LocalNotificationService>(() => LocalNotificationService());

  sl.registerLazySingleton<LocalNotificationRepository>(
    () => LocalNotificationRepositoryImpl(sl()),
  );

  sl.registerLazySingleton(() => InitializeNotifications(sl()));
  sl.registerLazySingleton(() => ShowNotification(sl()));
  sl.registerLazySingleton(() => ScheduleNotification(sl()));
  sl.registerLazySingleton(() => CancelNotification(sl()));
  sl.registerLazySingleton(() => CancelAllNotifications(sl()));

  sl.registerLazySingleton(() => NotificationTapHandler(sl()));
}
