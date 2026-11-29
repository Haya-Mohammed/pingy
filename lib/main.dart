import 'package:flutter/material.dart';
import 'package:remindme_app/app.dart';
import 'package:remindme_app/core/di/injection_container.dart' as di;
import 'package:remindme_app/startup_error_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await di.initDependencies();
  } catch (error, stackTrace) {
    debugPrint('Startup failed: $error\n$stackTrace');
    runApp(StartupErrorApp(error: error));
    return;
  }

  runApp(const MyApp());
}

// TODO:
// Use only one: The reminders.dart and reminders_repository.dart in the reminders feature
// Or the ones in the reminders/domain folder.
