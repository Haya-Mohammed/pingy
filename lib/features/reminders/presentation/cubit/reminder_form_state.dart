import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_schedule.dart';
import '../../domain/entities/reminder_sound.dart';

enum ReminderFormError { titleRequired, scheduleRequired, oneTimeNotFuture }

class ReminderFormState {
  const ReminderFormState({
    this.reminderId,
    this.title = '',
    this.message = '',
    this.schedule,
    this.sound = const DefaultSound(),
    this.iconKey,
    this.vibrate = true,
    this.enabled = true,
    this.oneTimeStatus = OneTimeStatus.scheduled,
  });

  factory ReminderFormState.fromReminder(Reminder reminder) =>
      ReminderFormState(
        reminderId: reminder.id,
        title: reminder.title,
        message: reminder.message,
        schedule: reminder.schedule,
        sound: reminder.sound,
        iconKey: reminder.iconKey,
        vibrate: reminder.vibrate,
        enabled: reminder.enabled,
        oneTimeStatus: reminder.oneTimeStatus,
      );

  final int? reminderId;
  final String title;
  final String message;
  final ReminderSchedule? schedule;
  final ReminderSound sound;
  final String? iconKey;
  final bool vibrate;
  final bool enabled;
  final OneTimeStatus oneTimeStatus;

  ReminderFormState copyWith({
    String? title,
    String? message,
    ReminderSchedule? schedule,
    ReminderSound? sound,
    String? iconKey,
    bool clearIcon = false,
    bool? vibrate,
  }) => ReminderFormState(
    reminderId: reminderId,
    title: title ?? this.title,
    message: message ?? this.message,
    schedule: schedule ?? this.schedule,
    sound: sound ?? this.sound,
    iconKey: clearIcon ? null : iconKey ?? this.iconKey,
    vibrate: vibrate ?? this.vibrate,
    enabled: enabled,
    oneTimeStatus: schedule == null || identical(schedule, this.schedule)
        ? oneTimeStatus
        : OneTimeStatus.scheduled,
  );
}
