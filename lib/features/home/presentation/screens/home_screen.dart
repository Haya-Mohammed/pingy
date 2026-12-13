import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/config/theme/spacing.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/core/widgets/glass_backdrop.dart';
import 'package:remindme_app/core/widgets/glass_surface.dart';
import 'package:remindme_app/core/widgets/app_empty_view.dart';

import '../../../reminders/domain/entities/reminder.dart';
import '../../../reminders/domain/services/next_occurrence_calculator.dart';
import '../../../reminders/presentation/cubit/reminder_form_cubit.dart';
import '../../../reminders/presentation/cubit/reminders_cubit.dart';
import '../../../reminders/presentation/cubit/reminders_state.dart';
import '../../../reminders/presentation/screens/reminder_form_screen.dart';
import '../../../notifications/data/services/local_notification_service.dart';
import '../../../notifications/data/services/android_alarm_bridge.dart';
import '../../../notifications/domain/entities/schedule_status.dart';
import '../../../../core/services/clock.dart';
import '../home_reminder_order.dart';
import '../widgets/reminder_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool get needsExactAlarmAccess =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.text.deleteReminder),
        content: Text(reminder.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.text.deleteReminder),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final cubit = context.read<RemindersCubit>();
    if (!await cubit.delete(reminder.id) || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.text.reminderDeleted),
        duration: const Duration(seconds: 6),
        persist: false,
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

    final header = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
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
                    child: Icon(
                      Icons.settings_outlined,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return BlocConsumer<RemindersCubit, RemindersState>(
      listener: (context, state) {
        if (state.persistenceError != null ||
            (state.schedulingError != null &&
                !(needsExactAlarmAccess &&
                    state.schedulingError == ScheduleStatus.approximate))) {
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
      builder: (context, state) {
        final exactAlarmWarning =
            needsExactAlarmAccess &&
            state.schedulingError == ScheduleStatus.approximate;
        final ordered = orderReminders(
          state.items,
          sl<NextOccurrenceCalculator>(),
          sl<Clock>().now(),
        );
        return Scaffold(
          body: GlassBackdrop(
            child: SafeArea(
              child: Column(
                children: [
                  header,
                  if (state.schedulingError != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  exactAlarmWarning
                                      ? l.alarmsLate
                                      : l.schedulingWarning,
                                ),
                              ),
                            ],
                          ),
                          if (exactAlarmWarning) ...[
                            const SizedBox(height: 8),
                            Text(l.allowExactAlarmsInSystemSettings),
                          ],
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              onPressed: exactAlarmWarning
                                  ? () => const AndroidAlarmBridge()
                                        .openExactAlarmSettings()
                                  : () => Navigator.pushNamed(
                                      context,
                                      '/settings',
                                    ),
                              child: Text(
                                exactAlarmWarning
                                    ? l.openExactAlarmSettings
                                    : l.settings,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
                        ? AppEmptyView(
                            icon: Icons.notifications_active_outlined,
                            title: l.noReminders,
                            subtitle: l.firstReminderHint,
                            action: FilledButton.icon(
                              key: const Key('add_first_reminder'),
                              onPressed: () => edit(),
                              icon: const Icon(Icons.add),
                              label: Text(l.addReminder),
                            ),
                          )
                        : Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 720),
                              child: RefreshIndicator(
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
                                  itemCount: ordered.length,
                                  itemBuilder: (context, index) {
                                    final reminder = ordered[index];
                                    final next = sl<NextOccurrenceCalculator>()
                                        .next(reminder, DateTime.now())
                                        ?.toLocal();
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: ReminderCard(
                                        reminder: reminder,
                                        next: next,
                                        onOpen: () => edit(reminder),
                                        onEnabledChanged: (value) => cubit
                                            .setEnabled(reminder.id, value),
                                        onDelete: () => remove(reminder),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          floatingActionButton: state.items.isEmpty
              ? null
              : FloatingActionButton.extended(
                  key: const Key('add_reminder'),
                  onPressed: () => edit(),
                  icon: const Icon(Icons.add),
                  label: Text(l.addReminder),
                ),
        );
      },
    );
  }
}
