import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:remindme_app/features/reminders/data/models/reminder_model.dart';
import 'package:remindme_app/features/reminders/data/datasources/reminders_local_data_source.dart';
import 'package:remindme_app/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_schedule.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_sound.dart';

void main() {
  test('round trips reminders through JSON and a reopened Hive box', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    Hive.init(dir.path);
    Hive.registerAdapter(ReminderModelAdapter());
    var box = await Hive.openBox<ReminderModel>('reminders');
    var repo = ReminderRepositoryImpl(HiveReminderLocalDataSource(box));
    final schedules = [
      OneTimeSchedule(DateTime(2028), minute: 60),
      FixedTimeSchedule(minute: 90, weekdays: {2, 3}),
      IntervalSchedule(
        startMinute: 1200,
        endMinute: 120,
        intervalMinutes: 30,
        weekdays: {7},
        startDate: DateTime(2026),
        endDate: DateTime(2027),
      ),
    ];
    final sounds = [
      const DefaultSound(),
      const DeviceUriSound('uri'),
      const PickedDocumentSound('content://doc'),
    ];
    for (var i = 0; i < 3; i++) {
      final reminder = Reminder(
        id: i,
        title: ' Title ',
        message: ' body ',
        iconKey: 'bell',
        enabled: false,
        oneTimeStatus: OneTimeStatus.fired,
        schedule: schedules[i],
        sound: sounds[i],
        vibrate: false,
      );
      final model = ReminderModel.fromDomain(reminder);
      final decoded = ReminderModel.fromJson(
        jsonDecode(jsonEncode(model.toJson())),
      );
      expect(
        ReminderModel.fromDomain(decoded.toDomain()).toJson(),
        model.toJson(),
      );
      await repo.save(reminder);
    }
    await box.close();
    box = await Hive.openBox<ReminderModel>('reminders');
    repo = ReminderRepositoryImpl(HiveReminderLocalDataSource(box));
    final rows = await repo.getAll();
    expect(rows.map((r) => r.id), unorderedEquals([0, 1, 2]));
    final last = rows.singleWhere((r) => r.id == 2);
    expect(last.message, ' body ');
    expect((last.sound as PickedDocumentSound).uri, 'content://doc');
    expect((last.schedule as IntervalSchedule).endDate, DateTime.utc(2027));
    await repo.save(last);
    await repo.delete(1);
    expect((await repo.getAll()).map((r) => r.id), unorderedEquals([0, 2]));
  });
}
