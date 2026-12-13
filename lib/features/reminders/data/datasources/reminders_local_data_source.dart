import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:remindme_app/core/services/storage/storage_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_schedule.dart';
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
  const marker = StorageKeys.remindersMigrationComplete;
  const legacyOrigin = 'importedFromRemindersV1';
  await preferences.reload();
  if (preferences.getBool(marker) == true) return;
  final raw = preferences.getString(StorageKeys.legacyReminders);
  final rows = raw == null ? <dynamic>[] : jsonDecode(raw) as List;
  final expectedIds = <int>{};
  for (final row in rows) {
    final old = row as Map<String, dynamic>;
    final id = old['id'] as int;
    if (!expectedIds.add(id)) {
      throw FormatException('Duplicate legacy reminder ID', id);
    }
    final due = DateTime.parse(old['dueAt'] as String).toLocal();
    final active = due.isAfter(now);
    final imported = ReminderModel.fromDomain(
      Reminder(
        id: id,
        title: old['title'] as String,
        message: old['notes'] as String,
        enabled: active,
        oneTimeStatus: active ? OneTimeStatus.scheduled : OneTimeStatus.missed,
        schedule: OneTimeSchedule(due, minute: due.hour * 60 + due.minute),
      ),
    );
    // Write ownership with the record so an interruption cannot split the two.
    await source.put(
      ReminderModel.fromJson({...imported.toJson(), legacyOrigin: true}),
    );
  }
  for (final record in await source.loadAll()) {
    final fields = record.toJson();
    final id = fields['id'] as int;
    if (fields[legacyOrigin] == true && !expectedIds.contains(id)) {
      await source.delete(id);
    }
  }
  final migratedIds = (await source.loadAll())
      .where((row) => row.toJson()[legacyOrigin] == true)
      .map((row) => row.id)
      .toList();
  if (migratedIds.length != rows.length ||
      !migratedIds.toSet().containsAll(expectedIds)) {
    throw StateError('Legacy reminder IDs failed verification.');
  }
  if (!await preferences.setBool(marker, true)) {
    throw StateError('Could not mark reminder migration complete.');
  }
}
