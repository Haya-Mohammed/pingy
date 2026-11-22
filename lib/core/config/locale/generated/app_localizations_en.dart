// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get app_name => 'Remind Me';

  @override
  String get settings => 'Settings';

  @override
  String get retry => 'Retry';

  @override
  String get error_message => 'Something went wrong. Please try again.';

  @override
  String get loading => 'Loading...';

  @override
  String get pageNotFound => 'Page not found';

  @override
  String minLength(int count) {
    return 'Must be at least $count characters.';
  }

  @override
  String get firstNameRequired => 'First name is required.';

  @override
  String get firstNameMinLength => 'First name must be at least 2 characters.';
}
