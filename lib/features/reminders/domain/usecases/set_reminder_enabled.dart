import '../entities/reminder.dart';
import '../repositories/reminder_repository.dart';
import '../services/next_occurrence_calculator.dart';

class SetReminderEnabled {
  const SetReminderEnabled(this._repository, this._calculator);

  final ReminderRepository _repository;
  final NextOccurrenceCalculator _calculator;

  Reminder update(Reminder reminder, bool enabled) => Reminder(
    id: reminder.id,
    title: reminder.title,
    message: reminder.message,
    iconKey: reminder.iconKey,
    enabled: enabled,
    oneTimeStatus: reminder.oneTimeStatus,
    schedule: reminder.schedule,
    sound: reminder.sound,
    vibrate: reminder.vibrate,
  );

  Future<void> call(Reminder reminder) {
    if (reminder.enabled) _calculator.validateForSave(reminder);
    return _repository.save(reminder);
  }
}
