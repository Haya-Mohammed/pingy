import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/config/locale/cubit/locale_cubit.dart';
import 'package:remindme_app/core/config/theme/cubit/theme_cubit.dart';
import 'package:remindme_app/core/config/theme/spacing.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/core/widgets/glass_backdrop.dart';
import 'package:remindme_app/core/widgets/glass_surface.dart';
import 'package:remindme_app/features/settings/presentation/widgets/language_row.dart';
import 'package:remindme_app/features/settings/presentation/widgets/snooze_option.dart';
import 'package:remindme_app/features/settings/presentation/widgets/status_row.dart';
import 'package:remindme_app/features/notifications/presentation/widgets/sound_picker_controls.dart';
import 'package:remindme_app/features/settings/presentation/widgets/theme_option.dart';
import 'package:remindme_app/features/settings/presentation/settings_color.dart';

import '../../../notifications/data/services/reminder_scheduler.dart';
import '../../../notifications/data/services/android_alarm_bridge.dart';
import '../../../notifications/data/services/web_notification_bridge.dart';
import '../../../reminders/presentation/cubit/reminders_cubit.dart';
import '../../../reminders/presentation/cubit/reminders_state.dart';
import '../cubit/settings_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _languageNames = {'ar': 'العربية', 'en': 'English'};

  // Alarm scheduling only exists on Android.
  static bool get _showsAlarmStatus =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.windows;

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state;
    final locale = context.watch<LocaleCubit>().state.locale;
    final settings = context.watch<SettingsCubit>().state;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final themeOptions = <(ThemeMode, IconData, String)>[
      (ThemeMode.system, Icons.brightness_auto_rounded, context.text.system),
      (ThemeMode.light, Icons.light_mode_outlined, context.text.light),
      (ThemeMode.dark, Icons.dark_mode_outlined, context.text.dark),
    ];
    final locales = LocaleCubit.supportedLocales;
    final orderedDays = [
      for (var offset = 0; offset < 7; offset++)
        (settings.firstDayOfWeek + offset - 1) % 7 + 1,
    ];
    String dayName(int day) =>
        DateFormat.EEEE(locale.toString()).format(DateTime(2024, 1, day));

    Widget sectionTitle(String title, IconData icon) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: text.titleSmall?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    Widget alarmStatus(RemindersState s) {
      final error = s.schedulingError;
      final IconData icon;
      final Color color;
      final String title;
      final String message;
      if (s.isLoading) {
        icon = Icons.sync_rounded;
        color = scheme.onSurfaceVariant;
        title = context.text.checkingAlarms;
        message = '';
      } else if (error == null) {
        icon = Icons.check_circle_outline_rounded;
        color = scheme.primary;
        title = context.text.alarmsWorking;
        message = '';
      } else if (error == ScheduleStatus.approximate) {
        icon = Icons.schedule_rounded;
        color = scheme.tertiary;
        title = context.text.alarmsLate;
        message = kIsWeb
            ? context.text.webKeepOpen
            : defaultTargetPlatform == TargetPlatform.windows
            ? context.text.windowsBackgroundRefreshUnavailable
            : context.text.allowExactAlarmsInSystemSettings;
      } else if (error == ScheduleStatus.blocked) {
        icon = Icons.notifications_off_outlined;
        color = scheme.error;
        title = context.text.alarmsBlocked;
        message = kIsWeb
            ? context.text.webNotificationsBlocked
            : context.text.allowNotificationsAndExactAlarmsInSystemSettings;
      } else {
        icon = Icons.error_outline_rounded;
        color = scheme.error;
        title = context.text.alarmsCouldNotBeScheduled;
        message = context.text.openTheAppAgainToRetry;
      }
      return Column(
        children: [
          StatusRow(icon: icon, color: color, title: title, message: message),
          if (kIsWeb && error == ScheduleStatus.blocked)
            TextButton(
              onPressed: () async {
                await const BrowserNotificationBridge().requestPermission();
                if (context.mounted) await sl<RemindersCubit>().load();
              },
              child: Text(context.text.enableNotifications),
            ),
          if (!kIsWeb &&
              defaultTargetPlatform == TargetPlatform.android &&
              (error == ScheduleStatus.approximate ||
                  error == ScheduleStatus.blocked))
            TextButton(
              onPressed: () async {
                const bridge = AndroidAlarmBridge();
                if (error == ScheduleStatus.approximate) {
                  await bridge.openExactAlarmSettings();
                } else {
                  await bridge.openNotificationSettings();
                }
              },
              child: Text(
                error == ScheduleStatus.approximate
                    ? context.text.openExactAlarmSettings
                    : context.text.openNotificationSettings,
              ),
            ),
        ],
      );
    }

    return Scaffold(
      body: GlassBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: EdgeInsets.all(AppSpacing.md),
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 4,
                      top: 8,
                      bottom: 24,
                    ),
                    child: Row(
                      children: [
                        Tooltip(
                          message: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          child: GlassSurface(
                            radius: 22,
                            onTap: () => Navigator.maybePop(context),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                Icons.arrow_back_rounded,
                                textDirection: Directionality.of(context),
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            context.text.settings,
                            style: text.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Reminders
                  sectionTitle(
                    context.text.reminders,
                    Icons.notifications_outlined,
                  ),
                  GlassSurface(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            20,
                            18,
                            20,
                            12,
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              context.text.snoozeFor,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                          child: Row(
                            children: [
                              for (
                                var i = 0;
                                i < SettingsCubit.snoozeOptions.length;
                                i++
                              ) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: SnoozeOption(
                                    minutes: SettingsCubit.snoozeOptions[i],
                                    unit: context.text.min,
                                    selected:
                                        settings.snoozeMinutes ==
                                        SettingsCubit.snoozeOptions[i],
                                    onTap: () => context
                                        .read<SettingsCubit>()
                                        .setSnoozeMinutes(
                                          SettingsCubit.snoozeOptions[i],
                                        ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (_showsAlarmStatus) ...[
                          if (!kIsWeb &&
                              defaultTargetPlatform == TargetPlatform.android)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              child: SoundPickerControls(
                                sound: settings.defaultSound,
                                defaultLabel: context.text.system,
                                onChanged: (sound) => context
                                    .read<SettingsCubit>()
                                    .setDefaultSound(sound),
                              ),
                            ),
                          Divider(
                            height: 1,
                            indent: 20,
                            endIndent: 20,
                            color: settingsColorWithOpacity(
                              scheme.onSurface,
                              0.08,
                            ),
                          ),
                          SwitchListTile(
                            title: Text(context.text.lockScreenNotifications),
                            subtitle: Text(
                              context.text.showRemindersOnLockScreen,
                            ),
                            value: settings.showOnLockScreen,
                            onChanged: (value) => context
                                .read<SettingsCubit>()
                                .setShowOnLockScreen(value),
                          ),
                          Divider(
                            height: 1,
                            indent: 20,
                            endIndent: 20,
                            color: settingsColorWithOpacity(
                              scheme.onSurface,
                              0.08,
                            ),
                          ),
                          BlocBuilder<RemindersCubit, RemindersState>(
                            bloc: sl<RemindersCubit>(),
                            builder: (context, state) => alarmStatus(state),
                          ),
                          if (kIsWeb)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(context.text.webKeepOpen),
                            ),
                        ],
                      ],
                    ),
                  ),

                  SizedBox(height: AppSpacing.lg),

                  sectionTitle(
                    context.text.week,
                    Icons.calendar_month_outlined,
                  ),
                  GlassSurface(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.text.workdays,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final day in orderedDays)
                              FilterChip(
                                label: Text(dayName(day)),
                                selected: settings.workdays.contains(day),
                                onSelected: (_) {
                                  final days = {...settings.workdays};
                                  if (!days.remove(day)) days.add(day);
                                  context.read<SettingsCubit>().setWorkdays(
                                    days,
                                  );
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          key: ValueKey(settings.firstDayOfWeek),
                          initialValue: settings.firstDayOfWeek,
                          decoration: InputDecoration(
                            labelText: context.text.firstDayOfWeek,
                          ),
                          items: [
                            for (var day = 1; day <= 7; day++)
                              DropdownMenuItem(
                                value: day,
                                child: Text(dayName(day)),
                              ),
                          ],
                          onChanged: (day) {
                            if (day != null) {
                              context.read<SettingsCubit>().setFirstDayOfWeek(
                                day,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: AppSpacing.lg),

                  sectionTitle(
                    context.text.timeFormat,
                    Icons.schedule_outlined,
                  ),
                  GlassSurface(
                    padding: const EdgeInsets.all(16),
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: false,
                          label: Text(context.text.hours12),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text(context.text.hours24),
                        ),
                      ],
                      selected: {settings.use24HourFormat},
                      onSelectionChanged: (value) => context
                          .read<SettingsCubit>()
                          .setUse24HourFormat(value.single),
                    ),
                  ),

                  SizedBox(height: AppSpacing.lg),

                  // Appearance
                  sectionTitle(context.text.appearance, Icons.palette_outlined),
                  GlassSurface(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        for (var i = 0; i < themeOptions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: ThemeOption(
                              icon: themeOptions[i].$2,
                              label: themeOptions[i].$3,
                              selected: themeMode == themeOptions[i].$1,
                              onTap: () => context.read<ThemeCubit>().setTheme(
                                themeOptions[i].$1,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  SizedBox(height: AppSpacing.lg),

                  // Language
                  sectionTitle(context.text.language, Icons.language_outlined),
                  GlassSurface(
                    child: Column(
                      children: [
                        for (var i = 0; i < locales.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 20,
                              endIndent: 20,
                              color: settingsColorWithOpacity(
                                scheme.onSurface,
                                0.08,
                              ),
                            ),
                          LanguageRow(
                            name:
                                _languageNames[locales[i].languageCode] ??
                                locales[i].languageCode,
                            selected:
                                locales[i].languageCode == locale.languageCode,
                            onTap: () => context
                                .read<LocaleCubit>()
                                .changeLocale(Locale(locales[i].languageCode)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
