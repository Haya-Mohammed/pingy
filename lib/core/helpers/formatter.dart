import 'package:characters/characters.dart';
import 'package:intl/intl.dart';

// TODO:
/// Locale-aware formatting helpers.

/// final locale = Localizations.localeOf(context).toString();
/// Formatter.formatDate(date, locale);

class Formatter {
  Formatter._();

  static String formatDate(DateTime? date, String locale) {
    if (date == null) return '—';
    return DateFormat.yMMMd(locale).format(date.toLocal());
  }

  static String formatDateTime(DateTime date, String locale) {
    return DateFormat.yMMMd(locale).add_jm().format(date.toLocal());
  }

  static String formatTime(DateTime date, String locale) {
    return DateFormat.jm(locale).format(date.toLocal());
  }
}
