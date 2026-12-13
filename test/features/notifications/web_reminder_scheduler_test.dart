import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/notifications/data/services/web_reminder_scheduler.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/settings/domain/entities/app_reminder_settings.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class FakeBridge implements WebReminderBridge {
  bool allowed = true;
  final shown = <int>[];
  @override
  Future<bool> permissionGranted() async => allowed;
  @override
  Future<void> show(Reminder reminder) async => shown.add(reminder.id);
  @override
  String? timeZone() => null;
}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
  });
  test(
    'replaces the nearest timer and skips elapsed alerts on reopen',
    () async {
      var now = DateTime.utc(2026, 11, 29, 8);
      final bridge = FakeBridge();
      void Function()? fire;
      final scheduler = WebReminderScheduler(
        bridge: bridge,
        now: () => now,
        arm: (delay, callback) {
          fire = callback;
          return Timer(const Duration(days: 1), () {});
        },
      );
      final first = Reminder(
        id: 1,
        title: 'One',
        schedule: OneTimeSchedule(DateTime.utc(2026, 11, 29), minute: 540),
      );
      final later = Reminder(
        id: 2,
        title: 'Two',
        schedule: OneTimeSchedule(DateTime.utc(2026, 11, 29), minute: 600),
      );
      await scheduler.reconcile([first, later], const AppReminderSettings());
      now = DateTime.utc(2026, 11, 29, 9);
      fire!();
      await Future<void>.delayed(Duration.zero);
      expect(bridge.shown, [1]);
      now = DateTime.utc(2026, 11, 29, 11);
      await scheduler.reconcile([first, later], const AppReminderSettings());
      expect(bridge.shown, [1]);
      await scheduler.dispose();
    },
  );

  test('denied permission blocks but does not change reminders', () async {
    final bridge = FakeBridge()..allowed = false;
    final scheduler = WebReminderScheduler(bridge: bridge);
    final reminder = Reminder(
      id: 3,
      title: 'Saved',
      schedule: OneTimeSchedule(DateTime.utc(2099, 1, 1), minute: 540),
    );
    final status = await scheduler.reconcile([
      reminder,
    ], const AppReminderSettings());
    expect(status.name, 'blocked');
    expect(reminder.enabled, isTrue);
    await scheduler.dispose();
  });

  test('shows every reminder due at the same time', () async {
    var now = DateTime.utc(2026, 11, 29, 8);
    final bridge = FakeBridge();
    void Function()? fire;
    final scheduler = WebReminderScheduler(
      bridge: bridge,
      now: () => now,
      arm: (delay, callback) {
        fire = callback;
        return Timer(const Duration(days: 1), () {});
      },
    );
    final first = Reminder(
      id: 10,
      title: 'First',
      schedule: OneTimeSchedule(DateTime.utc(2026, 11, 29), minute: 540),
    );
    final second = Reminder(
      id: 11,
      title: 'Second',
      schedule: OneTimeSchedule(DateTime.utc(2026, 11, 29), minute: 540),
    );
    await scheduler.reconcile([first, second], const AppReminderSettings());
    now = DateTime.utc(2026, 11, 29, 9);
    fire!();
    await Future<void>.delayed(Duration.zero);
    expect(bridge.shown, [10, 11]);
    await scheduler.dispose();
  });

  test('far future reminder uses bounded timers', () async {
    Duration? armedFor;
    final scheduler = WebReminderScheduler(
      bridge: FakeBridge(),
      now: () => DateTime.utc(2026, 11, 29),
      arm: (delay, callback) {
        armedFor = delay;
        return Timer(const Duration(days: 1), () {});
      },
    );
    final reminder = Reminder(
      id: 4,
      title: 'Future',
      schedule: OneTimeSchedule(DateTime.utc(2099, 1, 1), minute: 540),
    );
    await scheduler.reconcile([reminder], const AppReminderSettings());
    expect(armedFor, const Duration(hours: 1));
    await scheduler.dispose();
  });

  test('edited reminder cannot fire an obsolete timer callback', () async {
    final bridge = FakeBridge();
    var now = DateTime.utc(2026, 11, 29, 8);
    final callbacks = <void Function()>[];
    final scheduler = WebReminderScheduler(
      bridge: bridge,
      now: () => now,
      arm: (delay, callback) {
        callbacks.add(callback);
        return Timer(const Duration(days: 1), () {});
      },
    );
    final reminder = Reminder(
      id: 5,
      title: 'Old title',
      schedule: OneTimeSchedule(DateTime.utc(2026, 11, 29), minute: 540),
    );
    await scheduler.reconcile([reminder], const AppReminderSettings());
    await scheduler.reconcile([], const AppReminderSettings());
    now = DateTime.utc(2026, 11, 29, 9);
    callbacks.single();
    await Future<void>.delayed(Duration.zero);
    expect(bridge.shown, isEmpty);
    await scheduler.dispose();
  });
}
