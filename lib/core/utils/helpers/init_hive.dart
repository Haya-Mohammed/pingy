import 'package:hive_flutter/hive_flutter.dart';

import '../../../features/reminders/data/models/reminder_model.dart';

Future<Box<ReminderModel>> initHive() async {
  await Hive.initFlutter();
  final adapter = ReminderModelAdapter();
  if (!Hive.isAdapterRegistered(adapter.typeId)) Hive.registerAdapter(adapter);
  return Hive.openBox<ReminderModel>('reminders');
}
