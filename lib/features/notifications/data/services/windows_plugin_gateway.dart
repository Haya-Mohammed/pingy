import '../../../reminders/domain/entities/reminder.dart';
import 'local_notification_service.dart';
import 'windows_notification_gateway.dart';

class WindowsPluginGateway implements WindowsNotificationGateway {
  const WindowsPluginGateway(this.service);
  final LocalNotificationService service;

  @override
  Future<List<int>> pendingIds() => service.getPendingNotificationIds();

  @override
  Future<void> schedule(int id, Reminder reminder, DateTime due) =>
      service.scheduleNotification(
        id: id,
        title: reminder.title,
        body: reminder.message,
        scheduledDate: due,
        payload: 'reminder:${reminder.id}',
      );

  @override
  Future<void> cancel(int id) => service.cancelNotification(id);
}
