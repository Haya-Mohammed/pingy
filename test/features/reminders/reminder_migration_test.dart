import 'dart:convert';

import 'package:remindme_app/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:remindme_app/features/reminders/data/models/reminder_model.dart';
import 'package:remindme_app/features/reminders/data/datasources/reminders_local_data_source.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';

class MemorySource implements ReminderLocalDataSource {
  final rows = <int, ReminderModel>{};
  bool interrupt = true;
  @override
  Future<void> put(ReminderModel model) async {
    if (interrupt && rows.length == 1) throw StateError('Interrupted');
    rows[model.id] = model;
  }

  @override
  Future<List<ReminderModel>> loadAll() async => rows.values.toList();
  @override
  Future<void> delete(int id) async => rows.remove(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'interrupted migration preserves legacy records and resumes by ID',
    () async {
      final raw = jsonEncode([
        for (final year in [2026, 2028])
          {
            'id': year,
            'title': ' Title ',
            'notes': ' Notes ',
            'dueAt': '$year-08-03T12:31:00',
          },
      ]);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final source = MemorySource();
      Future<void> run() =>
          migrateLegacyReminders(prefs, source, DateTime(2027));
      final repo = ReminderRepositoryImpl(source, migrate: run);
      await prefs.setString('reminders_v1', raw);
      await expectLater(repo.getAll(), throwsStateError);
      expect(prefs.getBool('reminders_schema_v2_complete'), isNot(true));
      source.interrupt = false;
      await repo.getAll();
      expect(source.rows.keys, unorderedEquals([2026, 2028]));
      for (final row in source.rows.values) {
        final r = row.toDomain();
        expect(r.title, ' Title ');
        expect(r.message, ' Notes ');
        final schedule = r.schedule as OneTimeSchedule;
        expect(schedule.date, DateTime.utc(r.id, 8, 3));
        expect(schedule.minute, 751);
        expect(r.enabled, r.id == 2028);
        expect(
          r.oneTimeStatus,
          r.id == 2028 ? OneTimeStatus.scheduled : OneTimeStatus.missed,
        );
      }
      expect(prefs.getString('reminders_v1'), raw);
      expect(prefs.getBool('reminders_schema_v2_complete'), true);
      await source.delete(2028);
      await run();
      expect(source.rows.keys, [2026]);
    },
  );
}
