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
}
