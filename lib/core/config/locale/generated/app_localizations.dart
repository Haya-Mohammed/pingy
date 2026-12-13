import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @app_name.
  ///
  /// In en, this message translates to:
  /// **'Pingy'**
  String get app_name;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @error_message.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get error_message;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get pageNotFound;

  /// No description provided for @minLength.
  ///
  /// In en, this message translates to:
  /// **'Must be at least {count} characters.'**
  String minLength(int count);

  /// No description provided for @firstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'First name is required.'**
  String get firstNameRequired;

  /// No description provided for @firstNameMinLength.
  ///
  /// In en, this message translates to:
  /// **'First name must be at least 2 characters.'**
  String get firstNameMinLength;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @weekdays.
  ///
  /// In en, this message translates to:
  /// **'Workdays'**
  String get weekdays;

  /// No description provided for @weekends.
  ///
  /// In en, this message translates to:
  /// **'Days off'**
  String get weekends;

  /// No description provided for @noDaysSelected.
  ///
  /// In en, this message translates to:
  /// **'Select at least one day.'**
  String get noDaysSelected;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminder;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get reminderTitle;

  /// No description provided for @reminderMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get reminderMessage;

  /// No description provided for @reminderDetails.
  ///
  /// In en, this message translates to:
  /// **'Reminder details'**
  String get reminderDetails;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @alertOptions.
  ///
  /// In en, this message translates to:
  /// **'Alert options'**
  String get alertOptions;

  /// No description provided for @oneTime.
  ///
  /// In en, this message translates to:
  /// **'One time'**
  String get oneTime;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @interval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get interval;

  /// No description provided for @saveReminder.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveReminder;

  /// No description provided for @titleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title.'**
  String get titleRequired;

  /// No description provided for @scheduleRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a schedule.'**
  String get scheduleRequired;

  /// No description provided for @oneTimeNotFuture.
  ///
  /// In en, this message translates to:
  /// **'Choose a future time.'**
  String get oneTimeNotFuture;

  /// No description provided for @repeatDays.
  ///
  /// In en, this message translates to:
  /// **'Repeat days'**
  String get repeatDays;

  /// No description provided for @intervalMinutes.
  ///
  /// In en, this message translates to:
  /// **'Interval (minutes)'**
  String get intervalMinutes;

  /// No description provided for @intervalSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggested periods'**
  String get intervalSuggestions;

  /// No description provided for @customIntervalMinutes.
  ///
  /// In en, this message translates to:
  /// **'Custom period (minutes)'**
  String get customIntervalMinutes;

  /// No description provided for @intervalRangeHint.
  ///
  /// In en, this message translates to:
  /// **'15–1440 minutes (up to 24 hours)'**
  String get intervalRangeHint;

  /// No description provided for @intervalRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a period from 15 to 1440 minutes.'**
  String get intervalRangeError;

  /// No description provided for @hourShort.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get hourShort;

  /// No description provided for @minuteShort.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get minuteShort;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get endTime;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get endDate;

  /// No description provided for @clearStartDate.
  ///
  /// In en, this message translates to:
  /// **'Clear start date'**
  String get clearStartDate;

  /// No description provided for @clearEndDate.
  ///
  /// In en, this message translates to:
  /// **'Clear end date'**
  String get clearEndDate;

  /// No description provided for @anyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get anyDate;

  /// No description provided for @clearDateRange.
  ///
  /// In en, this message translates to:
  /// **'Clear date range'**
  String get clearDateRange;

  /// No description provided for @nextAlert.
  ///
  /// In en, this message translates to:
  /// **'Next alert'**
  String get nextAlert;

  /// No description provided for @reminderIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get reminderIcon;

  /// No description provided for @iconNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get iconNone;

  /// No description provided for @iconWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get iconWork;

  /// No description provided for @iconHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get iconHealth;

  /// No description provided for @iconExercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get iconExercise;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @pauseReminder.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseReminder;

  /// No description provided for @resumeReminder.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeReminder;

  /// No description provided for @vibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate'**
  String get vibrate;

  /// No description provided for @reminderSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get reminderSound;

  /// No description provided for @defaultSound.
  ///
  /// In en, this message translates to:
  /// **'App default sound'**
  String get defaultSound;

  /// No description provided for @deviceSound.
  ///
  /// In en, this message translates to:
  /// **'Device sound'**
  String get deviceSound;

  /// No description provided for @audioFile.
  ///
  /// In en, this message translates to:
  /// **'Audio file'**
  String get audioFile;

  /// No description provided for @chooseDeviceSound.
  ///
  /// In en, this message translates to:
  /// **'Choose device sound'**
  String get chooseDeviceSound;

  /// No description provided for @chooseAudioFile.
  ///
  /// In en, this message translates to:
  /// **'Choose audio file'**
  String get chooseAudioFile;

  /// No description provided for @previewSound.
  ///
  /// In en, this message translates to:
  /// **'Preview sound'**
  String get previewSound;

  /// No description provided for @soundUnavailable.
  ///
  /// In en, this message translates to:
  /// **'That sound cannot be played. Choose another audio file.'**
  String get soundUnavailable;

  /// No description provided for @repairSound.
  ///
  /// In en, this message translates to:
  /// **'This audio file is unavailable. Choose it again; the default sound is used meanwhile.'**
  String get repairSound;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders yet'**
  String get noReminders;

  /// No description provided for @firstReminderHint.
  ///
  /// In en, this message translates to:
  /// **'Start with a title and a time. You can change it later.'**
  String get firstReminderHint;

  /// No description provided for @noUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming occurrence'**
  String get noUpcoming;

  /// No description provided for @deleteReminder.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteReminder;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @reminderDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reminder deleted'**
  String get reminderDeleted;

  /// No description provided for @schedulingWarning.
  ///
  /// In en, this message translates to:
  /// **'Saved, but alerts may not be scheduled.'**
  String get schedulingWarning;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @checkingAlarms.
  ///
  /// In en, this message translates to:
  /// **'Checking alarms…'**
  String get checkingAlarms;

  /// No description provided for @alarmsWorking.
  ///
  /// In en, this message translates to:
  /// **'Alarms are working'**
  String get alarmsWorking;

  /// No description provided for @alarmsLate.
  ///
  /// In en, this message translates to:
  /// **'Alarms may be late'**
  String get alarmsLate;

  /// No description provided for @allowExactAlarmsInSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Android may delay reminders while the app is closed because exact alarms are off. Allow exact alarms for on-time alerts, even without internet.'**
  String get allowExactAlarmsInSystemSettings;

  /// No description provided for @openExactAlarmSettings.
  ///
  /// In en, this message translates to:
  /// **'Open alarm settings'**
  String get openExactAlarmSettings;

  /// No description provided for @openNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get openNotificationSettings;

  /// No description provided for @enableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get enableNotifications;

  /// No description provided for @webKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep this page open for web reminders. Hidden tabs may deliver late.'**
  String get webKeepOpen;

  /// No description provided for @webNotificationsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications in your browser to receive web reminders.'**
  String get webNotificationsBlocked;

  /// No description provided for @windowsBackgroundRefreshUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Windows background refresh could not be installed. Future recurring alerts may stop after one day.'**
  String get windowsBackgroundRefreshUnavailable;

  /// No description provided for @alarmsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Alarms are blocked'**
  String get alarmsBlocked;

  /// No description provided for @allowNotificationsAndExactAlarmsInSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications and exact alarms in system settings.'**
  String get allowNotificationsAndExactAlarmsInSystemSettings;

  /// No description provided for @alarmsCouldNotBeScheduled.
  ///
  /// In en, this message translates to:
  /// **'Alarms could not be scheduled'**
  String get alarmsCouldNotBeScheduled;

  /// No description provided for @openTheAppAgainToRetry.
  ///
  /// In en, this message translates to:
  /// **'Open the app again to retry.'**
  String get openTheAppAgainToRetry;

  /// No description provided for @snoozeFor.
  ///
  /// In en, this message translates to:
  /// **'Snooze for'**
  String get snoozeFor;

  /// No description provided for @min.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get min;

  /// No description provided for @lockScreenNotifications.
  ///
  /// In en, this message translates to:
  /// **'Lock screen notifications'**
  String get lockScreenNotifications;

  /// No description provided for @showRemindersOnLockScreen.
  ///
  /// In en, this message translates to:
  /// **'Show reminders on the lock screen'**
  String get showRemindersOnLockScreen;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get week;

  /// No description provided for @timeFormat.
  ///
  /// In en, this message translates to:
  /// **'Time format'**
  String get timeFormat;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @workdays.
  ///
  /// In en, this message translates to:
  /// **'Workdays'**
  String get workdays;

  /// No description provided for @firstDayOfWeek.
  ///
  /// In en, this message translates to:
  /// **'First day of week'**
  String get firstDayOfWeek;

  /// No description provided for @hours12.
  ///
  /// In en, this message translates to:
  /// **'12-hour'**
  String get hours12;

  /// No description provided for @hours24.
  ///
  /// In en, this message translates to:
  /// **'24-hour'**
  String get hours24;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
