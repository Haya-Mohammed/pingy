import '../entities/reminder.dart';

abstract interface class ReminderRepository {
  Future<List<Reminder>> getAll();
  Future<void> save(Reminder reminder);
  Future<void> delete(int id);
}
