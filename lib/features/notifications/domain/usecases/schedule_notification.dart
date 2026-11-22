import '../entities/local_notification.dart';
import '../repositories/local_notification_repository.dart';

class ScheduleNotification {
  final LocalNotificationRepository repository;

  ScheduleNotification(this.repository);

  Future<void> call(LocalNotification notification) {
    return repository.scheduleNotification(notification);
  }
}
