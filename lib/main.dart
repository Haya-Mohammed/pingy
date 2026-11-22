import 'package:remindme_app/app.dart';
import 'package:remindme_app/core/di/injection_container.dart' as di;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:remindme_app/startup_error_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // TODO: report to your crash service (e.g. Crashlytics / Sentry).
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    // TODO: report to your crash service.
    return true;
  };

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
// 1. add the app icon
//  In init => AndroidInitializationSettings , make the icon is the same as in AndroidManifest.xml => android:icon="@mipmap/ic_launcher"
// If I uses the flutter_launcher_icons.
