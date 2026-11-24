import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/reminder.dart';
import '../../domain/usecases/delete_reminder.dart';
import '../../domain/usecases/load_reminders.dart';
import '../../domain/usecases/save_reminder.dart';
import '../../domain/usecases/set_reminder_enabled.dart';
import '../../../notifications/data/services/reminder_scheduler.dart';
import 'reminders_state.dart';

class RemindersCubit extends Cubit<RemindersState> {
  RemindersCubit(
    this._load,
    this._save,
    this._delete,
    this._setEnabled, {
    this.reconcile,
  }) : super(RemindersState());

  final LoadReminders _load;
  final SaveReminder _save;
  final DeleteReminder _delete;
  final SetReminderEnabled _setEnabled;
  final Future<ScheduleStatus> Function(List<Reminder>)? reconcile;
  Future<void> _pending = Future.value();

  Future<bool> load() => _enqueue(() async {
    _emit(RemindersState(items: state.items, isLoading: true));
    try {
      await _refresh(await _load());
      return true;
    } catch (error) {
      _emit(RemindersState(items: state.items, persistenceError: error));
      return false;
    }
  });

  Future<bool> save(Reminder reminder) =>
      _enqueue(() => _mutate(_upsert(reminder), () => _save(reminder)));

  Future<bool> delete(int id) => _enqueue(
    () =>
        _mutate(state.items.where((item) => item.id != id), () => _delete(id)),
  );

  Future<bool> setEnabled(int id, bool enabled) => _enqueue(() async {
    final index = state.items.indexWhere((item) => item.id == id);
    if (index < 0) return false;
    final original = state.items[index];
    if (original.enabled == enabled) return true;
    final updated = _setEnabled.update(original, enabled);
    final items = state.items.toList()..[index] = updated;
    return _mutate(items, () => _setEnabled(updated));
  });

  List<Reminder> _upsert(Reminder reminder) {
    final items = state.items.toList();
    final index = items.indexWhere((item) => item.id == reminder.id);
    if (index < 0) {
      items.add(reminder);
    } else {
      items[index] = reminder;
    }
    return items;
  }

  Future<bool> _mutate(
    Iterable<Reminder> items,
    Future<void> Function() persist,
  ) async {
    final previous = state.items;
    _emit(RemindersState(items: items));
    try {
      await persist();
      await _refresh(items.toList());
      return true;
    } catch (error) {
      _emit(RemindersState(items: previous, persistenceError: error));
      return false;
    }
  }

  Future<void> _refresh(List<Reminder> items) async {
    final operation = reconcile;
    if (operation == null) {
      _emit(RemindersState(items: items));
      return;
    }
    try {
      final status = await operation(items);
      _emit(
        RemindersState(
          items: await _load(),
          schedulingError: status == ScheduleStatus.scheduled ? null : status,
        ),
      );
    } catch (error) {
      _emit(RemindersState(items: items, schedulingError: error));
    }
  }

  // A failed optimistic write must restore its snapshot before the next
  // command reads the list.
  Future<bool> _enqueue(Future<bool> Function() action) {
    final result = _pending.then((_) async => !isClosed && await action());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  void _emit(RemindersState next) {
    if (!isClosed) emit(next);
  }
}
