import 'reminder_schedule.dart';
import 'reminder_sound.dart';

enum OneTimeStatus { scheduled, fired, missed }

class Reminder {
  final int id;
  final String title;
  final String message;
  final String? iconKey;
  final bool enabled;
  final OneTimeStatus oneTimeStatus;
  final ReminderSchedule schedule;
  final ReminderSound sound;
  final bool vibrate;
  Reminder({
    required this.id,
    required String title,
    this.message = '',
    this.iconKey,
    this.enabled = true,
    this.oneTimeStatus = OneTimeStatus.scheduled,
    required this.schedule,
    this.sound = const DefaultSound(),
    this.vibrate = true,
  }) : title = title.trim() {
    if (this.title.isEmpty) throw ArgumentError.value(title, 'title');
  }
}
