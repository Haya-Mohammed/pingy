import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../reminders/domain/entities/reminder_sound.dart';
import '../../../reminders/domain/entities/reminder_weekdays.dart';
import '../../domain/entities/app_reminder_settings.dart';

/// Holds the saved reminder settings. Every change is persisted first, then
/// [reschedule] runs so Android receives the new values.
class SettingsCubit extends Cubit<AppReminderSettings> {
  SettingsCubit(this._prefs, {this.reschedule}) : super(_read(_prefs));

  static const snoozeOptions = [5, 10, 15, 30];
  static const _snoozeKey = 'settings_snooze_minutes';
  static const _soundKey = 'settings_default_sound';
  static const _workdaysKey = 'settings_workdays';
  static const _firstDayKey = 'settings_first_day_of_week';
  static const _timeFormatKey = 'settings_24_hour_format';
  static const _lockScreenKey = 'settings_show_on_lock_screen';

  final SharedPreferences _prefs;
  final Future<void> Function()? reschedule;

  Future<void> setSnoozeMinutes(int minutes) async {
    if (!snoozeOptions.contains(minutes) || minutes == state.snoozeMinutes) {
      return;
    }
    if (!await _prefs.setInt(_snoozeKey, minutes)) return;
    emit(state.copyWith(snoozeMinutes: minutes));
    await reschedule?.call();
  }

  /// Ready for a sound picker; not used by the UI yet.
  Future<void> setDefaultSound(ReminderSound sound) async {
    if (!await _prefs.setString(_soundKey, _encodeSound(sound))) return;
    emit(state.copyWith(defaultSound: sound));
    await reschedule?.call();
  }

  Future<void> setWorkdays(Set<int> days) async {
    if (days.isEmpty || days.any((day) => day < 1 || day > 7)) return;
    if (ReminderWeekdays.sameDays(days, state.workdays)) return;
    if (!await _prefs.setStringList(_workdaysKey, [
      for (final day in days) '$day',
    ])) {
      return;
    }
    emit(state.copyWith(workdays: Set.unmodifiable(days)));
  }

  Future<void> setFirstDayOfWeek(int day) async {
    if (day < 1 || day > 7 || day == state.firstDayOfWeek) return;
    if (!await _prefs.setInt(_firstDayKey, day)) return;
    emit(state.copyWith(firstDayOfWeek: day));
  }

  Future<void> setUse24HourFormat(bool value) async {
    if (value == state.use24HourFormat) return;
    if (!await _prefs.setBool(_timeFormatKey, value)) return;
    emit(state.copyWith(use24HourFormat: value));
  }

  Future<void> setShowOnLockScreen(bool value) async {
    if (value == state.showOnLockScreen) return;
    if (!await _prefs.setBool(_lockScreenKey, value)) return;
    emit(state.copyWith(showOnLockScreen: value));
    await reschedule?.call();
  }

  static AppReminderSettings _read(SharedPreferences prefs) {
    final snooze = prefs.getInt(_snoozeKey);
    final savedDays = prefs
        .getStringList(_workdaysKey)
        ?.map(int.tryParse)
        .toSet();
    final workdays =
        savedDays != null &&
            savedDays.isNotEmpty &&
            savedDays.every((day) => day != null && day >= 1 && day <= 7)
        ? savedDays.cast<int>()
        : ReminderWeekdays.workWeek;
    final firstDay = prefs.getInt(_firstDayKey);
    return AppReminderSettings(
      defaultSound: _decodeSound(prefs.getString(_soundKey)),
      snoozeMinutes: snoozeOptions.contains(snooze) ? snooze! : 10,
      workdays: Set.unmodifiable(workdays),
      firstDayOfWeek: firstDay != null && firstDay >= 1 && firstDay <= 7
          ? firstDay
          : 1,
      use24HourFormat: prefs.getBool(_timeFormatKey) ?? false,
      showOnLockScreen: prefs.getBool(_lockScreenKey) ?? true,
    );
  }

  static String _encodeSound(ReminderSound sound) => jsonEncode(switch (sound) {
    DefaultSound() => {'type': 'default'},
    DeviceUriSound(:final uri) => {'type': 'deviceUri', 'uri': uri},
    PickedDocumentSound(:final uri, :final displayName) => {
      'type': 'pickedDocument',
      'uri': uri,
      'displayName': ?displayName,
    },
  });

  static ReminderSound _decodeSound(String? raw) {
    if (raw == null) return const DefaultSound();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return switch (map['type']) {
        'deviceUri' => DeviceUriSound(map['uri'] as String),
        'pickedDocument' => PickedDocumentSound(
          map['uri'] as String,
          displayName: map['displayName'] as String?,
        ),
        _ => const DefaultSound(),
      };
    } catch (_) {
      return const DefaultSound();
    }
  }
}
