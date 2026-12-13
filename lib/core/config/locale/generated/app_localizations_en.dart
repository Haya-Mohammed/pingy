// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get app_name => 'Pingy';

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

  @override
  String get everyDay => 'Every day';

  @override
  String get weekdays => 'Workdays';

  @override
  String get weekends => 'Days off';

  @override
  String get noDaysSelected => 'Select at least one day.';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get editReminder => 'Edit reminder';

  @override
  String get reminderTitle => 'Title';

  @override
  String get reminderMessage => 'Message';

  @override
  String get reminderDetails => 'Reminder details';

  @override
  String get schedule => 'Schedule';

  @override
  String get alertOptions => 'Alert options';

  @override
  String get oneTime => 'One time';

  @override
  String get daily => 'Daily';

  @override
  String get interval => 'Interval';

  @override
  String get saveReminder => 'Save';

  @override
  String get titleRequired => 'Enter a title.';

  @override
  String get scheduleRequired => 'Choose a schedule.';

  @override
  String get oneTimeNotFuture => 'Choose a future time.';

  @override
  String get repeatDays => 'Repeat days';

  @override
  String get intervalMinutes => 'Interval (minutes)';

  @override
  String get intervalSuggestions => 'Suggested periods';

  @override
  String get customIntervalMinutes => 'Custom period (minutes)';

  @override
  String get intervalRangeHint => '15–1440 minutes (up to 24 hours)';

  @override
  String get intervalRangeError => 'Enter a period from 15 to 1440 minutes.';

  @override
  String get hourShort => 'h';

  @override
  String get minuteShort => 'min';

  @override
  String get startTime => 'Start time';

  @override
  String get endTime => 'End time';

  @override
  String get dateRange => 'Date range';

  @override
  String get startDate => 'Start date';

  @override
  String get endDate => 'End date';

  @override
  String get clearStartDate => 'Clear start date';

  @override
  String get clearEndDate => 'Clear end date';

  @override
  String get anyDate => 'Any date';

  @override
  String get clearDateRange => 'Clear date range';

  @override
  String get nextAlert => 'Next alert';

  @override
  String get reminderIcon => 'Icon';

  @override
  String get iconNone => 'None';

  @override
  String get iconWork => 'Work';

  @override
  String get iconHealth => 'Health';

  @override
  String get iconExercise => 'Exercise';

  @override
  String get inactive => 'Inactive';

  @override
  String get pauseReminder => 'Pause';

  @override
  String get resumeReminder => 'Resume';

  @override
  String get vibrate => 'Vibrate';

  @override
  String get reminderSound => 'Sound';

  @override
  String get defaultSound => 'App default sound';

  @override
  String get deviceSound => 'Device sound';

  @override
  String get audioFile => 'Audio file';

  @override
  String get chooseDeviceSound => 'Choose device sound';

  @override
  String get chooseAudioFile => 'Choose audio file';

  @override
  String get previewSound => 'Preview sound';

  @override
  String get soundUnavailable =>
      'That sound cannot be played. Choose another audio file.';

  @override
  String get repairSound =>
      'This audio file is unavailable. Choose it again; the default sound is used meanwhile.';

  @override
  String get reminders => 'Reminders';

  @override
  String get noReminders => 'No reminders yet';

  @override
  String get firstReminderHint =>
      'Start with a title and a time. You can change it later.';

  @override
  String get noUpcoming => 'No upcoming occurrence';

  @override
  String get deleteReminder => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get reminderDeleted => 'Reminder deleted';

  @override
  String get schedulingWarning => 'Saved, but alerts may not be scheduled.';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get checkingAlarms => 'Checking alarms…';

  @override
  String get alarmsWorking => 'Alarms are working';

  @override
  String get alarmsLate => 'Alarms may be late';

  @override
  String get allowExactAlarmsInSystemSettings =>
      'Android may delay reminders while the app is closed because exact alarms are off. Allow exact alarms for on-time alerts, even without internet.';

  @override
  String get openExactAlarmSettings => 'Open alarm settings';

  @override
  String get openNotificationSettings => 'Open notification settings';

  @override
  String get enableNotifications => 'Enable notifications';

  @override
  String get webKeepOpen =>
      'Keep this page open for web reminders. Hidden tabs may deliver late.';

  @override
  String get webNotificationsBlocked =>
      'Allow notifications in your browser to receive web reminders.';

  @override
  String get windowsBackgroundRefreshUnavailable =>
      'Windows background refresh could not be installed. Future recurring alerts may stop after one day.';

  @override
  String get alarmsBlocked => 'Alarms are blocked';

  @override
  String get allowNotificationsAndExactAlarmsInSystemSettings =>
      'Allow notifications and exact alarms in system settings.';

  @override
  String get alarmsCouldNotBeScheduled => 'Alarms could not be scheduled';

  @override
  String get openTheAppAgainToRetry => 'Open the app again to retry.';

  @override
  String get snoozeFor => 'Snooze for';

  @override
  String get min => 'min';

  @override
  String get lockScreenNotifications => 'Lock screen notifications';

  @override
  String get showRemindersOnLockScreen => 'Show reminders on the lock screen';

  @override
  String get week => 'Week';

  @override
  String get timeFormat => 'Time format';

  @override
  String get appearance => 'Appearance';

  @override
  String get language => 'Language';

  @override
  String get workdays => 'Workdays';

  @override
  String get firstDayOfWeek => 'First day of week';

  @override
  String get hours12 => '12-hour';

  @override
  String get hours24 => '24-hour';
}
