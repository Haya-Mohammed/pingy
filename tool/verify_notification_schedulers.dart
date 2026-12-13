import 'dart:async';
import 'dart:io';

import 'package:remindme_app/features/notifications/data/services/web_reminder_scheduler.dart';
import 'package:remindme_app/features/notifications/data/services/windows_notification_gateway.dart';
import 'package:remindme_app/features/notifications/data/services/windows_reminder_scheduler.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/settings/domain/entities/app_reminder_settings.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _WebBridge implements WebReminderBridge {
  final shown = <int>[];
  @override
  Future<bool> permissionGranted() async => true;
  @override
  Future<void> show(Reminder reminder) async => shown.add(reminder.id);
  @override
  String? timeZone() => null;
}

class _WindowsGateway implements WindowsNotificationGateway {
  final pending = <int, DateTime>{};
  @override
  Future<List<int>> pendingIds() async => pending.keys.toList();
  @override
  Future<void> schedule(int id, Reminder reminder, DateTime due) async {
    pending[id] = due;
  }

  @override
  Future<void> cancel(int id) async {
    pending.remove(id);
  }
}

Future<void> main() async {
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.UTC);
  var current = DateTime.utc(2026, 11, 29, 8);
  final first = Reminder(
    id: 1,
    title: 'First',
    schedule: OneTimeSchedule(DateTime.utc(2026, 11, 29), minute: 540),
  );
  final second = Reminder(
    id: 2,
    title: 'Second',
    schedule: OneTimeSchedule(DateTime.utc(2026, 11, 29), minute: 600),
  );
  final web = _WebBridge();
  void Function()? fire;
  final webScheduler = WebReminderScheduler(
    bridge: web,
    now: () => current,
    arm: (delay, callback) {
      fire = callback;
      return Timer(const Duration(days: 1), () {});
    },
  );
  await webScheduler.reconcile([first, second], const AppReminderSettings());
  current = DateTime.utc(2026, 11, 29, 9);
  fire!();
  await Future<void>.delayed(Duration.zero);
  if (web.shown.length != 1 || web.shown.single != 1) {
    throw StateError('Web delivery did not show the first occurrence once');
  }
  current = DateTime.utc(2026, 11, 29, 11);
  await webScheduler.reconcile([first, second], const AppReminderSettings());
  if (web.shown.length != 1) throw StateError('Web replayed an elapsed alert');
  await webScheduler.dispose();

  final gateway = _WindowsGateway();
  final windows = WindowsReminderScheduler(
    gateway: gateway,
    now: () => DateTime.utc(2026, 11, 29, 8),
  );
  await windows.reconcile([first, second], const AppReminderSettings());
  if (gateway.pending.length != 2) throw StateError('Windows IDs collided');
  await windows.reconcile([first], const AppReminderSettings());
  if (gateway.pending.length != 1) {
    throw StateError('Windows stale alert survived');
  }
  stdout.writeln('Web and Windows scheduler checks passed');
}
