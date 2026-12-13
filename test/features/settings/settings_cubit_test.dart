import 'package:flutter_test/flutter_test.dart';
import 'package:remindme_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder_sound.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'week and clock preferences have defaults and survive a restart',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = SettingsCubit(prefs);
      expect(settings.state.workdays, {1, 2, 3, 4, 6, 7});
      expect(settings.state.firstDayOfWeek, 1);
      expect(settings.state.use24HourFormat, false);
      expect(settings.state.showOnLockScreen, true);

      await settings.setWorkdays({1, 2, 3, 4, 5});
      await settings.setFirstDayOfWeek(7);
      await settings.setUse24HourFormat(true);
      await settings.setShowOnLockScreen(false);

      final restored = SettingsCubit(prefs);
      expect(restored.state.workdays, {1, 2, 3, 4, 5});
      expect(restored.state.firstDayOfWeek, 7);
      expect(restored.state.use24HourFormat, true);
      expect(restored.state.showOnLockScreen, false);
      await settings.close();
      await restored.close();
    },
  );

  test('invalid saved weekdays fall back to defaults', () async {
    SharedPreferences.setMockInitialValues({
      'settings_workdays': <String>['0', '8'],
      'settings_first_day_of_week': 8,
    });
    final settings = SettingsCubit(await SharedPreferences.getInstance());
    expect(settings.state.workdays, {1, 2, 3, 4, 6, 7});
    expect(settings.state.firstDayOfWeek, 1);
    await settings.close();
  });

  test(
    'snooze and picked default sound persist and trigger rescheduling',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var reschedules = 0;
      final settings = SettingsCubit(
        prefs,
        reschedule: () async {
          reschedules++;
        },
      );
      expect(settings.state.snoozeMinutes, 10);
      await settings.setSnoozeMinutes(15);
      await settings.setDefaultSound(
        const PickedDocumentSound('content://audio/7', displayName: 'Bell'),
      );
      final restored = SettingsCubit(prefs);
      expect(restored.state.snoozeMinutes, 15);
      expect(
        restored.state.defaultSound,
        isA<PickedDocumentSound>()
            .having((sound) => sound.uri, 'uri', 'content://audio/7')
            .having((sound) => sound.displayName, 'displayName', 'Bell'),
      );
      expect(reschedules, 2);
      await settings.close();
      await restored.close();
    },
  );
}
