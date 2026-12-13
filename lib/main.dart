import 'package:flutter/material.dart';
import 'package:remindme_app/app.dart';
import 'package:remindme_app/core/di/injection_container.dart' as di;
import 'package:remindme_app/startup_error_app.dart';
import 'package:flutter/foundation.dart';
import 'package:remindme_app/core/services/process_exit.dart';
import 'package:remindme_app/features/reminders/presentation/cubit/reminders_cubit.dart';

Future<void> main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();

  final backgroundRefresh =
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.windows &&
      arguments.contains('--refresh-reminders');

  try {
    await di.initDependencies();
  } catch (error, stackTrace) {
    debugPrint('Startup failed: $error\n$stackTrace');
    if (backgroundRefresh) exitProcess(1);
    runApp(StartupErrorApp(error: error));
    return;
  }

  if (backgroundRefresh) {
    final loaded = await di.sl<RemindersCubit>().load();
    exitProcess(loaded ? 0 : 1);
  }

  runApp(const MyApp());
}
