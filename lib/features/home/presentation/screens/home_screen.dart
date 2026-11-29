import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/config/theme/spacing.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/core/widgets/glass_backdrop.dart';
import 'package:remindme_app/core/widgets/glass_surface.dart';

import '../../../reminders/domain/entities/reminder.dart';
import '../../../reminders/domain/services/next_occurrence_calculator.dart';
import '../../../reminders/presentation/cubit/reminder_form_cubit.dart';
import '../../../reminders/presentation/cubit/reminders_cubit.dart';
import '../../../reminders/presentation/cubit/reminders_state.dart';
import '../../../reminders/presentation/screens/reminder_form_screen.dart';
import '../../../notifications/data/services/local_notification_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<RemindersCubit>().load();
  }

  Future<void> edit([Reminder? existing]) async {
    final cubit = context.read<RemindersCubit>();
    final result = await Navigator.of(context).push<Reminder>(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => sl<ReminderFormCubit>(param1: existing),
          child: const ReminderFormScreen(),
        ),
      ),
    );
    if (result != null && mounted) {
      final saved = await cubit.save(result);
      if (saved && existing == null) {
        try {
          await sl<LocalNotificationService>().requestPermission();
          await cubit.load();
        } catch (_) {
          // The reminder stays saved; the next resume retries readiness.
        }
      }
    }
  }

  Future<void> remove(Reminder reminder) async {
    final cubit = context.read<RemindersCubit>();
    if (!await cubit.delete(reminder.id) || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.text.reminderDeleted),
        action: SnackBarAction(
          label: context.text.undo,
          onPressed: () => cubit.save(reminder),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.text;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<RemindersCubit>();

    final header = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md + 4,
        8,
        AppSpacing.md,
        24,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.reminders,
              style: text.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Tooltip(
            message: l.settings,
            child: GlassSurface(
              radius: 22,
              onTap: () => Navigator.pushNamed(context, '/settings'),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.settings_outlined, color: scheme.onSurface),
              ),
            ),
          ),
        ],
      ),
    );

    return BlocConsumer<RemindersCubit, RemindersState>(
      listener: (context, state) {
        if (state.persistenceError != null || state.schedulingError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.persistenceError != null
                    ? l.error_message
                    : l.schedulingWarning,
              ),
            ),
          );
        }
      },
      builder: (context, state) => Scaffold(
        body: GlassBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                header,
                Expanded(
                  child: state.isLoading && state.items.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : state.persistenceError != null && state.items.isEmpty
                      ? Center(
                          child: TextButton(
                            onPressed: cubit.load,
                            child: Text(l.retry),
                          ),
                        )
                      : state.items.isEmpty
                      ? Center(child: Text(l.noReminders))
                      : RefreshIndicator(
                          onRefresh: () async {
                            await cubit.load();
                          },
                          child: ListView.builder(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              0,
                              AppSpacing.md,
                              96,
                            ),
                            itemCount: state.items.length,
                            itemBuilder: (context, index) {
                              final reminder = state.items[index];
                              final next = sl<NextOccurrenceCalculator>()
                                  .next(reminder, DateTime.now())
                                  ?.toLocal();
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: GlassSurface(
                                  onTap: () => edit(reminder),
                                  child: ListTile(
                                    title: Text(reminder.title),
                                    subtitle: Text(
                                      [
                                        if (reminder.message.isNotEmpty)
                                          reminder.message,
                                        if (next == null)
                                          l.noUpcoming
                                        else
                                          '${MaterialLocalizations.of(context).formatMediumDate(next)} · ${TimeOfDay.fromDateTime(next).format(context)}',
                                      ].join('\n'),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Switch(
                                          value: reminder.enabled,
                                          onChanged: (value) => cubit
                                              .setEnabled(reminder.id, value),
                                        ),
                                        IconButton(
                                          tooltip: l.deleteReminder,
                                          onPressed: () => remove(reminder),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const Key('add_reminder'),
          onPressed: () => edit(),
          icon: const Icon(Icons.add),
          label: Text(l.addReminder),
        ),
      ),
    );
  }
}
