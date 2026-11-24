import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/notifications/data/services/android_alarm_bridge.dart';
import 'package:remindme_app/features/notifications/data/services/reminder_scheduler.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:remindme_app/features/settings/domain/entities/app_reminder_settings.dart';

class MemoryRepository implements ReminderRepository {
  final rows = <int, Reminder>{};
  int saves = 0;
  @override
  Future<void> save(Reminder value) async {
    rows[value.id] = value;
    saves++;
  }

  @override
  Future<List<Reminder>> getAll() async => rows.values.toList();
  @override
  Future<void> delete(int id) async {
    rows.remove(id);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('remindme/reminder_scheduler');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'imports a missed one-time discovered by native reconciliation',
    () async {
      final repo = MemoryRepository();
      repo.rows[8] = Reminder(
        id: 8,
        title: 'Walk',
        schedule: OneTimeSchedule(DateTime(2026, 11, 23), minute: 540),
      );
      var pending = false;
      var snapshotEnabled = true;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'drainDeliveryJournal':
            if ((call.arguments['acknowledgedEventIds'] as List).isNotEmpty) {
              pending = false;
            }
            return pending
                ? [
                    {
                      'eventId': '8:missed',
                      'reminderId': 8,
                      'result': 'missed',
                      'kind': 'regular',
                      'oneTimeDate': '2026-11-23',
                      'oneTimeMinute': 540,
                    },
                  ]
                : [];
          case 'snapshotRevision':
            return 1;
          case 'replaceSnapshot':
            snapshotEnabled =
                call.arguments['reminders'].single['enabled'] as bool;
            return call.arguments['revision'];
          case 'reconcileAlarms':
            pending = snapshotEnabled;
            return 'scheduled';
          default:
            throw StateError(call.method);
        }
      });
      final scheduler = ReminderScheduler(const AndroidAlarmBridge(), repo);
      expect(
        await scheduler.reconcile(
          await repo.getAll(),
          const AppReminderSettings(),
        ),
        ScheduleStatus.scheduled,
      );
      expect(repo.rows[8]!.oneTimeStatus, OneTimeStatus.missed);
      expect(snapshotEnabled, isFalse);
    },
  );

  test(
    'a paused one-time delivery is persisted before ack and snapshot retry',
    () async {
      final repo = MemoryRepository();
      final day = DateTime(2026, 11, 23);
      repo.rows[8] = Reminder(
        id: 8,
        title: 'Walk',
        enabled: false,
        schedule: OneTimeSchedule(day, minute: 540),
      );
      var acknowledged = false;
      var failWrite = true;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'drainDeliveryJournal':
            if ((call.arguments['acknowledgedEventIds'] as List).contains(
              '8:fired',
            )) {
              expect(repo.rows[8]!.oneTimeStatus, OneTimeStatus.fired);
              acknowledged = true;
            }
            return acknowledged
                ? []
                : [
                    {
                      'eventId': '8:fired',
                      'reminderId': 8,
                      'result': 'fired',
                      'kind': 'regular',
                      'oneTimeDate': '2026-11-23',
                      'oneTimeMinute': 540,
                    },
                  ];
          case 'snapshotRevision':
            return 1;
          case 'replaceSnapshot':
            if (failWrite) throw PlatformException(code: 'write_failed');
            expect(call.arguments['reminders'].single['enabled'], false);
            return call.arguments['revision'];
          case 'reconcileAlarms':
            return 'scheduled';
          default:
            throw StateError(call.method);
        }
      });
      final scheduler = ReminderScheduler(const AndroidAlarmBridge(), repo);
      expect(
        await scheduler.reconcile(
          await repo.getAll(),
          const AppReminderSettings(),
        ),
        ScheduleStatus.unscheduled,
      );
      failWrite = false;
      expect(
        await scheduler.reconcile(
          await repo.getAll(),
          const AppReminderSettings(),
        ),
        ScheduleStatus.scheduled,
      );
      expect(repo.saves, 1);
    },
  );
}
