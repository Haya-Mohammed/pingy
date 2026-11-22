import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/reminders/reminder.dart';
import 'package:remindme_app/features/reminders/reminder_repository.dart';
import 'package:remindme_app/features/notifications/domain/entities/local_notification.dart';
import 'package:remindme_app/features/notifications/domain/repositories/local_notification_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeNotifications implements LocalNotificationRepository {
  final scheduled = <LocalNotification>[];
  final cancelled = <int>[];
  bool permissionGranted = true;

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermission() async => permissionGranted;
  @override
  Future<void> scheduleNotification(LocalNotification notification) async {
    scheduled.add(notification);
  }

  @override
  Future<void> cancelNotification(int id) async => cancelled.add(id);
  @override
  Future<void> cancelAllNotifications() async {}
  @override
  Future<List<int>> getPendingNotificationIds() async => [];
  @override
  Future<void> showNotification(LocalNotification notification) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('saves a reminder and reloads it from storage', () async {
    final prefs = await SharedPreferences.getInstance();
    final notifications = FakeNotifications();
    final repository = ReminderRepository(prefs, notifications);
    final due = DateTime.now().add(const Duration(hours: 2));
    final reminder = Reminder(
      id: 42,
      title: 'Pay bill',
      notes: 'Electricity',
      dueAt: due,
    );

    await repository.save(reminder);

    expect(ReminderRepository(prefs, notifications).load(), [reminder]);
    expect(notifications.scheduled.single.id, 42);
  });

  test('deleting a reminder cancels its notification', () async {
    final prefs = await SharedPreferences.getInstance();
    final notifications = FakeNotifications();
    final repository = ReminderRepository(prefs, notifications);
    final reminder = Reminder(
      id: 7,
      title: 'Visit',
      notes: '',
      dueAt: DateTime.now().add(const Duration(days: 1)),
    );
    await repository.save(reminder);

    await repository.delete(7);

    expect(repository.load(), isEmpty);
    expect(notifications.cancelled, [7]);
  });

  test(
    'permission denial keeps the reminder but reports notifications disabled',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final notifications = FakeNotifications()..permissionGranted = false;
      final repository = ReminderRepository(prefs, notifications);
      final reminder = Reminder(
        id: 9,
        title: 'Call',
        notes: '',
        dueAt: DateTime.now().add(const Duration(hours: 1)),
      );

      final scheduled = await repository.save(reminder);

      expect(scheduled, isFalse);
      expect(repository.load(), [reminder]);
      expect(notifications.scheduled, isEmpty);
    },
  );
}
