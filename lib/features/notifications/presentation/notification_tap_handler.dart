import 'dart:async';

import 'package:remindme_app/features/notifications/data/models/notification_payload.dart';
import 'package:remindme_app/features/notifications/data/services/local_notification_service.dart';

class NotificationTapHandler {
  final LocalNotificationService service;

  NotificationTapHandler(this.service);

  StreamSubscription<String?>? _subscription;

  Future<void> initialize({
    required void Function(NotificationPayload payload) onTap,
  }) async {
    // Listen first so no new tap events are missed.
    _subscription = service.onNotificationTap.listen((value) {
      onTap(NotificationPayload.decode(value));
    });

    // Then handle the notification that launched the app.
    final initialPayload = await service.getInitialLaunchPayload();

    if (initialPayload != null) {
      onTap(NotificationPayload.decode(initialPayload));
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }
}
