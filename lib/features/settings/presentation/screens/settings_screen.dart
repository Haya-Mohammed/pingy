import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/config/locale/cubit/locale_cubit.dart';
import 'package:remindme_app/core/config/theme/cubit/theme_cubit.dart';
import 'package:remindme_app/core/config/theme/spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _languageNames = {'ar': 'العربية', 'en': 'English'};

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state;
    final locale = context.watch<LocaleCubit>().state.locale;

    return Scaffold(
      appBar: AppBar(title: Text(context.text.settings)),
      body: ListView(
        padding: EdgeInsets.all(AppSpacing.md),
        children: [
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {themeMode},
            onSelectionChanged: (s) =>
                context.read<ThemeCubit>().setTheme(s.first),
          ),
          SizedBox(height: AppSpacing.lg),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              for (final l in LocaleCubit.supportedLocales)
                ButtonSegment(
                  value: l.languageCode,
                  label: Text(_languageNames[l.languageCode] ?? l.languageCode),
                ),
            ],
            selected: {locale.languageCode},
            onSelectionChanged: (s) =>
                context.read<LocaleCubit>().changeLocale(Locale(s.first)),
          ),
        ],
      ),
    );
  }
}
