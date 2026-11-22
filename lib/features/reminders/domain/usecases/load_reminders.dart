import '../entities/reminder.dart';
import '../repositories/reminder_repository.dart';

class LoadReminders {
  const LoadReminders(this._repository);

  final ReminderRepository _repository;

  Future<List<Reminder>> call() => _repository.getAll();
}
