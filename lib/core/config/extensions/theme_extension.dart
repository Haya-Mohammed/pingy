import 'package:remindme_app/core/config/extensions/colors_extensions.dart';
import 'package:remindme_app/core/config/theme/colors.dart';
import 'package:flutter/material.dart';

extension AppThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);

  TextTheme get textTheme => theme.textTheme;

  bool get isDark => theme.brightness == Brightness.dark;

  AppColorsExtension get colors =>
      theme.extension<AppColorsExtension>() ??
      (isDark ? AppColors.dark : AppColors.light);
}
