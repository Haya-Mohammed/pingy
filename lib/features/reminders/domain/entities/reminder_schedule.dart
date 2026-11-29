// UTC midnight is a representation of calendar fields only.
DateTime calendarDate(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);
int _minute(int value) =>
    RangeError.checkValueInInterval(value, 0, 1439, 'minute');

sealed class ReminderSchedule {
  const ReminderSchedule();
}

final class OneTimeSchedule extends ReminderSchedule {
  final DateTime date;
  final int minute;
  OneTimeSchedule(DateTime date, {required int minute})
    : date = calendarDate(date),
      minute = _minute(minute);
}

sealed class RecurringSchedule extends ReminderSchedule {
  final Set<int> weekdays;
  final DateTime? startDate;
  final DateTime? endDate;
  RecurringSchedule({
    required Set<int> weekdays,
    DateTime? startDate,
    DateTime? endDate,
  }) : weekdays = Set.unmodifiable(weekdays),
       startDate = startDate == null ? null : calendarDate(startDate),
       endDate = endDate == null ? null : calendarDate(endDate) {
    if (weekdays.isEmpty || weekdays.any((d) => d < 1 || d > 7)) {
      throw ArgumentError.value(weekdays, 'weekdays');
    }
    if (this.startDate != null &&
        this.endDate != null &&
        this.endDate!.isBefore(this.startDate!)) {
      throw ArgumentError.value(endDate, 'endDate');
    }
  }
}

final class FixedTimeSchedule extends RecurringSchedule {
  final int minute;
  FixedTimeSchedule({
    required int minute,
    required super.weekdays,
    super.startDate,
    super.endDate,
  }) : minute = _minute(minute);
}

final class IntervalSchedule extends RecurringSchedule {
  static const int wholeDayStartMinute = 0;
  static const int wholeDayEndMinute = 1439;

  final int startMinute;
  final int endMinute;
  final int intervalMinutes;
  IntervalSchedule({
    required int startMinute,
    required int endMinute,
    required this.intervalMinutes,
    required super.weekdays,
    super.startDate,
    super.endDate,
  }) : startMinute = _minute(startMinute),
       endMinute = _minute(endMinute) {
    if (intervalMinutes < 14 || intervalMinutes > 1440) {
      throw ArgumentError.value(intervalMinutes, 'intervalMinutes');
    }
  }
}
