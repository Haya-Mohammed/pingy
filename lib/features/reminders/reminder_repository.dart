import 'dart:convert';

import 'package:remindme_app/core/services/storage/storage_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/domain/entities/local_notification.dart';
import '../notifications/domain/repositories/local_notification_repository.dart';
import 'reminder.dart';

class ReminderRepository {
  ReminderRepository(this._preferences, this._notifications);

  static const storageKey = StorageKeys.legacyReminders;
  final SharedPreferences _preferences;
  final LocalNotificationRepository _notifications;

  List<Reminder> load() {
    final raw = _preferences.getString(storageKey);
    if (raw == null) return [];
    final data = jsonDecode(raw) as List<dynamic>;
    final reminders = data.map((item) => Reminder.fromJson(item as Map<String, dynamic>)).toList();
    reminders.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return reminders;
  }

  Future<bool> save(Reminder reminder) async {
    if (reminder.title.trim().isEmpty) {
      throw ArgumentError('A title is required.');
    }
    if (!reminder.dueAt.isAfter(DateTime.now())) {
      throw ArgumentError('The reminder time must be in the future.');
    }

    final granted = await _notifications.requestPermission();
    if (granted) {
      await _notifications.scheduleNotification(
        LocalNotification(
          id: reminder.id,
          title: reminder.title,
          body: reminder.notes.isEmpty ? reminder.title : reminder.notes,
          scheduledDate: reminder.dueAt,
          payload: {'type': 'reminder', 'entityId': reminder.id.toString()},
        ),
      );
    } else {
      await _notifications.cancelNotification(reminder.id);
    }

    final reminders = load()..removeWhere((item) => item.id == reminder.id);
    reminders.add(reminder);
    reminders.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final saved = await _preferences.setString(
      storageKey,
      jsonEncode(reminders.map((item) => item.toJson()).toList()),
    );
    if (!saved) throw StateError('The reminder could not be saved.');
    return granted;
  }

  Future<void> delete(int id) async {
    await _notifications.cancelNotification(id);
    final reminders = load()..removeWhere((item) => item.id == id);
    final saved = await _preferences.setString(
      storageKey,
      jsonEncode(reminders.map((item) => item.toJson()).toList()),
    );
    if (!saved) throw StateError('The reminder could not be deleted.');
  }
}
