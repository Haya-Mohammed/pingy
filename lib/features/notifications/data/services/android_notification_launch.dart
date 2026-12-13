import 'package:flutter/services.dart';

class AndroidNotificationLaunch {
  const AndroidNotificationLaunch();
  static const _channel = MethodChannel('remindme/notification_launch');

  Future<int?> takeInitialReminder() =>
      _channel.invokeMethod<int>('takeInitialReminder');

  void listen(void Function(int id) onOpen) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openReminder' && call.arguments is int) {
        onOpen(call.arguments as int);
      }
    });
  }

  void dispose() => _channel.setMethodCallHandler(null);
}
