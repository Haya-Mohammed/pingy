import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/home/presentation/home_reminder_order.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/reminders/domain/services/next_occurrence_calculator.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('upcoming reminders lead; inactive reminders follow', () {
    final calculator = NextOccurrenceCalculator(location: tz.UTC);
    final now = DateTime.utc(2026, 11, 23, 8);
    Reminder item(int id, int minute, bool enabled) => Reminder(
      id: id,
      title: '$id',
      message: '',
      enabled: enabled,
      schedule: FixedTimeSchedule(
        minute: minute,
        weekdays: const {1, 2, 3, 4, 5, 6, 7},
      ),
    );
    final ordered = orderReminders(
      [item(1, 600, false), item(2, 720, true), item(3, 540, true)],
      calculator,
      now,
    );
    expect(ordered.map((item) => item.id), [3, 2, 1]);
  });
}
