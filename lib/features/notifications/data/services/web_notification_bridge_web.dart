import 'dart:js_interop';

import '../../../reminders/domain/entities/reminder.dart';
import 'web_reminder_scheduler.dart';

@JS('reminderNotifications.permissionGranted')
external JSBoolean _permissionGranted();

@JS('reminderNotifications.timeZone')
external JSString _timeZone();

@JS('reminderNotifications.requestPermission')
external JSPromise<JSBoolean> _requestPermission();

@JS('reminderNotifications.show')
external JSPromise<JSBoolean> _show(JSNumber id, JSString title, JSString body);

class BrowserNotificationBridge implements WebReminderBridge {
  const BrowserNotificationBridge();

  @override
  Future<bool> permissionGranted() async => _permissionGranted().toDart;

  Future<bool> requestPermission() async =>
      (await _requestPermission().toDart).toDart;

  @override
  String timeZone() => _timeZone().toDart;

  @override
  Future<void> show(Reminder reminder) async {
    final shown = await _show(
      reminder.id.toJS,
      reminder.title.toJS,
      reminder.message.toJS,
    ).toDart;
    if (!shown.toDart) throw StateError('Browser notification was not shown');
  }
}
