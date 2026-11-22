import 'package:timezone/timezone.dart' as tz;

import '../../../../core/services/clock.dart';
import '../entities/reminder.dart';
import '../entities/reminder_schedule.dart';

class NextOccurrenceCalculator {
  final tz.Location? location;
  final Clock clock;
  const NextOccurrenceCalculator({this.location, this.clock = const Clock()});

  void validateForSave(Reminder reminder, {DateTime? after}) {
    final schedule = reminder.schedule;
    if (schedule is! OneTimeSchedule) return;
    if (reminder.oneTimeStatus != OneTimeStatus.scheduled) {
      if (reminder.enabled) {
        throw ArgumentError('Choose a future one-time reminder.');
      }
      return;
    }
    final due = _resolve(schedule.date, schedule.minute, location ?? tz.local);
    if (due == null || !due.isAfter(after ?? clock.now())) {
      throw ArgumentError('Choose a future one-time reminder.');
    }
  }

  DateTime? next(Reminder reminder, DateTime after) {
    if (!reminder.enabled) return null;
    final zone = location ?? tz.local;
    final schedule = reminder.schedule;
    if (schedule is OneTimeSchedule) {
      if (reminder.oneTimeStatus != OneTimeStatus.scheduled) return null;
      final due = _resolve(schedule.date, schedule.minute, zone);
      return due != null && due.isAfter(after) ? due : null;
    }
    final rule = schedule as RecurringSchedule;
    const day = Duration(days: 1);
    var anchor = calendarDate(tz.TZDateTime.from(after, zone)).subtract(day);
    if (rule.startDate != null && anchor.isBefore(rule.startDate!)) {
      anchor = rule.startDate!;
    }
    while (rule.endDate == null || !anchor.isAfter(rule.endDate!)) {
      if (rule.weekdays.contains(anchor.weekday)) {
        for (final minute in _minutes(rule)) {
          final due = _resolve(anchor, minute, zone);
          if (due != null && due.isAfter(after)) return due;
        }
      }
      anchor = anchor.add(day);
    }
    return null;
  }

  static Iterable<int> _minutes(RecurringSchedule rule) sync* {
    switch (rule) {
      case FixedTimeSchedule():
        yield rule.minute;
      case IntervalSchedule():
        final last =
            rule.endMinute + (rule.endMinute < rule.startMinute ? 1440 : 0);
        var minute = rule.startMinute;
        while (true) {
          yield minute;
          if (rule.intervalMinutes > last - minute) break;
          minute += rule.intervalMinutes;
        }
    }
  }

  // Round-trip each possible zone offset. A gap has no matching instant,
  // and choosing the earliest match gives a fold one stable occurrence.
  static DateTime? _resolve(DateTime anchor, int minute, tz.Location zone) {
    final wall = anchor.add(Duration(minutes: minute));
    DateTime? earliest;
    for (final offset in {Duration.zero, ...zone.zones.map((z) => z.offset)}) {
      final instant = wall.subtract(offset);
      if (zone.timeZone(instant.millisecondsSinceEpoch).offset == offset &&
          (earliest == null || instant.isBefore(earliest))) {
        earliest = instant;
      }
    }
    return earliest == null ? null : tz.TZDateTime.from(earliest, zone);
  }

  List<DateTime> preview(
    Reminder reminder,
    DateTime after, {
    required int count,
  }) {
    final result = <DateTime>[];
    var cursor = after;
    while (result.length < count) {
      final due = next(reminder, cursor);
      if (due == null) break;
      result.add(due);
      cursor = due;
    }
    return result;
  }
}
