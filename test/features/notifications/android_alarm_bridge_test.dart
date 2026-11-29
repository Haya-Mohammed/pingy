import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/notifications/data/services/android_alarm_bridge.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/settings/domain/entities/app_reminder_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('remindme/reminder_scheduler');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'sends Hive rule fields and decodes native journal acknowledgements',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'replaceSnapshot') return 5;
        return [
          {'eventId': 'event', 'result': 'fired'},
        ];
      });
      final reminder = Reminder(
        id: 8,
        title: 'Walk',
        schedule: OneTimeSchedule(DateTime.utc(2026, 11, 23), minute: 540),
      );
      const bridge = AndroidAlarmBridge();
      expect(
        await bridge.replaceSnapshot(
          revision: 5,
          reminders: [reminder],
          settings: const AppReminderSettings(showOnLockScreen: false),
        ),
        5,
      );
      final args = calls.single.arguments as Map;
      expect(args['schemaVersion'], 1);
      expect(args['revision'], 5);
      expect(args['snoozeMinutes'], 10);
      expect(args['showOnLockScreen'], false);
      expect(args['defaultSound'], {'type': 'default'});
      expect(args['reminders'].single['schedule']['minute'], 540);
      expect(
        (await bridge.drainDeliveryJournal(acknowledgedEventIds: ['old']))
            .single['eventId'],
        'event',
      );
      expect(calls.last.method, 'drainDeliveryJournal');
      expect(calls.last.arguments['acknowledgedEventIds'], ['old']);
    },
  );
}
