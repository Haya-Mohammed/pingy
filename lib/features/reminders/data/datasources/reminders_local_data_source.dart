import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_schedule.dart';
import '../../reminder.dart' as legacy;
import '../models/reminder_model.dart';

abstract interface class ReminderLocalDataSource {
  Future<List<ReminderModel>> loadAll();
  Future<void> put(ReminderModel reminder);
  Future<void> delete(int id);
}

class HiveReminderLocalDataSource implements ReminderLocalDataSource {
  HiveReminderLocalDataSource(this._box);
  final Box<ReminderModel> _box;
  @override
  Future<List<ReminderModel>> loadAll() async => _box.values.toList();
  @override
  Future<void> put(ReminderModel reminder) => _box.put(reminder.id, reminder);
  @override
  Future<void> delete(int id) => _box.delete(id);
}

Future<void> migrateLegacyReminders(
  SharedPreferences preferences,
  ReminderLocalDataSource source,
  DateTime now,
) async {
  const marker = 'reminders_schema_v2_complete';
  if (preferences.getBool(marker) == true) return;
  final raw = preferences.getString('reminders_v1');
  final rows = raw == null ? <dynamic>[] : jsonDecode(raw) as List;
  final expectedIds = <int>{};
  for (final row in rows) {
    final old = legacy.Reminder.fromJson(row as Map<String, dynamic>);
    if (!expectedIds.add(old.id)) {
      throw FormatException('Duplicate legacy reminder ID', old.id);
    }
    final due = old.dueAt.toLocal();
    final active = due.isAfter(now);
    await source.put(
      ReminderModel.fromDomain(
        Reminder(
          id: old.id,
          title: old.title,
          message: old.notes,
          enabled: active,
          oneTimeStatus: active
              ? OneTimeStatus.scheduled
              : OneTimeStatus.missed,
          schedule: OneTimeSchedule(due, minute: due.hour * 60 + due.minute),
        ),
      ),
    );
  }
  final migratedIds = (await source.loadAll())
      .map((row) => row.id)
      .where(expectedIds.contains)
      .toList();
  if (migratedIds.length != rows.length ||
      !migratedIds.toSet().containsAll(expectedIds)) {
    throw StateError('Legacy reminder IDs failed verification.');
  }
  if (!await preferences.setBool(marker, true)) {
    throw StateError('Could not mark reminder migration complete.');
  }
}
