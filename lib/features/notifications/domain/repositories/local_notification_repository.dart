import '../entities/local_notification.dart';

abstract interface class LocalNotificationRepository {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<void> showNotification(LocalNotification notification);

  Future<void> scheduleNotification(LocalNotification notification);

  Future<void> cancelNotification(int id);

  Future<void> cancelAllNotifications();

  Future<List<int>> getPendingNotificationIds();
}
