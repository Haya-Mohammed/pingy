import '../entities/reminder.dart';
import '../repositories/reminder_repository.dart';
import '../services/next_occurrence_calculator.dart';

class SaveReminder {
  const SaveReminder(this._repository, this._calculator);

  final ReminderRepository _repository;
  final NextOccurrenceCalculator _calculator;

  Future<void> call(Reminder reminder) {
    _calculator.validateForSave(reminder);
    return _repository.save(reminder);
  }
}
