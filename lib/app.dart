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
import 'package:flutter/foundation.dart';
import 'package:remindme_app/features/notifications/data/services/android_notification_launch.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:remindme_app/features/reminders/presentation/screens/reminder_form_screen.dart';
import 'package:remindme_app/features/reminders/domain/entities/reminder.dart';
import 'package:remindme_app/features/splash/presentation/splash_gate.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  final _launch = const AndroidNotificationLaunch();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _launch.listen(_openReminder);
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final id = await _launch.takeInitialReminder();
        if (id != null) _openReminder(id);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      sl<RemindersCubit>().load();
    }
  }

  Future<void> _openReminder(int id) async {
    final cubit = sl<RemindersCubit>();
    await cubit.load();
    if (!mounted) return;
    final reminder = cubit.state.items
        .where((item) => item.id == id)
        .firstOrNull;
    if (reminder == null) return;
    final result = await _navigator.currentState?.push<Reminder>(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => sl<ReminderFormCubit>(param1: reminder),
          child: const ReminderFormScreen(),
        ),
      ),
    );
    if (result != null) await cubit.save(result);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _launch.dispose();
    super.dispose();
  }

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
                  navigatorKey: _navigator,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(alwaysUse24HourFormat: settings.use24HourFormat),
                    child: SplashGate(child: child!),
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
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,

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
