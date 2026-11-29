// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get app_name => 'ذكرني';

  @override
  String get settings => 'الإعدادات';

  @override
  String get retry => 'أعد المحاولة';

  @override
  String get error_message => 'حدث خطأ ما. يرجى المحاولة مرة أخرى.';

  @override
  String get loading => 'جار التحميل...';

  @override
  String get pageNotFound => ' الصفحة غير موجودة';

  @override
  String minLength(int count) {
    return 'يجب أن يتكون من $count أحرف على الأقل.';
  }

  @override
  String get firstNameRequired => 'الاسم الأول مطلوب.';

  @override
  String get firstNameMinLength =>
      'يجب أن يتكون الاسم الأول من حرفين على الأقل.';

  @override
  String get everyDay => 'كل يوم';

  @override
  String get weekdays => 'أيام العمل';

  @override
  String get weekends => 'أيام العطلة';

  @override
  String get noDaysSelected => 'اختر يومًا واحدًا على الأقل.';

  @override
  String get addReminder => 'إضافة تذكير';

  @override
  String get editReminder => 'تعديل التذكير';

  @override
  String get reminderTitle => 'العنوان';

  @override
  String get reminderMessage => 'الرسالة';

  @override
  String get oneTime => 'مرة واحدة';

  @override
  String get daily => 'يومي';

  @override
  String get interval => 'متكرر بفاصل زمني';

  @override
  String get saveReminder => 'حفظ';

  @override
  String get titleRequired => 'أدخل عنوانًا.';

  @override
  String get scheduleRequired => 'اختر موعدًا.';

  @override
  String get oneTimeNotFuture => 'اختر وقتًا في المستقبل.';

  @override
  String get repeatDays => 'أيام التكرار';

  @override
  String get intervalMinutes => 'الفاصل (بالدقائق)';

  @override
  String get intervalSuggestions => 'فترات مقترحة';

  @override
  String get customIntervalMinutes => 'فترة مخصصة (بالدقائق)';

  @override
  String get intervalRangeHint => 'من ١٤ إلى ١٤٤٠ دقيقة (حتى ٢٤ ساعة)';

  @override
  String get intervalRangeError => 'أدخل فترة من ١٤ إلى ١٤٤٠ دقيقة.';

  @override
  String get hourShort => 'س';

  @override
  String get minuteShort => 'د';

  @override
  String get startTime => 'وقت البداية';

  @override
  String get endTime => 'وقت النهاية';

  @override
  String get vibrate => 'اهتزاز';

  @override
  String get reminders => 'التذكيرات';

  @override
  String get noReminders => 'لا توجد تذكيرات بعد';

  @override
  String get noUpcoming => 'لا يوجد موعد قادم';

  @override
  String get deleteReminder => 'حذف';

  @override
  String get undo => 'تراجع';

  @override
  String get reminderDeleted => 'تم حذف التذكير';

  @override
  String get schedulingWarning => 'تم الحفظ، لكن قد لا تتم جدولة التنبيهات.';

  @override
  String get system => 'حسب النظام';

  @override
  String get light => 'فاتح';

  @override
  String get dark => 'داكن';

  @override
  String get checkingAlarms => 'جارٍ فحص التنبيهات…';

  @override
  String get alarmsWorking => 'التنبيهات تعمل';

  @override
  String get alarmsLate => 'قد تتأخر التنبيهات';

  @override
  String get allowExactAlarmsInSystemSettings =>
      'اسمح بالتنبيهات الدقيقة لهذا التطبيق من إعدادات النظام.';

  @override
  String get openExactAlarmSettings => 'فتح إعدادات التنبيهات';

  @override
  String get openNotificationSettings => 'فتح إعدادات الإشعارات';

  @override
  String get alarmsBlocked => 'التنبيهات محظورة';

  @override
  String get allowNotificationsAndExactAlarmsInSystemSettings =>
      'اسمح بالإشعارات والتنبيهات الدقيقة من إعدادات النظام.';

  @override
  String get alarmsCouldNotBeScheduled => 'تعذّرت جدولة التنبيهات';

  @override
  String get openTheAppAgainToRetry => 'أعد فتح التطبيق للمحاولة مجددًا.';

  @override
  String get snoozeFor => 'مدة الغفوة';

  @override
  String get min => 'د';

  @override
  String get lockScreenNotifications => 'إشعارات شاشة القفل';

  @override
  String get showRemindersOnLockScreen => 'إظهار التذكيرات على شاشة القفل';

  @override
  String get week => 'الأسبوع';

  @override
  String get timeFormat => 'صيغة الوقت';

  @override
  String get appearance => 'المظهر';

  @override
  String get language => 'اللغة';

  @override
  String get workdays => 'أيام العمل';

  @override
  String get firstDayOfWeek => 'أول يوم في الأسبوع';

  @override
  String get hours12 => '١٢ ساعة';

  @override
  String get hours24 => '٢٤ ساعة';
}
