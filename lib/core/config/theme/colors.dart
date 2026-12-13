import 'package:remindme_app/core/config/extensions/colors_extensions.dart';
import 'package:remindme_app/core/config/theme/palette.dart';
import 'package:flutter/painting.dart';

abstract final class AppColors {
  static const light = AppColorsExtension(
    // Brand
    primary: AppPalette.indigo600,
    primaryHover: AppPalette.indigo800,
    primaryPressed: AppPalette.indigo900,
    primaryMuted: AppPalette.indigo50,
    primaryBorderMuted: AppPalette.indigo100,
    onPrimary: AppPalette.white,
    onPrimaryMuted: AppPalette.indigo900,
    focusRing: AppPalette.indigo400a35,
    // Reminder / nudge accent
    accentValue: AppPalette.coral400,
    accentValueMuted: AppPalette.coral50,
    onAccent: AppPalette.ink900,
    // Surfaces
    background: AppPalette.ink50,
    surface: AppPalette.white,
    surfaceMuted: AppPalette.ink100,
    // Structure
    border: AppPalette.ink200,
    disabledBg: AppPalette.ink100,
    disabledBorder: AppPalette.ink200,
    disabledText: AppPalette.ink300,
    // Text
    textPrimary: AppPalette.ink900,
    textSecondary: AppPalette.ink600,
    textOnMuted: AppPalette.ink800,
    textInverse: AppPalette.white,
    // Feedback
    onError: AppPalette.white,
    success: AppStatusColors(
      bg: Color(0xFFE6F6EC),
      border: Color(0xFF2E9E5B),
      text: Color(0xFF14532D),
    ),
    warning: AppStatusColors(
      bg: AppPalette.amber50,
      border: AppPalette.amber400,
      text: AppPalette.amber800,
    ),
    error: AppStatusColors(
      bg: Color(0xFFFCEBEB),
      border: Color(0xFFE24B4A),
      text: Color(0xFF791F1F),
    ),
    info: AppStatusColors(
      bg: Color(0xFFE6F1FB),
      border: Color(0xFF378ADD),
      text: Color(0xFF0C447C),
    ),
  );

  static const dark = AppColorsExtension(
    // Brand
    primary: AppPalette.indigo400,
    primaryHover: AppPalette.indigo300,
    primaryPressed: AppPalette.indigo500,
    primaryMuted: AppPalette.indigo850,
    primaryBorderMuted: AppPalette.indigo600,
    onPrimary: AppPalette.ink975,
    onPrimaryMuted: AppPalette.indigo300,
    focusRing: AppPalette.indigo200a40,
    // Reminder / nudge accent
    accentValue: AppPalette.coral400,
    accentValueMuted: AppPalette.coral950,
    onAccent: AppPalette.ink975,
    // Surfaces
    background: AppPalette.ink975,
    surface: AppPalette.ink950,
    surfaceMuted: AppPalette.ink925,
    // Structure
    border: AppPalette.ink850,
    disabledBg: AppPalette.ink925,
    disabledBorder: AppPalette.ink850,
    disabledText: AppPalette.ink600,
    // Text
    textPrimary: AppPalette.ink50,
    textSecondary: AppPalette.ink300,
    textOnMuted: AppPalette.ink200,
    textInverse: AppPalette.ink975,
    // Feedback
    onError: AppPalette.ink50,
    success: AppStatusColors(
      bg: Color(0xFF0E2A1A),
      border: Color(0xFF2E9E5B),
      text: Color(0xFF9BE3B7),
    ),
    warning: AppStatusColors(
      bg: AppPalette.amber950,
      border: Color(0xFF8A550C),
      text: Color(0xFFFCDCA5),
    ),
    error: AppStatusColors(
      bg: Color(0xFF2D0D0D),
      border: Color(0xFFA82F2F),
      text: Color(0xFFFCA5A5),
    ),
    info: AppStatusColors(
      bg: Color(0xFF0B1E33),
      border: Color(0xFF2465A8),
      text: Color(0xFFA8D1FA),
    ),
  );
}
