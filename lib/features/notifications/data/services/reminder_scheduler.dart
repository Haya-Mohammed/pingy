import '../../../reminders/domain/entities/reminder.dart';
import '../../../reminders/domain/entities/reminder_schedule.dart';
import '../../../reminders/domain/repositories/reminder_repository.dart';
import '../../../settings/domain/entities/app_reminder_settings.dart';
import 'android_alarm_bridge.dart';
import '../../domain/entities/schedule_status.dart';

export '../../domain/entities/schedule_status.dart';

class ReminderScheduler {
  const ReminderScheduler(this.bridge, this.repository);
  final AndroidAlarmBridge bridge;
  final ReminderRepository repository;

  Future<ScheduleStatus> reconcile(
    List<Reminder> reminders,
    AppReminderSettings settings,
  ) async {
    try {
      final items = {for (final reminder in reminders) reminder.id: reminder};
      var events = await bridge.drainDeliveryJournal();
      late ScheduleStatus status;
      do {
        while (events.isNotEmpty) {
          for (final event in events) {
            final item = items[event['reminderId']];
            final rule = item?.schedule;
            final outcome = event['result'];
            if (item == null ||
                rule is! OneTimeSchedule ||
                event['kind'] != 'regular' ||
                (outcome != 'missed' && outcome != 'fired') ||
                item.oneTimeStatus != OneTimeStatus.scheduled ||
                rule.minute != event['oneTimeMinute'] ||
                rule.date.toIso8601String().split('T').first !=
                    event['oneTimeDate']) {
              continue;
            }
            final updated = Reminder(
              id: item.id,
              title: item.title,
              message: item.message,
              schedule: rule,
              iconKey: item.iconKey,
              enabled: false,
              sound: item.sound,
              vibrate: item.vibrate,
              oneTimeStatus: OneTimeStatus.values.byName(outcome as String),
            );
            await repository.save(updated);
            items[item.id] = updated;
          }
          events = await bridge.drainDeliveryJournal(
            acknowledgedEventIds: [
              for (final event in events) event['eventId'] as String,
            ],
          );
        }
        await bridge.replaceSnapshot(
          revision: await bridge.snapshotRevision() + 1,
          reminders: items.values,
          settings: settings,
        );
        status = ScheduleStatus.values.byName(await bridge.reconcileAlarms());
        events = await bridge.drainDeliveryJournal();
      } while (events.isNotEmpty);
      return status;
    } catch (_) {
      return ScheduleStatus.unscheduled;
    }
  }
}
