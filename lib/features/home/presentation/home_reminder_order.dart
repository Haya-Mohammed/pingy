import '../../reminders/domain/entities/reminder.dart';
import '../../reminders/domain/services/next_occurrence_calculator.dart';

List<Reminder> orderReminders(
  Iterable<Reminder> reminders,
  NextOccurrenceCalculator calculator,
  DateTime now,
) {
  final next = <int, DateTime?>{};
  for (final item in reminders) {
    next[item.id] = item.enabled ? calculator.next(item, now) : null;
  }
  return reminders.toList()..sort((a, b) {
    final aNext = next[a.id];
    final bNext = next[b.id];
    if (aNext == null && bNext != null) return 1;
    if (aNext != null && bNext == null) return -1;
    if (aNext != null && bNext != null) {
      final time = aNext.compareTo(bNext);
      if (time != 0) return time;
    }
    if (a.enabled != b.enabled) return a.enabled ? -1 : 1;
    return a.id.compareTo(b.id);
  });
}
