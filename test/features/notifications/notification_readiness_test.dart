import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/notifications/data/services/android_alarm_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('remindme/reminder_scheduler');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('decodes blocked channel and opens notification settings', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getReadiness') {
        return {
          'notificationsAllowed': true,
          'exactAlarmsAllowed': true,
          'channelBlocked': true,
          'delivery': 'blocked',
        };
      }
      if (call.method == 'openNotificationSettings') return true;
      throw StateError(call.method);
    });
    const bridge = AndroidAlarmBridge();
    final readiness = await bridge.getReadiness();
    expect(readiness.notificationsAllowed, isTrue);
    expect(readiness.exactAlarmsAllowed, isTrue);
    expect(readiness.channelBlocked, isTrue);
    expect(readiness.delivery, 'blocked');
    expect(await bridge.openNotificationSettings(), isTrue);
  });

  test('decodes approximate timing and opens exact alarm settings', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getReadiness') {
        return {
          'notificationsAllowed': true,
          'exactAlarmsAllowed': false,
          'channelBlocked': false,
          'delivery': 'approximate',
        };
      }
      if (call.method == 'openExactAlarmSettings') return true;
      throw StateError(call.method);
    });
    const bridge = AndroidAlarmBridge();
    final readiness = await bridge.getReadiness();
    expect(readiness.delivery, 'approximate');
    expect(await bridge.openExactAlarmSettings(), isTrue);
  });
}
