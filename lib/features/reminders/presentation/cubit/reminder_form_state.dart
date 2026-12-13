import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_schedule.dart';
import '../../domain/entities/reminder_sound.dart';
import '../../domain/entities/reminder_weekdays.dart';

enum ReminderFormError {
  titleRequired,
  scheduleRequired,
  oneTimeNotFuture,
  noDaysSelected,
}

enum ReminderKind { interval, daily, oneTime }

class ReminderFormState {
  const ReminderFormState({
    this.reminderId,
    this.title = '',
    this.message = '',
    this.schedule,
    this.weekdays = ReminderWeekdays.all,
    this.sound = const DefaultSound(),
    this.iconKey,
    this.vibrate = true,
    this.enabled = true,
    this.oneTimeStatus = OneTimeStatus.scheduled,
  });

  factory ReminderFormState.fromReminder(Reminder reminder) {
    final schedule = reminder.schedule;
    return ReminderFormState(
      reminderId: reminder.id,
      title: reminder.title,
      message: reminder.message,
      schedule: schedule,
      weekdays: schedule is RecurringSchedule
          ? schedule.weekdays
          : ReminderWeekdays.all,
      sound: reminder.sound,
      iconKey: reminder.iconKey,
      vibrate: reminder.vibrate,
      enabled: reminder.enabled,
      oneTimeStatus: reminder.oneTimeStatus,
    );
  }

  final int? reminderId;
  final String title;
  final String message;
  final ReminderSchedule? schedule;
  final Set<int> weekdays;
  final ReminderSound sound;
  final String? iconKey;
  final bool vibrate;
  final bool enabled;
  final OneTimeStatus oneTimeStatus;

  ReminderKind? get kind => switch (schedule) {
    IntervalSchedule() => ReminderKind.interval,
    FixedTimeSchedule() => ReminderKind.daily,
    OneTimeSchedule() => ReminderKind.oneTime,
    null => null,
  };

  ReminderFormState copyWith({
    String? title,
    String? message,
    ReminderSchedule? schedule,
    Set<int>? weekdays,
    ReminderSound? sound,
    String? iconKey,
    bool clearIcon = false,
    bool? vibrate,
    bool? enabled,
  }) {
    final scheduleChanged =
        schedule != null && !identical(schedule, this.schedule);
    return ReminderFormState(
      reminderId: reminderId,
      title: title ?? this.title,
      message: message ?? this.message,
      schedule: schedule ?? this.schedule,
      weekdays: weekdays ?? this.weekdays,
      sound: sound ?? this.sound,
      iconKey: clearIcon ? null : iconKey ?? this.iconKey,
      vibrate: vibrate ?? this.vibrate,
      enabled:
          enabled ??
          (scheduleChanged && oneTimeStatus != OneTimeStatus.scheduled
              ? true
              : this.enabled),
      oneTimeStatus: scheduleChanged ? OneTimeStatus.scheduled : oneTimeStatus,
    );
  }
}
