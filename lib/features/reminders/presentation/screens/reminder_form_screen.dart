import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/core/services/clock.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:remindme_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:remindme_app/features/notifications/data/services/web_notification_bridge.dart';
import 'package:remindme_app/features/notifications/presentation/widgets/sound_picker_controls.dart';
import 'package:remindme_app/core/config/theme/spacing.dart';
import 'package:remindme_app/core/widgets/glass_backdrop.dart';
import 'package:remindme_app/core/widgets/glass_surface.dart';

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
    return minutes != null && minutes >= 15 && minutes <= 1440;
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

        void setDateRange(DateTime? start, DateTime? end) {
          final recurring = schedule;
          if (recurring is FixedTimeSchedule) {
            cubit.setSchedule(
              FixedTimeSchedule(
                minute: recurring.minute,
                weekdays: days,
                startDate: start,
                endDate: end,
              ),
            );
          } else if (recurring is IntervalSchedule) {
            cubit.setSchedule(
              IntervalSchedule(
                startMinute: recurring.startMinute,
                endMinute: recurring.endMinute,
                intervalMinutes: recurring.intervalMinutes,
                weekdays: days,
                startDate: start,
                endDate: end,
              ),
            );
          }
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
        Widget sectionHeading(String label, IconData icon) => Padding(
          padding: const EdgeInsetsDirectional.only(top: 20, bottom: 12),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        );
        return Scaffold(
          appBar: AppBar(
            title: Text(
              state.reminderId == null ? l.addReminder : l.editReminder,
            ),
          ),
          body: GlassBackdrop(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  key: const Key('reminder_form_list'),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    sectionHeading(l.reminderDetails, Icons.edit_note_rounded),
                    TextFormField(
                      initialValue: state.title,
                      onChanged: cubit.setTitle,
                      decoration: InputDecoration(
                        labelText: l.reminderTitle,
                        errorText:
                            errors.contains(ReminderFormError.titleRequired)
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
                    sectionHeading(l.schedule, Icons.event_repeat_rounded),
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
                          if (date != null && mounted) {
                            cubit.setSchedule(
                              OneTimeSchedule(date, minute: schedule.minute),
                            );
                          }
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
                                _periodLabel(
                                  period,
                                  l.hourShort,
                                  l.minuteShort,
                                ),
                              ),
                              selected:
                                  _validIntervalInput &&
                                  schedule.intervalMinutes == period &&
                                  int.tryParse(_intervalController.text) ==
                                      period,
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
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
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
                          if (minutes != null &&
                              minutes >= 15 &&
                              minutes <= 1440) {
                            setInterval(minutes);
                          }
                        },
                      ),
                    ],
                    if (schedule is RecurringSchedule) ...[
                      Text(l.dateRange, key: const Key('date_range')),
                      ListTile(
                        key: const Key('start_date'),
                        title: Text(l.startDate),
                        subtitle: Text(
                          schedule.startDate == null
                              ? l.anyDate
                              : MaterialLocalizations.of(context)
                                    .formatMediumDate(schedule.startDate!),
                        ),
                        trailing: const Icon(Icons.calendar_today_outlined),
                        onTap: () async {
                          final first = DateTime(2020);
                          final last = schedule.endDate ?? DateTime(2100);
                          final proposed =
                              schedule.startDate ??
                              DateUtils.dateOnly(clock.now());
                          final initial = proposed.isBefore(first)
                              ? first
                              : proposed.isAfter(last)
                              ? last
                              : proposed;
                          final date = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: first,
                            lastDate: last,
                          );
                          if (date != null && mounted) {
                            setDateRange(date, schedule.endDate);
                          }
                        },
                      ),
                      if (schedule.startDate != null)
                        TextButton(
                          onPressed: () => setDateRange(null, schedule.endDate),
                          child: Text(l.clearStartDate),
                        ),
                      ListTile(
                        key: const Key('end_date'),
                        title: Text(l.endDate),
                        subtitle: Text(
                          schedule.endDate == null
                              ? l.anyDate
                              : MaterialLocalizations.of(context)
                                    .formatMediumDate(schedule.endDate!),
                        ),
                        trailing: const Icon(Icons.event_outlined),
                        onTap: () async {
                          final first = schedule.startDate ?? DateTime(2020);
                          final last = DateTime(2100);
                          final proposed =
                              schedule.endDate ??
                              DateUtils.dateOnly(clock.now());
                          final initial = proposed.isBefore(first)
                              ? first
                              : proposed.isAfter(last)
                              ? last
                              : proposed;
                          final date = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: first,
                            lastDate: last,
                          );
                          if (date != null && mounted) {
                            setDateRange(schedule.startDate, date);
                          }
                        },
                      ),
                      if (schedule.endDate != null)
                        TextButton(
                          onPressed: () =>
                              setDateRange(schedule.startDate, null),
                          child: Text(l.clearEndDate),
                        ),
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
                                : (_) =>
                                      cubit.selectWeekends(appSettings.daysOff),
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
                          ReminderFormError.scheduleRequired =>
                            l.scheduleRequired,
                          ReminderFormError.oneTimeNotFuture =>
                            l.oneTimeNotFuture,
                          ReminderFormError.noDaysSelected => l.noDaysSelected,
                        },
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    sectionHeading(l.alertOptions, Icons.tune_rounded),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final choice in <(String?, IconData, String)>[
                          (null, Icons.notifications_none, l.iconNone),
                          ('work', Icons.work_outline, l.iconWork),
                          ('health', Icons.favorite_outline, l.iconHealth),
                          ('exercise', Icons.directions_run, l.iconExercise),
                        ])
                          ChoiceChip(
                            key: Key('icon_${choice.$1 ?? 'none'}'),
                            avatar: Icon(choice.$2, size: 18),
                            label: Text(choice.$3),
                            selected: state.iconKey == choice.$1,
                            onSelected: (_) => cubit.setIconKey(choice.$1),
                          ),
                      ],
                    ),
                    if (!kIsWeb &&
                        defaultTargetPlatform == TargetPlatform.android)
                      SoundPickerControls(
                        sound: state.sound,
                        onChanged: cubit.setSound,
                      ),
                    SwitchListTile(
                      title: Text(l.vibrate),
                      value: state.vibrate,
                      onChanged: cubit.setVibrate,
                    ),
                    if (state.reminderId != null &&
                        schedule is RecurringSchedule)
                      SwitchListTile(
                        title: Text(
                          state.enabled ? l.pauseReminder : l.resumeReminder,
                        ),
                        value: state.enabled,
                        onChanged: cubit.setEnabled,
                      ),
                    const SizedBox(height: AppSpacing.md),
                    GlassSurface(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Builder(
                        builder: (context) {
                          final preview = cubit.preview(
                            clock,
                            calculator,
                            count: 1,
                          );
                          return ListTile(
                            key: const Key('next_alert_preview'),
                            leading: Icon(
                              Icons.notifications_active_outlined,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            title: Text(l.nextAlert),
                            subtitle: Text(
                              preview.isEmpty
                                  ? l.noUpcoming
                                  : '${MaterialLocalizations.of(context).formatMediumDate(preview.first)} · ${TimeOfDay.fromDateTime(preview.first).format(context)}',
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: () async {
                        setState(() => submitted = true);
                        if (state.kind == ReminderKind.interval &&
                            !_validIntervalInput) {
                          return;
                        }
                        final items = sl<RemindersCubit>().state.items;
                        final newId =
                            items.fold<int>(0, (m, r) => r.id > m ? r.id : m) +
                            1;
                        final result = cubit.buildReminder(
                          newId,
                          clock,
                          calculator,
                        );
                        if (result != null) {
                          if (kIsWeb) {
                            try {
                              await const BrowserNotificationBridge()
                                  .requestPermission();
                            } catch (_) {
                              // Saving remains available when notifications are blocked.
                            }
                          }
                          if (context.mounted) {
                            Navigator.pop<Reminder>(context, result);
                          }
                        }
                      },
                      child: Text(l.saveReminder),
                    ),
                    if (state.reminderId != null)
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l.deleteReminder),
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: Text(l.deleteReminder),
                              content: Text(state.title),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, false),
                                  child: Text(
                                    MaterialLocalizations.of(context)
                                        .cancelButtonLabel,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, true),
                                  child: Text(l.deleteReminder),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                          final deleted = await sl<RemindersCubit>().delete(
                            state.reminderId!,
                          );
                            if (deleted && context.mounted) {
                              Navigator.pop(context);
                            }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
