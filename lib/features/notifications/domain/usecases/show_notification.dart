import '../entities/local_notification.dart';
import '../repositories/local_notification_repository.dart';

class ShowNotification {
  final LocalNotificationRepository repository;

  ShowNotification(this.repository);

  Future<void> call(LocalNotification notification) {
    return repository.showNotification(notification);
  }
}
