import '../../../reminders/domain/entities/reminder.dart';

abstract class WindowsNotificationGateway {
  Future<List<int>> pendingIds();
  Future<void> schedule(int id, Reminder reminder, DateTime due);
  Future<void> cancel(int id);
}
