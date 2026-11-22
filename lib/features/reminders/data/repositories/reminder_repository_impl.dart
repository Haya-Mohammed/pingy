import '../../domain/entities/reminder.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../datasources/reminders_local_data_source.dart';
import '../models/reminder_model.dart';

class ReminderRepositoryImpl implements ReminderRepository {
  ReminderRepositoryImpl(this._source, {this.migrate});
  final Future<void> Function()? migrate;
  Future<void>? _ready;

  Future<void> _ensureReady() => _ready ??= _initialize();

  Future<void> _initialize() async {
    try {
      await migrate?.call();
    } catch (_) {
      _ready = null;
      rethrow;
    }
  }

  final ReminderLocalDataSource _source;
  @override
  Future<List<Reminder>> getAll() async {
    await _ensureReady();
    return (await _source.loadAll()).map((row) => row.toDomain()).toList();
  }

  @override
  Future<void> save(Reminder reminder) async {
    await _ensureReady();
    await _source.put(ReminderModel.fromDomain(reminder));
  }

  @override
  Future<void> delete(int id) async {
    await _ensureReady();
    await _source.delete(id);
  }
}
