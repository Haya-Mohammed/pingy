import '../../../reminders/domain/entities/reminder.dart';
import '../../../reminders/domain/services/next_occurrence_calculator.dart';
import '../../../settings/domain/entities/app_reminder_settings.dart';
import '../../domain/entities/schedule_status.dart';
import 'windows_occurrence_id.dart';
import 'windows_notification_gateway.dart';

class WindowsReminderScheduler {
  WindowsReminderScheduler({
    required this.gateway,
    NextOccurrenceCalculator? calculator,
    DateTime Function()? now,
    Future<bool> Function()? ensureBackgroundRefresh,
  }) : calculator = calculator ?? const NextOccurrenceCalculator(),
       now = now ?? DateTime.now,
       ensureBackgroundRefresh = ensureBackgroundRefresh ?? _availableForTests;

  static Future<bool> _availableForTests() async => true;

  final WindowsNotificationGateway gateway;
  final NextOccurrenceCalculator calculator;
  final DateTime Function() now;
  final Future<bool> Function() ensureBackgroundRefresh;

  Future<ScheduleStatus> reconcile(
    List<Reminder> reminders,
    AppReminderSettings settings,
  ) async {
    try {
      final current = now();
      final end = current.add(const Duration(days: 1));
      final desired = <int, (Reminder, DateTime)>{};
      final ordered = reminders.toList()..sort((a, b) => a.id.compareTo(b.id));
      for (final reminder in ordered) {
        var cursor = current;
        for (var count = 0; count < 97; count++) {
          final due = calculator.next(reminder, cursor);
          if (due == null || due.isAfter(end)) break;
          var id = windowsOccurrenceId(reminder.id, due);
          while (desired.containsKey(id)) {
            id = (id + 1) & 0x7fffffff;
          }
          desired[id] = (reminder, due);
          cursor = due;
        }
      }
      for (final id in await gateway.pendingIds()) {
        await gateway.cancel(id);
      }
      for (final entry in desired.entries) {
        await gateway.schedule(entry.key, entry.value.$1, entry.value.$2);
      }
      return await ensureBackgroundRefresh()
          ? ScheduleStatus.scheduled
          : ScheduleStatus.approximate;
    } catch (_) {
      return ScheduleStatus.unscheduled;
    }
  }
}
