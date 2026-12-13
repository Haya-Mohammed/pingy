import 'package:flutter/material.dart';
import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/config/theme/spacing.dart';
import 'package:remindme_app/core/widgets/glass_surface.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';

class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.next,
    required this.onOpen,
    required this.onEnabledChanged,
    required this.onDelete,
  });

  final Reminder reminder;
  final DateTime? next;
  final VoidCallback onOpen;
  final ValueChanged<bool> onEnabledChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final icon = switch (reminder.iconKey) {
      'work' => Icons.work_outline_rounded,
      'health' => Icons.favorite_outline_rounded,
      'exercise' => Icons.directions_run_rounded,
      _ => Icons.notifications_none_rounded,
    };
    final nextLabel = next == null
        ? context.text.noUpcoming
        : '${MaterialLocalizations.of(context).formatMediumDate(next!)} · ${TimeOfDay.fromDateTime(next!).format(context)}';

    return GlassSurface(
      onTap: onOpen,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: Text(
                  reminder.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Switch(
                value: reminder.enabled,
                onChanged: onEnabledChanged,
              ),
            ],
          ),
          if (reminder.message.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              reminder.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  reminder.enabled ? nextLabel : context.text.inactive,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: scheme.onSurface),
                ),
              ),
              IconButton(
                tooltip: context.text.deleteReminder,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
