import '../../../reminders/domain/entities/reminder.dart';
import 'web_reminder_scheduler.dart';

class BrowserNotificationBridge implements WebReminderBridge {
  const BrowserNotificationBridge();

  @override
  Future<bool> permissionGranted() async => false;

  Future<bool> requestPermission() async => false;

  @override
  String timeZone() => 'UTC';

  @override
  Future<void> show(Reminder reminder) async {}
}
