import '../../../reminders/domain/entities/reminder_sound.dart';

class AppReminderSettings {
  final ReminderSound defaultSound;
  final int snoozeMinutes;
  const AppReminderSettings({
    this.defaultSound = const DefaultSound(),
    this.snoozeMinutes = 10,
  });
}
