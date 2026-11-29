import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/core/services/clock.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:remindme_app/features/settings/presentation/cubit/settings_cubit.dart';

import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_schedule.dart';
import '../../domain/entities/reminder_weekdays.dart';
import '../../domain/services/next_occurrence_calculator.dart';
import '../cubit/reminder_form_cubit.dart';
import '../cubit/reminder_form_state.dart';

class ReminderFormScreen extends StatefulWidget {
  const ReminderFormScreen({super.key});
  @override
  State<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends State<ReminderFormScreen> {
  static const _suggestedPeriods = [15, 30, 60, 120, 240, 480, 720, 1440];
  bool submitted = false;
  late final TextEditingController _intervalController;
  final clock = sl<Clock>();
  final calculator = sl<NextOccurrenceCalculator>();

  @override
  void initState() {
    super.initState();
    final schedule = context.read<ReminderFormCubit>().state.schedule;
    _intervalController = TextEditingController(
      text: '${schedule is IntervalSchedule ? schedule.intervalMinutes : 60}',
    );
  }

  @override
  void dispose() {
    _intervalController.dispose();
    super.dispose();
  }

  bool get _validIntervalInput {
    final minutes = int.tryParse(_intervalController.text);
    return minutes != null && minutes >= 14 && minutes <= 1440;
  }

  String _periodLabel(int minutes, String hourUnit, String minuteUnit) =>
      minutes < 60 ? '$minutes $minuteUnit' : '${minutes ~/ 60} $hourUnit';
  TimeOfDay time(int minute) =>
      TimeOfDay(hour: minute ~/ 60, minute: minute % 60);
  int minute(TimeOfDay t) => t.hour * 60 + t.minute;
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReminderFormCubit>();
    final l = context.text;
    final appSettings = context.watch<SettingsCubit>().state;
    return BlocBuilder<ReminderFormCubit, ReminderFormState>(
      builder: (context, state) {
        final schedule = state.schedule;
        final days = state.weekdays.isEmpty
            ? ReminderWeekdays.all
            : state.weekdays;
        final errors = submitted
            ? cubit.validate(clock, calculator)
            : <ReminderFormError>{};
        final now = clock.now().add(const Duration(hours: 1));
        final defaultMinute = now.hour * 60 + now.minute;
        final labels = MaterialLocalizations.of(context).narrowWeekdays;
        final orderedDays = [
          for (var offset = 0; offset < 7; offset++)
            (appSettings.firstDayOfWeek + offset - 1) % 7 + 1,
        ];
        void setInterval(int minutes) {
          if (schedule is! IntervalSchedule) return;
          cubit.setSchedule(
            IntervalSchedule(
              startMinute: schedule.startMinute,
              endMinute: schedule.endMinute,
              intervalMinutes: minutes,
              weekdays: days,
              startDate: schedule.startDate,
              endDate: schedule.endDate,
            ),
          );
        }

        Widget pickTime(String label, int value, void Function(int) change) =>
            ListTile(
              title: Text(label),
              trailing: Text(time(value).format(context)),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: time(value),
                );
                if (t != null && mounted) change(minute(t));
              },
            );
        return Scaffold(
          appBar: AppBar(
            title: Text(
              state.reminderId == null ? l.addReminder : l.editReminder,
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                initialValue: state.title,
                onChanged: cubit.setTitle,
                decoration: InputDecoration(
                  labelText: l.reminderTitle,
                  errorText: errors.contains(ReminderFormError.titleRequired)
                      ? l.titleRequired
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: state.message,
                onChanged: cubit.setMessage,
                decoration: InputDecoration(labelText: l.reminderMessage),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in {
                    ReminderKind.oneTime: l.oneTime,
                    ReminderKind.daily: l.daily,
                    ReminderKind.interval: l.interval,
                  }.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: state.kind == entry.key,
                      onSelected: (_) {
                        if (state.kind == entry.key) return;
                        if (entry.key == ReminderKind.interval) {
                          _intervalController.text = '60';
                        }
                        cubit.setSchedule(switch (entry.key) {
                          ReminderKind.oneTime => OneTimeSchedule(
                            now,
                            minute: defaultMinute,
                          ),
                          ReminderKind.daily => FixedTimeSchedule(
                            minute: defaultMinute,
                            weekdays: days,
                          ),
                          ReminderKind.interval => IntervalSchedule(
                            startMinute: 0,
                            endMinute: 1439,
                            intervalMinutes: 60,
                            weekdays: days,
                          ),
                        });
                      },
                    ),
                ],
              ),
              if (schedule is OneTimeSchedule) ...[
                ListTile(
                  title: Text(
                    MaterialLocalizations.of(context)
                        .formatMediumDate(schedule.date),
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final today = DateUtils.dateOnly(clock.now());
                    final current = DateTime(
                      schedule.date.year,
                      schedule.date.month,
                      schedule.date.day,
                    );
                    final last = today.add(const Duration(days: 3650));
                    final date = await showDatePicker(
                      context: context,
                      initialDate: current.isBefore(today)
                          ? today
                          : current.isAfter(last)
                          ? last
                          : current,
                      firstDate: today,
                      lastDate: last,
                    );
                    if (date != null && mounted)
                      cubit.setSchedule(
                        OneTimeSchedule(date, minute: schedule.minute),
                      );
                  },
                ),
                pickTime(
                  l.oneTime,
                  schedule.minute,
                  (m) => cubit.setSchedule(
                    OneTimeSchedule(schedule.date, minute: m),
                  ),
                ),
              ],
              if (schedule is FixedTimeSchedule)
                pickTime(
                  l.daily,
                  schedule.minute,
                  (m) => cubit.setSchedule(
                    FixedTimeSchedule(
                      minute: m,
                      weekdays: days,
                      startDate: schedule.startDate,
                      endDate: schedule.endDate,
                    ),
                  ),
                ),
              if (schedule is IntervalSchedule) ...[
                pickTime(
                  l.startTime,
                  schedule.startMinute,
                  (m) => cubit.setSchedule(
                    IntervalSchedule(
                      startMinute: m,
                      endMinute: schedule.endMinute,
                      intervalMinutes: schedule.intervalMinutes,
                      weekdays: days,
                      startDate: schedule.startDate,
                      endDate: schedule.endDate,
                    ),
                  ),
                ),
                pickTime(
                  l.endTime,
                  schedule.endMinute,
                  (m) => cubit.setSchedule(
                    IntervalSchedule(
                      startMinute: schedule.startMinute,
                      endMinute: m,
                      intervalMinutes: schedule.intervalMinutes,
                      weekdays: days,
                      startDate: schedule.startDate,
                      endDate: schedule.endDate,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(l.intervalSuggestions),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final period in _suggestedPeriods)
                      ChoiceChip(
                        label: Text(
                          _periodLabel(period, l.hourShort, l.minuteShort),
                        ),
                        selected:
                            _validIntervalInput &&
                            schedule.intervalMinutes == period &&
                            int.tryParse(_intervalController.text) == period,
                        onSelected: (_) {
                          _intervalController.text = '$period';
                          setInterval(period);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('custom_interval_minutes'),
                  controller: _intervalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: l.customIntervalMinutes,
                    helperText: l.intervalRangeHint,
                    errorText: _validIntervalInput
                        ? null
                        : l.intervalRangeError,
                  ),
                  onChanged: (value) {
                    setState(() {});
                    final minutes = int.tryParse(value);
                    if (minutes != null && minutes >= 14 && minutes <= 1440) {
                      setInterval(minutes);
                    }
                  },
                ),
              ],
              if (schedule is RecurringSchedule) ...[
                Text(l.repeatDays),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l.everyDay),
                      selected: ReminderWeekdays.sameDays(
                        state.weekdays,
                        ReminderWeekdays.all,
                      ),
                      onSelected: (_) => cubit.selectEveryDay(),
                    ),
                    ChoiceChip(
                      label: Text(l.weekdays),
                      selected: ReminderWeekdays.sameDays(
                        state.weekdays,
                        appSettings.workdays,
                      ),
                      onSelected: (_) =>
                          cubit.selectWeekdays(appSettings.workdays),
                    ),
                    ChoiceChip(
                      label: Text(l.weekends),
                      selected: ReminderWeekdays.sameDays(
                        state.weekdays,
                        appSettings.daysOff,
                      ),
                      onSelected: appSettings.daysOff.isEmpty
                          ? null
                          : (_) => cubit.selectWeekends(appSettings.daysOff),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final day in orderedDays)
                      FilterChip(
                        label: Text(labels[day % 7]),
                        selected: state.weekdays.contains(day),
                        onSelected: (_) => cubit.toggleWeekday(day),
                      ),
                  ],
                ),
              ],
              for (final error in errors.where(
                (e) => e != ReminderFormError.titleRequired,
              ))
                Text(
                  switch (error) {
                    ReminderFormError.titleRequired => l.titleRequired,
                    ReminderFormError.scheduleRequired => l.scheduleRequired,
                    ReminderFormError.oneTimeNotFuture => l.oneTimeNotFuture,
                    ReminderFormError.noDaysSelected => l.noDaysSelected,
                  },
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              SwitchListTile(
                title: Text(l.vibrate),
                value: state.vibrate,
                onChanged: cubit.setVibrate,
              ),
              FilledButton(
                onPressed: () {
                  setState(() => submitted = true);
                  if (state.kind == ReminderKind.interval &&
                      !_validIntervalInput) {
                    return;
                  }
                  final items = sl<RemindersCubit>().state.items;
                  final newId =
                      items.fold<int>(0, (m, r) => r.id > m ? r.id : m) + 1;
                  final result = cubit.buildReminder(newId, clock, calculator);
                  if (result != null) Navigator.pop<Reminder>(context, result);
                },
                child: Text(l.saveReminder),
              ),
            ],
          ),
        );
      },
    );
  }
}
