import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/clock.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_schedule.dart';
import '../../domain/entities/reminder_sound.dart';
import '../../domain/entities/reminder_weekdays.dart';
import '../../domain/services/next_occurrence_calculator.dart';
import 'reminder_form_state.dart';

class ReminderFormCubit extends Cubit<ReminderFormState> {
  ReminderFormCubit({Reminder? reminder})
    : super(
        reminder == null
            ? const ReminderFormState()
            : ReminderFormState.fromReminder(reminder),
      );

  void setTitle(String title) => emit(state.copyWith(title: title));
  void setMessage(String message) => emit(state.copyWith(message: message));
  void setSchedule(ReminderSchedule schedule) =>
      emit(state.copyWith(schedule: schedule));

  void setWeekdays(Set<int> days) {
    if (days.any((day) => day < 1 || day > 7)) {
      throw ArgumentError.value(days, 'days');
    }
    emit(state.copyWith(weekdays: Set.unmodifiable(days)));
  }

  void toggleWeekday(int day) {
    final days = {...state.weekdays};
    if (!days.remove(day)) days.add(day);
    setWeekdays(days);
  }

  void selectEveryDay() => setWeekdays(ReminderWeekdays.all);
  void selectWeekdays([Set<int> workdays = ReminderWeekdays.workWeek]) =>
      setWeekdays(workdays);
  void selectWeekends([Set<int> daysOff = ReminderWeekdays.weekend]) =>
      setWeekdays(daysOff);
  void setSound(ReminderSound sound) => emit(state.copyWith(sound: sound));
  void setIconKey(String? iconKey) =>
      emit(state.copyWith(iconKey: iconKey, clearIcon: iconKey == null));
  void setVibrate(bool vibrate) => emit(state.copyWith(vibrate: vibrate));
  void setEnabled(bool enabled) => emit(state.copyWith(enabled: enabled));

  Set<ReminderFormError> validate(
    Clock clock,
    NextOccurrenceCalculator calculator,
  ) {
    final errors = <ReminderFormError>{
      if (state.title.trim().isEmpty) ReminderFormError.titleRequired,
      if (state.schedule == null) ReminderFormError.scheduleRequired,
      if (state.schedule is RecurringSchedule && state.weekdays.isEmpty)
        ReminderFormError.noDaysSelected,
    };
    if (state.schedule is OneTimeSchedule &&
        !_validOneTime(clock.now(), calculator)) {
      errors.add(ReminderFormError.oneTimeNotFuture);
    }
    return errors;
  }

  Reminder? buildReminder(
    int newId,
    Clock clock,
    NextOccurrenceCalculator calculator,
  ) => validate(clock, calculator).isEmpty
      ? _draft(state.reminderId ?? newId)
      : null;

  List<DateTime> preview(
    Clock clock,
    NextOccurrenceCalculator calculator, {
    int count = 3,
  }) {
    if (state.schedule == null ||
        (state.schedule is RecurringSchedule && state.weekdays.isEmpty)) {
      return const [];
    }
    return calculator.preview(
      _draft(state.reminderId ?? 0),
      clock.now(),
      count: count,
    );
  }

  bool _validOneTime(DateTime now, NextOccurrenceCalculator calculator) {
    try {
      calculator.validateForSave(_draft(state.reminderId ?? 0), after: now);
      return true;
    } on ArgumentError {
      return false;
    }
  }

  Reminder _draft(int id) => Reminder(
    id: id,
    // Timing validation and preview do not require a user-entered title.
    title: state.title.trim().isEmpty ? 'Reminder' : state.title.trim(),
    message: state.message,
    schedule: switch (state.schedule!) {
      FixedTimeSchedule s => FixedTimeSchedule(
        minute: s.minute,
        weekdays: state.weekdays,
        startDate: s.startDate,
        endDate: s.endDate,
      ),
      IntervalSchedule s => IntervalSchedule(
        startMinute: s.startMinute,
        endMinute: s.endMinute,
        intervalMinutes: s.intervalMinutes,
        weekdays: state.weekdays,
        startDate: s.startDate,
        endDate: s.endDate,
      ),
      OneTimeSchedule s => s,
    },
    sound: state.sound,
    iconKey: state.iconKey,
    vibrate: state.vibrate,
    enabled: state.enabled,
    oneTimeStatus: state.oneTimeStatus,
  );
}
