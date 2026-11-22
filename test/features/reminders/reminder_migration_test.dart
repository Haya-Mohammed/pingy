import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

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

class FailingMarkerStore extends InMemorySharedPreferencesStore {
  FailingMarkerStore() : super.empty();
  bool failNextMarker = true;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (key == 'flutter.reminders_schema_v2_complete' && failNextMarker) {
      failNextMarker = false;
      return false;
    }
    return super.setValue(valueType, key, value);
  }
}

String legacyRows(List<int> ids) => jsonEncode([
  for (final id in ids)
    {
      'id': id,
      'title': 'Reminder $id',
      'notes': '',
      'dueAt': '2028-01-01T12:00:00',
    },
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'failed marker write is retried before deletion survives restart',
    () async {
      SharedPreferences.resetStatic();
      final previousStore = SharedPreferencesStorePlatform.instance;
      SharedPreferencesStorePlatform.instance = FailingMarkerStore();
      addTearDown(() {
        SharedPreferencesStorePlatform.instance = previousStore;
        SharedPreferences.resetStatic();
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('reminders_v1', legacyRows([1]));
      final source = MemorySource()..interrupt = false;
      ReminderRepositoryImpl repository(SharedPreferences p) =>
          ReminderRepositoryImpl(
            source,
            migrate: () => migrateLegacyReminders(p, source, DateTime(2027)),
          );
      final repo = repository(prefs);
      await expectLater(repo.getAll(), throwsStateError);
      await repo.delete(1);
      SharedPreferences.resetStatic();
      final restarted = repository(await SharedPreferences.getInstance());
      expect(await restarted.getAll(), isEmpty);
    },
  );

  test('retry removes deleted legacy rows and preserves unrelated destination rows', () async {
    SharedPreferences.setMockInitialValues({
      'reminders_v1': legacyRows([1, 2]),
    });
    final prefs = await SharedPreferences.getInstance();
    final source = MemorySource();
    Future<void> run() => migrateLegacyReminders(prefs, source, DateTime(2027));
    await expectLater(run(), throwsStateError);
    expect(source.rows.keys, [1]);
    source.interrupt = false;
    await source.put(
      ReminderModel.fromDomain(
        Reminder(
          id: 8,
          title: 'Local',
          schedule: OneTimeSchedule(DateTime(2028), minute: 0),
        ),
      ),
    );
    await prefs.setString('reminders_v1', legacyRows([2]));
    await run();
    expect(source.rows.keys, unorderedEquals([2, 8]));
  });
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
