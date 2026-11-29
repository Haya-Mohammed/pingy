import '../../../reminders/domain/entities/reminder_sound.dart';
import '../../../reminders/domain/entities/reminder_weekdays.dart';

class AppReminderSettings {
  final ReminderSound defaultSound;
  final int snoozeMinutes;
  final Set<int> workdays;
  final int firstDayOfWeek;
  final bool use24HourFormat;
  final bool showOnLockScreen;

  const AppReminderSettings({
    this.defaultSound = const DefaultSound(),
    this.snoozeMinutes = 10,
    this.workdays = ReminderWeekdays.workWeek,
    this.firstDayOfWeek = DateTime.monday,
    this.use24HourFormat = false,
    this.showOnLockScreen = true,
  });

  Set<int> get daysOff => ReminderWeekdays.all.difference(workdays);

  AppReminderSettings copyWith({
    ReminderSound? defaultSound,
    int? snoozeMinutes,
    Set<int>? workdays,
    int? firstDayOfWeek,
    bool? use24HourFormat,
    bool? showOnLockScreen,
  }) => AppReminderSettings(
    defaultSound: defaultSound ?? this.defaultSound,
    snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
    workdays: workdays ?? this.workdays,
    firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
    use24HourFormat: use24HourFormat ?? this.use24HourFormat,
    showOnLockScreen: showOnLockScreen ?? this.showOnLockScreen,
  );
}
