import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/notifications/data/services/windows_reminder_scheduler.dart';
import 'package:remindme_app/features/notifications/data/services/windows_notification_gateway.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/settings/domain/entities/app_reminder_settings.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class MemoryGateway implements WindowsNotificationGateway {
  final pending = <int, DateTime>{};
  final canceled = <int>[];
  @override
  Future<List<int>> pendingIds() async => pending.keys.toList();
  @override
  Future<void> cancel(int id) async {
    canceled.add(id);
    pending.remove(id);
  }

  @override
  Future<void> schedule(int id, Reminder reminder, DateTime due) async {
    pending[id] = due;
  }
}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
  });
  test('schedules distinct reminders and cancels them on pause', () async {
    final gateway = MemoryGateway();
    final scheduler = WindowsReminderScheduler(
      gateway: gateway,
      now: () => DateTime.utc(2026, 11, 29, 8),
    );
    Reminder item(int id, bool enabled) => Reminder(
      id: id,
      title: 'Reminder $id',
      enabled: enabled,
      schedule: OneTimeSchedule(DateTime.utc(2026, 11, 29), minute: 540),
    );
    await scheduler.reconcile([
      item(1, true),
      item(2, true),
    ], const AppReminderSettings());
    expect(gateway.pending.length, 2);
    expect(gateway.pending.keys.toSet().length, 2);
    await scheduler.reconcile([
      item(1, false),
      item(2, true),
    ], const AppReminderSettings());
    expect(gateway.pending.length, 1);
    expect(gateway.canceled.length, 2);
  });

  test(
    'refresh replenishes a dense interval and removes old occurrences',
    () async {
      final gateway = MemoryGateway();
      var current = DateTime.utc(2026, 11, 29, 8);
      var refreshes = 0;
      final scheduler = WindowsReminderScheduler(
        gateway: gateway,
        now: () => current,
        ensureBackgroundRefresh: () async {
          refreshes++;
          return true;
        },
      );
      final reminder = Reminder(
        id: 10,
        title: 'Stretch',
        schedule: IntervalSchedule(
          startMinute: 0,
          endMinute: 1439,
          intervalMinutes: 15,
          weekdays: {1, 2, 3, 4, 5, 6, 7},
        ),
      );
      await scheduler.reconcile([reminder], const AppReminderSettings());
      final firstIds = gateway.pending.keys.toSet();
      expect(firstIds.length, lessThanOrEqualTo(97));
      expect(firstIds, isNotEmpty);
      current = current.add(const Duration(hours: 2));
      await scheduler.reconcile([reminder], const AppReminderSettings());
      expect(gateway.pending.length, lessThanOrEqualTo(97));
      expect(
        gateway.pending.values.every((due) => due.isAfter(current)),
        isTrue,
      );
      expect(gateway.pending.keys.toSet(), isNot(firstIds));
      expect(refreshes, 2);
    },
  );
}
