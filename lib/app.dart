import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/config/locale/cubit/locale_cubit.dart';
import 'package:remindme_app/core/config/locale/cubit/locale_state.dart';
import 'package:remindme_app/core/config/locale/generated/app_localizations.dart';
import 'package:remindme_app/core/config/routes/router.dart';
import 'package:remindme_app/core/config/routes/routes.dart';
import 'package:remindme_app/core/config/theme/cubit/theme_cubit.dart';
import 'package:remindme_app/core/config/theme/theme.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/features/settings/domain/entities/app_reminder_settings.dart';
import 'package:remindme_app/features/settings/presentation/cubit/settings_cubit.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
        BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
        BlocProvider<SettingsCubit>.value(value: sl<SettingsCubit>()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, LocaleState>(
            builder: (context, localeState) {
              return BlocBuilder<SettingsCubit, AppReminderSettings>(
                builder: (context, settings) => MaterialApp(
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(alwaysUse24HourFormat: settings.use24HourFormat),
                    child: child!,
                  ),
                  onGenerateTitle: (context) => context.text.app_name,
                  debugShowCheckedModeBanner: false,

                  /// Theme
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: themeMode,

                  /// Localization
                  locale: localeState.locale,
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: AppLocalizations.localizationsDelegates,

                  /// Routes
                  initialRoute: AppRoutes.home,
                  onGenerateRoute: AppRouter.onGenerateRoute,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
