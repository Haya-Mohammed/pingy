import '../repositories/local_notification_repository.dart';

class InitializeNotifications {
  final LocalNotificationRepository repository;

  InitializeNotifications(this.repository);

  Future<void> call() => repository.initialize();
}
