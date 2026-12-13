import 'dart:async';

import 'package:timezone/timezone.dart' as tz;

import '../../../reminders/domain/entities/reminder.dart';
import '../../../reminders/domain/services/next_occurrence_calculator.dart';
import '../../../settings/domain/entities/app_reminder_settings.dart';
import '../../domain/entities/schedule_status.dart';

abstract class WebReminderBridge {
  Future<bool> permissionGranted();
  Future<void> show(Reminder reminder);
  String? timeZone();
}

class WebReminderScheduler {
  WebReminderScheduler({
    required this.bridge,
    NextOccurrenceCalculator? calculator,
    DateTime Function()? now,
    Timer Function(Duration, void Function())? arm,
  }) : calculator = calculator ?? const NextOccurrenceCalculator(),
       now = now ?? DateTime.now,
       arm = arm ?? Timer.new;

  final WebReminderBridge bridge;
  final NextOccurrenceCalculator calculator;
  final DateTime Function() now;
  final Timer Function(Duration, void Function()) arm;

  Timer? _timer;
  List<Reminder> _reminders = const [];
  AppReminderSettings _settings = const AppReminderSettings();
  bool _disposed = false;
  int _generation = 0;

  Future<ScheduleStatus> reconcile(
    List<Reminder> reminders,
    AppReminderSettings settings,
  ) async {
    final generation = ++_generation;
    _timer?.cancel();
    _reminders = List.unmodifiable(reminders);
    _settings = settings;
    if (_disposed) return ScheduleStatus.unscheduled;
    final zone = bridge.timeZone();
    if (zone != null) {
      try {
        tz.setLocalLocation(tz.getLocation(zone));
      } catch (_) {
        return ScheduleStatus.unscheduled;
      }
    }
    if (!await bridge.permissionGranted()) return ScheduleStatus.blocked;
    if (_disposed || generation != _generation) {
      return ScheduleStatus.unscheduled;
    }
    final current = now();
    final nearest = <Reminder>[];
    DateTime? due;
    for (final reminder in reminders) {
      final next = calculator.next(reminder, current);
      if (next != null && (due == null || next.isBefore(due))) {
        nearest
          ..clear()
          ..add(reminder);
        due = next;
      } else if (next != null && next.isAtSameMomentAs(due!)) {
        nearest.add(reminder);
      }
    }
    if (nearest.isNotEmpty && due != null) {
      final selected = List<Reminder>.unmodifiable(nearest);
      final scheduledAt = due;
      final delay = due.difference(current);
      _timer = arm(
        delay > const Duration(hours: 1) ? const Duration(hours: 1) : delay,
        () async {
          if (_disposed || generation != _generation) return;
          final lateness = now().difference(scheduledAt);
          if (!lateness.isNegative && lateness <= const Duration(minutes: 5)) {
            for (final reminder in selected) {
              if (_disposed || generation != _generation) return;
              try {
                await bridge.show(reminder);
              } catch (_) {
                // Other reminders at this time should still be displayed.
              }
            }
          }
          if (!_disposed && generation == _generation) {
            await reconcile(_reminders, _settings);
          }
        },
      );
    }
    return ScheduleStatus.approximate;
  }

  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    _timer?.cancel();
  }
}
