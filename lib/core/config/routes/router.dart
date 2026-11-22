import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:remindme_app/core/config/routes/routes.dart';
import 'package:remindme_app/core/di/injection_container.dart';
import 'package:remindme_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:remindme_app/features/home/presentation/screens/home_screen.dart';
import 'package:remindme_app/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../features/reminders/reminder_repository.dart';

abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      AppRoutes.home => _route(
        settings,
        BlocProvider(
          create: (_) => sl<HomeCubit>(),
          child: HomeScreen(repository: sl<ReminderRepository>()),
        ),
      ),
      // No BlocProvider needed: MyApp already provides LocaleCubit and ThemeCubit.
      AppRoutes.settings => _route(settings, const SettingsScreen()),
      _ => _route(settings, const _NotFoundPage()),
    };
  }

  static MaterialPageRoute<T> _route<T>(RouteSettings settings, Widget page) =>
      MaterialPageRoute<T>(builder: (_) => page, settings: settings);
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(context.text.pageNotFound)));
}
