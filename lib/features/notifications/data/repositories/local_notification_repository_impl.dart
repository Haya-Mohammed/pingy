import '../../domain/entities/local_notification.dart';
import '../../domain/repositories/local_notification_repository.dart';
import '../models/notification_payload.dart';
import '../services/local_notification_service.dart';

class LocalNotificationRepositoryImpl implements LocalNotificationRepository {
  final LocalNotificationService service;

  LocalNotificationRepositoryImpl(this.service);

  @override
  Future<void> initialize() => service.initialize();

  @override
  Future<bool> requestPermission() => service.requestPermission();

  @override
  Future<void> showNotification(LocalNotification notification) {
    return service.showNotification(
      id: notification.id,
      title: notification.title,
      body: notification.body,
      payload: NotificationPayload(extra: notification.payload).encode(),
    );
  }

  @override
  Future<void> scheduleNotification(LocalNotification notification) {
    final date = notification.scheduledDate;

    if (date == null) {
      throw ArgumentError(
        'scheduledDate is required for scheduled notifications.',
      );
    }

    return service.scheduleNotification(
      id: notification.id,
      title: notification.title,
      body: notification.body,
      scheduledDate: date,
      payload: NotificationPayload(extra: notification.payload).encode(),
    );
  }

  @override
  Future<void> cancelNotification(int id) => service.cancelNotification(id);

  @override
  Future<void> cancelAllNotifications() => service.cancelAllNotifications();

  @override
  Future<List<int>> getPendingNotificationIds() =>
      service.getPendingNotificationIds();
}
