import 'package:remindme_app/core/config/extensions/colors_extensions.dart';
import 'package:remindme_app/core/config/theme/colors.dart';
import 'package:flutter/material.dart';

abstract final class AppTextTheme {
  static const String fontFamily = 'Cairo';
  static const List<String> fontFallback = ['IBM Plex Sans Arabic'];

  static TextStyle _style(
    double size,
    FontWeight weight,
    Color color, {
    double height = 1.3,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color,

      letterSpacing: 0,
    );
  }

  static TextTheme build(AppColorsExtension c) {
    final primary = c.textPrimary;
    final secondary = c.textSecondary;

    final h1 = _style(28, FontWeight.w700, primary);
    final h2 = _style(22, FontWeight.w700, primary);
    final h3 = _style(18, FontWeight.w700, primary);

    return TextTheme(
      displayLarge: h1,
      displayMedium: h1,
      displaySmall: h2,
      headlineLarge: h2,
      headlineMedium: h3,
      headlineSmall: h3,
      titleLarge: h3, // AppBar title
      titleMedium: _style(16, FontWeight.w600, primary, height: 1.5),
      titleSmall: _style(
        14,
        FontWeight.w500,
        primary,
        height: 1.7,
      ), // bodySmallMedium
      bodyLarge: _style(16, FontWeight.w400, primary, height: 1.7), // body
      bodyMedium: _style(
        14,
        FontWeight.w400,
        secondary,
        height: 1.7,
      ), // bodySmall
      bodySmall: _style(12, FontWeight.w500, secondary, height: 1.5), // caption
      labelLarge: _style(16, FontWeight.w600, primary),
      labelMedium: _style(14, FontWeight.w500, primary),
      labelSmall: _style(12, FontWeight.w500, secondary, height: 1.5),
    );
  }

  static TextTheme get lightTextTheme => build(AppColors.light);
  static TextTheme get darkTextTheme => build(AppColors.dark);
}
