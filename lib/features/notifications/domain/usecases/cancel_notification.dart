import '../repositories/local_notification_repository.dart';

class CancelNotification {
  final LocalNotificationRepository repository;

  CancelNotification(this.repository);

  Future<void> call(int id) {
    return repository.cancelNotification(id);
  }
}
