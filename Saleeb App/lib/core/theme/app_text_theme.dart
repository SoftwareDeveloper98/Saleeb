
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// Cairo is a friendly, rounded Arabic typeface.
abstract final class AppText {
  /// Seasonal typography (set by the season engine; classic = 800 / 1.0).
  static int headingWeight = 800;
  static double fontScale = 1.0;

  static void configure({required int headingWeight, required double fontScale}) {
    AppText.headingWeight = headingWeight.clamp(500, 900);
    AppText.fontScale = fontScale.clamp(0.9, 1.2);
  }

  static FontWeight _weight(int w) =>
      FontWeight.values[((w.clamp(100, 900)) ~/ 100) - 1];

  static TextStyle _base(
      double size,
      FontWeight weight,
      Color color,
      ) =>
      GoogleFonts.cairo(
        fontSize: size * fontScale,
        fontWeight: weight,
        color: color,
        height: 1.35,
      );

  /// Headings follow the season's heading weight (w800 → [headingWeight];
  /// w700 headings stay one step lighter).
  static FontWeight _heading(int offset) => _weight(headingWeight - offset);

  static TextStyle get display =>
      _base(28, _heading(0), AppColors.textDark);

  static TextStyle get h1 =>
      _base(22, _heading(0), AppColors.textDark);

  static TextStyle get h2 =>
      _base(18, _heading(100), AppColors.textDark);

  static TextStyle get h3 =>
      _base(16, _heading(100), AppColors.textDark);

  static TextStyle get body =>
      _base(14, FontWeight.w500, AppColors.textDark);

  static TextStyle get bodyMuted =>
      _base(13, FontWeight.w500, AppColors.textMuted);

  static TextStyle get caption =>
      _base(11.5, FontWeight.w500, AppColors.textMuted);

  static TextStyle get button =>
      _base(16, FontWeight.w800, AppColors.white);

  static TextStyle get chip =>
      _base(13, FontWeight.w700, AppColors.textDark);
}

abstract final class AppTextTheme {
  static TextTheme get light =>
      GoogleFonts.cairoTextTheme().apply(
        bodyColor: AppColors.textDark,
        displayColor: AppColors.textDark,
      );
}