import '../repositories/local_notification_repository.dart';

class CancelAllNotifications {
  final LocalNotificationRepository repository;

  CancelAllNotifications(this.repository);

  Future<void> call() {
    return repository.cancelAllNotifications();
  }
}
