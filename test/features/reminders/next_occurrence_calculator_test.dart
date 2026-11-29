import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/reminders/domain/services/next_occurrence_calculator.dart';

void main() {
  data.initializeTimeZones();
  final utc = NextOccurrenceCalculator(location: tz.UTC);
  final monday = DateTime.utc(2026, 11, 23);
  Reminder reminder(
    ReminderSchedule schedule, {
    OneTimeStatus status = OneTimeStatus.scheduled,
    bool enabled = true,
  }) => Reminder(
    id: 1,
    title: 'Walk',
    schedule: schedule,
    oneTimeStatus: status,
    enabled: enabled,
  );
  test('window includes both aligned endpoints and skips unselected days', () {
    final rule = reminder(
      IntervalSchedule(
        startMinute: 540,
        endMinute: 1020,
        intervalMinutes: 30,
        weekdays: {1},
      ),
    );
    final times = utc.preview(rule, monday, count: 18);
    expect(times.first, monday.add(const Duration(hours: 9)));
    expect(times[1], monday.add(const Duration(hours: 9, minutes: 30)));
    expect(times[16], monday.add(const Duration(hours: 17)));
    expect(times.last, DateTime.utc(2026, 11, 30, 9));
  });
  test('overnight window can finish beyond the inclusive last start date', () {
    final rule = reminder(
      IntervalSchedule(
        startMinute: 1320,
        endMinute: 360,
        intervalMinutes: 120,
        weekdays: {1},
        startDate: monday,
        endDate: monday,
      ),
    );
    expect(utc.preview(rule, DateTime.utc(2026, 11, 24), count: 5), [
      DateTime.utc(2026, 11, 24, 2),
      DateTime.utc(2026, 11, 24, 4),
      DateTime.utc(2026, 11, 24, 6),
    ]);
  });
  test('one-time status, pause and exclusive cutoff suppress delivery', () {
    final schedule = OneTimeSchedule(monday, minute: 540);
    final due = monday.add(const Duration(hours: 9));
    expect(utc.next(reminder(schedule), monday), due);
    expect(utc.next(reminder(schedule), due), isNull);
    expect(
      utc.next(reminder(schedule, status: OneTimeStatus.fired), monday),
      isNull,
    );
    expect(utc.next(reminder(schedule, enabled: false), monday), isNull);
  });
  final ny = NextOccurrenceCalculator(
    location: tz.getLocation('America/New_York'),
  );
  test('spring gap skips the missing local time', () {
    final rule = reminder(FixedTimeSchedule(minute: 150, weekdays: {7}));
    expect(
      ny.next(rule, DateTime.utc(2026, 3, 8))!.toUtc(),
      DateTime.utc(2026, 3, 15, 6, 30),
    );
  });
  test('autumn overlap delivers only the first instance', () {
    final rule = reminder(FixedTimeSchedule(minute: 90, weekdays: {7}));
    final times = ny.preview(rule, DateTime.utc(2026, 11, 1), count: 2);
    expect(times.map((t) => t.toUtc()), [
      DateTime.utc(2026, 11, 1, 5, 30),
      DateTime.utc(2026, 11, 8, 6, 30),
    ]);
  });
  test('changing zone preserves selected wall time', () {
    final rule = reminder(FixedTimeSchedule(minute: 540, weekdays: {1}));
    expect(utc.next(rule, monday)!.toUtc(), DateTime.utc(2026, 11, 23, 9));
    expect(ny.next(rule, monday)!.toUtc(), DateTime.utc(2026, 11, 23, 14));
  });
  test('paused scheduled one-time reminders still require a future time', () {
    final past = OneTimeSchedule(
      monday.subtract(const Duration(days: 1)),
      minute: 0,
    );
    expect(
      () => utc.validateForSave(reminder(past, enabled: false), after: monday),
      throwsArgumentError,
    );
    final future = OneTimeSchedule(monday, minute: 1);
    utc.validateForSave(reminder(future, enabled: false), after: monday);
  });
  test('title preserves its original spacing and rejects blank text', () {
    final schedule = OneTimeSchedule(monday, minute: 0);
    expect(
      Reminder(id: 1, title: ' Walk ', schedule: schedule).title,
      ' Walk ',
    );
    expect(
      () => Reminder(id: 1, title: '  ', schedule: schedule),
      throwsArgumentError,
    );
  });
  test('invalid inputs are rejected before scheduling', () {
    expect(
      () => FixedTimeSchedule(minute: 540, weekdays: {}),
      throwsArgumentError,
    );
    expect(
      () => FixedTimeSchedule(
        minute: 540,
        weekdays: {1},
        startDate: monday,
        endDate: monday.subtract(const Duration(days: 1)),
      ),
      throwsArgumentError,
    );
    expect(
      () => IntervalSchedule(
        startMinute: 540,
        endMinute: 600,
        intervalMinutes: 13,
        weekdays: {1},
      ),
      throwsArgumentError,
    );
    expect(
      () => IntervalSchedule(
        startMinute: 540,
        endMinute: 600,
        intervalMinutes: 1441,
        weekdays: {1},
      ),
      throwsArgumentError,
    );
    expect(
      IntervalSchedule(
        startMinute: 540,
        endMinute: 600,
        intervalMinutes: 14,
        weekdays: {1},
      ).intervalMinutes,
      14,
    );
    expect(
      IntervalSchedule(
        startMinute: 540,
        endMinute: 600,
        intervalMinutes: 1440,
        weekdays: {1},
      ).intervalMinutes,
      1440,
    );
    final expired = OneTimeSchedule(monday, minute: 0);
    expect(
      () => Reminder(id: 1, title: ' ', schedule: expired),
      throwsArgumentError,
    );
    expect(
      () => utc.validateForSave(reminder(expired), after: monday),
      throwsArgumentError,
    );
  });
}
