import '../../domain/entities/reminder.dart';

class RemindersState {
  RemindersState({
    Iterable<Reminder> items = const [],
    this.isLoading = false,
    this.persistenceError,
    this.schedulingError,
  }) : items = List.unmodifiable(items);

  final List<Reminder> items;
  final bool isLoading;
  final Object? persistenceError;
  final Object? schedulingError;
}
