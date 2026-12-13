import 'package:flutter/services.dart';

import '../../../reminders/data/models/reminder_model.dart';
import '../../../reminders/domain/entities/reminder.dart';
import '../../../reminders/domain/entities/reminder_sound.dart';
import '../../../settings/domain/entities/app_reminder_settings.dart';

class NotificationReadiness {
  const NotificationReadiness({
    required this.notificationsAllowed,
    required this.exactAlarmsAllowed,
    required this.channelBlocked,
    required this.delivery,
  });

  final bool notificationsAllowed;
  final bool exactAlarmsAllowed;
  final bool channelBlocked;
  final String delivery;
}

class AndroidAlarmBridge {
  static const _channel = MethodChannel('remindme/reminder_scheduler');
  const AndroidAlarmBridge();

  Future<NotificationReadiness> getReadiness() async {
    final value = await _channel.invokeMapMethod<String, Object?>(
      'getReadiness',
    );
    if (value == null) throw StateError('Missing Android readiness');
    return NotificationReadiness(
      notificationsAllowed: value['notificationsAllowed'] == true,
      exactAlarmsAllowed: value['exactAlarmsAllowed'] == true,
      channelBlocked: value['channelBlocked'] == true,
      delivery: value['delivery'] as String,
    );
  }

  Future<bool> openExactAlarmSettings() async =>
      await _channel.invokeMethod<bool>('openExactAlarmSettings') ?? false;

  Future<bool> openNotificationSettings() async =>
      await _channel.invokeMethod<bool>('openNotificationSettings') ?? false;

  Future<int> snapshotRevision() async =>
      (await _channel.invokeMethod<int>('snapshotRevision'))!;
  Future<String> reconcileAlarms() async =>
      (await _channel.invokeMethod<String>('reconcileAlarms'))!;

  Future<int> replaceSnapshot({
    required int revision,
    required Iterable<Reminder> reminders,
    required AppReminderSettings settings,
  }) async {
    final accepted = await _channel.invokeMethod<int>('replaceSnapshot', {
      'schemaVersion': 1,
      'revision': revision,
      'reminders': [
        for (final reminder in reminders)
          ReminderModel.fromDomain(reminder).toJson(),
      ],
      'defaultSound': switch (settings.defaultSound) {
        DefaultSound() => {'type': 'default'},
        DeviceUriSound(:final uri) => {'type': 'deviceUri', 'uri': uri},
        PickedDocumentSound(:final uri, :final displayName) => {
          'type': 'pickedDocument',
          'uri': uri,
          'displayName': ?displayName,
        },
      },
      'snoozeMinutes': settings.snoozeMinutes,
      'showOnLockScreen': settings.showOnLockScreen,
    });
    if (accepted != revision) {
      throw StateError(
        'Android did not acknowledge snapshot revision $revision',
      );
    }
    return revision;
  }

  /// Acknowledge only events whose effects have already been persisted in Hive.
  Future<List<Map<String, Object?>>> drainDeliveryJournal({
    List<String> acknowledgedEventIds = const [],
  }) async {
    final entries = await _channel.invokeListMethod<Map>(
      'drainDeliveryJournal',
      {'acknowledgedEventIds': acknowledgedEventIds},
    );
    if (entries == null) throw StateError('Missing Android delivery journal');
    return [for (final entry in entries) Map<String, Object?>.from(entry)];
  }
}
