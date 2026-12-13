import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:remindme_app/core/services/clock.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_sound.dart';
import 'package:remindme_app/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:remindme_app/features/reminders/domain/services/next_occurrence_calculator.dart';
import 'package:remindme_app/features/reminders/domain/usecases/delete_reminder.dart';
import 'package:remindme_app/features/reminders/domain/usecases/load_reminders.dart';
import 'package:remindme_app/features/reminders/domain/usecases/save_reminder.dart';
import 'package:remindme_app/features/reminders/domain/usecases/set_reminder_enabled.dart';
import 'package:remindme_app/features/reminders/injections.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminder_form_state.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:timezone/timezone.dart' as tz;

final _clock = _FixedClock(DateTime.utc(2026, 11, 23));
final _calculator = NextOccurrenceCalculator(location: tz.UTC, clock: _clock);

void main() {
  late _Repository repository;
  late RemindersCubit cubit;

  setUp(() {
    repository = _Repository();
    final save = SaveReminder(repository, _calculator);
    cubit = RemindersCubit(
      LoadReminders(repository),
      save,
      DeleteReminder(repository),
      SetReminderEnabled(repository, _calculator),
    );
    addTearDown(cubit.close);
  });

  test(
    'loads stored reminders and reports a load failure without losing them',
    () async {
      repository.items[1] = _reminder('Walk');
      final states = cubit.stream.map((state) => state.isLoading);
      final loading = expectLater(states.take(2), emitsInOrder([true, false]));
      expect(await cubit.load(), isTrue);
      await loading;
      expect(cubit.state.items.single.title, 'Walk');

      repository.failure = StateError('read failed');
      expect(await cubit.load(), isFalse);
      expect(cubit.state.items.single.title, 'Walk');
      expect(cubit.state.persistenceError, same(repository.failure));
    },
  );

  test('adds, edits and deletes a reminder by id', () async {
    expect(await cubit.save(_reminder('Walk')), isTrue);
    expect(cubit.state.items.single.title, 'Walk');
    expect(await cubit.save(_reminder('Stretch')), isTrue);
    expect(cubit.state.items.single.title, 'Stretch');
    expect(repository.items[1]?.title, 'Stretch');
    expect(await cubit.delete(1), isTrue);
    expect(cubit.state.items, isEmpty);
    expect(repository.items, isEmpty);
  });

  test('pauses and resumes while preserving the other fields', () async {
    final original = _reminder('Walk');
    await cubit.save(original);
    expect(await cubit.setEnabled(1, false), isTrue);
    final paused = cubit.state.items.single;
    expect(paused.enabled, isFalse);
    expect(repository.items[1]?.enabled, isFalse);
    expect(paused.title, original.title);
    expect(paused.message, original.message);
    expect(paused.schedule, same(original.schedule));
    expect(paused.sound, same(original.sound));
    expect(paused.vibrate, original.vibrate);
    expect(paused.iconKey, original.iconKey);
    expect(paused.oneTimeStatus, original.oneTimeStatus);
    expect(await cubit.setEnabled(1, true), isTrue);
    expect(cubit.state.items.single.enabled, isTrue);
    expect(repository.items[1]?.enabled, isTrue);
  });

  test('rolls an optimistic edit back before applying a queued save', () async {
    final original = _reminder('Walk');
    await cubit.save(original);
    final write = Completer<void>();
    repository.nextSave = write.future;
    final optimistic = cubit.stream.firstWhere(
      (state) => state.items.single.title == 'Stretch',
    );
    final failedSave = cubit.save(_reminder('Stretch'));
    await optimistic;
    final laterSave = cubit.save(_reminder('Read', id: 2));
    final failure = StateError('write failed');
    final rollback = cubit.stream.firstWhere(
      (state) => state.persistenceError != null,
    );
    write.completeError(failure);
    expect(await failedSave, isFalse);
    expect((await rollback).items, [original]);
    expect((await rollback).persistenceError, same(failure));
    expect(await laterSave, isTrue);
    expect(cubit.state.persistenceError, isNull);
    expect(cubit.state.items.map((item) => item.title), ['Walk', 'Read']);
  });

  test('rolls back a failed delete and pause', () async {
    final original = _reminder('Walk');
    await cubit.save(original);
    repository.failure = StateError('write failed');
    final deleted = expectLater(
      cubit.stream.take(2).map((state) => state.items),
      emitsInOrder([
        isEmpty,
        [original],
      ]),
    );
    expect(await cubit.delete(1), isFalse);
    await deleted;
    final paused = expectLater(
      cubit.stream.take(2).map((state) => state.items.single.enabled),
      emitsInOrder([false, true]),
    );
    expect(await cubit.setEnabled(1, false), isFalse);
    await paused;
    expect(cubit.state.persistenceError, same(repository.failure));
    expect(cubit.state.schedulingError, isNull);
  });

  test('draft validation and preview follow the occurrence calculator', () {
    final form = ReminderFormCubit();
    addTearDown(form.close);
    expect(form.validate(_clock, _calculator), {
      ReminderFormError.titleRequired,
      ReminderFormError.scheduleRequired,
    });
    expect(form.preview(_clock, _calculator), isEmpty);
    form.setTitle('  Walk  ');
    form.setSchedule(OneTimeSchedule(_clock.now(), minute: 0));
    expect(form.validate(_clock, _calculator), {
      ReminderFormError.oneTimeNotFuture,
    });
    expect(form.buildReminder(1, _clock, _calculator), isNull);
    form.setSchedule(_reminder('Walk').schedule);
    expect(form.validate(_clock, _calculator), isEmpty);
    expect(form.preview(_clock, _calculator).map((due) => due.toUtc()), [
      DateTime.utc(2026, 11, 23, 9),
      DateTime.utc(2026, 11, 23, 9, 30),
      DateTime.utc(2026, 11, 23, 10),
    ]);
    expect(form.buildReminder(1, _clock, _calculator)?.title, 'Walk');
  });

  test('editing preserves the reminder id and personalization', () {
    final original = _reminder('Walk');
    final form = ReminderFormCubit(reminder: original);
    addTearDown(form.close);
    form.setTitle('Stretch');
    form.setMessage('After lunch');
    form.setSound(const DefaultSound());
    form.setIconKey(null);
    form.setVibrate(true);
    final edited = form.buildReminder(2, _clock, _calculator)!;
    expect(edited.id, original.id);
    expect(edited.title, 'Stretch');
    expect(edited.message, 'After lunch');
    final originalSchedule = original.schedule as IntervalSchedule;
    final editedSchedule = edited.schedule as IntervalSchedule;
    expect(editedSchedule.startMinute, originalSchedule.startMinute);
    expect(editedSchedule.endMinute, originalSchedule.endMinute);
    expect(editedSchedule.intervalMinutes, originalSchedule.intervalMinutes);
    expect(editedSchedule.weekdays, originalSchedule.weekdays);
    expect(editedSchedule.startDate, originalSchedule.startDate);
    expect(editedSchedule.endDate, originalSchedule.endDate);
    expect(edited.sound, isA<DefaultSound>());
    expect(edited.iconKey, isNull);
    expect(edited.vibrate, isTrue);
  });

  test(
    'feature registration keeps one lazy list and fresh form drafts',
    () async {
      final dependencies = GetIt.asNewInstance();
      addTearDown(dependencies.reset);
      registerReminderDependencies(dependencies);
      final firstForm = dependencies<ReminderFormCubit>()..setTitle('Walk');
      final secondForm = dependencies<ReminderFormCubit>();
      addTearDown(firstForm.close);
      addTearDown(secondForm.close);
      expect(secondForm.state.title, isEmpty);
      dependencies.registerSingleton<ReminderRepository>(repository);
      repository.items[1] = _reminder('Walk');
      final sharedCubit = dependencies<RemindersCubit>();
      expect(dependencies<RemindersCubit>(), same(sharedCubit));
      expect(await sharedCubit.load(), isTrue);
      expect(sharedCubit.state.items.single.title, 'Walk');
    },
  );
}

Reminder _reminder(String title, {int id = 1}) => Reminder(
  id: id,
  title: title,
  message: 'Take a break',
  iconKey: 'walk',
  vibrate: false,
  schedule: IntervalSchedule(
    startMinute: 540,
    endMinute: 600,
    intervalMinutes: 30,
    weekdays: {DateTime.monday},
  ),
);

class _FixedClock extends Clock {
  _FixedClock(this.instant);
  final DateTime instant;
  @override
  DateTime now() => instant;
}

class _Repository implements ReminderRepository {
  final items = <int, Reminder>{};
  Object? failure;
  Future<void>? nextSave;

  @override
  Future<List<Reminder>> getAll() async {
    if (failure case final error?) throw error;
    return items.values.toList();
  }

  @override
  Future<void> save(Reminder reminder) async {
    if (failure case final error?) throw error;
    final pending = nextSave;
    nextSave = null;
    await pending;
    items[reminder.id] = reminder;
  }

  @override
  Future<void> delete(int id) async {
    if (failure case final error?) throw error;
    items.remove(id);
  }
}
