import 'dart:convert';

import 'package:hive/hive.dart';

import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_schedule.dart';
import '../../domain/entities/reminder_sound.dart';
import '../../domain/entities/reminder_weekdays.dart';

part 'reminder_model.g.dart';

// Type 0 and field 0 belong to the v2 reminder record.
@HiveType(typeId: 0)
class ReminderModel {
  @HiveField(0)
  final String payload;
  ReminderModel(this.payload);

  factory ReminderModel.fromJson(Map<String, dynamic> json) =>
      ReminderModel(jsonEncode(json));
  Map<String, dynamic> toJson() => jsonDecode(payload) as Map<String, dynamic>;
  int get id => toJson()['id'] as int;

  factory ReminderModel.fromDomain(Reminder reminder) {
    final schedule = reminder.schedule;
    final sound = reminder.sound;
    return ReminderModel.fromJson({
      'id': reminder.id,
      'title': reminder.title,
      'message': reminder.message,
      'iconKey': reminder.iconKey,
      'enabled': reminder.enabled,
      'oneTimeStatus': reminder.oneTimeStatus.name,
      'vibrate': reminder.vibrate,
      'schedule': {
        if (schedule is RecurringSchedule) ...{
          'weekdays': schedule.weekdays.toList()..sort(),
          'startDate': schedule.startDate?.toIso8601String(),
          'endDate': schedule.endDate?.toIso8601String(),
        },
        ...switch (schedule) {
          OneTimeSchedule() => {
            'type': 'oneTime',
            'date': schedule.date.toIso8601String(),
            'minute': schedule.minute,
          },
          FixedTimeSchedule() => {
            'type': 'fixedTime',
            'minute': schedule.minute,
          },
          IntervalSchedule() => {
            'type': 'interval',
            'startMinute': schedule.startMinute,
            'endMinute': schedule.endMinute,
            'intervalMinutes': schedule.intervalMinutes,
          },
        },
      },
      'sound': switch (sound) {
        DefaultSound() => {'type': 'default'},
        DeviceUriSound() => {'type': 'deviceUri', 'uri': sound.uri},
        PickedDocumentSound() => {
          'type': 'pickedDocument',
          'uri': sound.uri,
          if (sound.displayName != null) 'displayName': sound.displayName,
        },
      },
    });
  }

  Reminder toDomain() {
    final row = toJson();
    final schedule = row['schedule'] as Map<String, dynamic>;
    final sound = row['sound'] as Map<String, dynamic>;
    Set<int> weekdays() =>
        (schedule['weekdays'] as List?)?.cast<int>().toSet() ??
        ReminderWeekdays.all;
    DateTime? date(String key) =>
        schedule[key] == null ? null : DateTime.parse(schedule[key] as String);
    return Reminder(
      id: row['id'],
      title: row['title'],
      message: row['message'],
      iconKey: row['iconKey'],
      enabled: row['enabled'],
      vibrate: row['vibrate'],
      oneTimeStatus: OneTimeStatus.values.byName(row['oneTimeStatus']),
      schedule: switch (schedule['type']) {
        'oneTime' => OneTimeSchedule(date('date')!, minute: schedule['minute']),
        'fixedTime' => FixedTimeSchedule(
          minute: schedule['minute'],
          weekdays: weekdays(),
          startDate: date('startDate'),
          endDate: date('endDate'),
        ),
        'interval' => IntervalSchedule(
          startMinute: schedule['startMinute'],
          endMinute: schedule['endMinute'],
          intervalMinutes: schedule['intervalMinutes'],
          weekdays: weekdays(),
          startDate: date('startDate'),
          endDate: date('endDate'),
        ),
        _ => throw FormatException(
          'Unknown reminder schedule',
          schedule['type'],
        ),
      },
      sound: switch (sound['type']) {
        'default' => const DefaultSound(),
        'deviceUri' => DeviceUriSound(sound['uri']),
        'pickedDocument' => PickedDocumentSound(
          sound['uri'],
          displayName: sound['displayName'] as String?,
        ),
        _ => throw FormatException('Unknown reminder sound', sound['type']),
      },
    );
  }
}
