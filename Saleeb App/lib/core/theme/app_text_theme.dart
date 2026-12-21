
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// Cairo keeps Arabic expressive and legible; heavier display styles bring a
/// more confident, youthful hierarchy without sacrificing reading comfort.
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
      _base(32, _weight(900), AppColors.textDark);

  static TextStyle get h1 =>
      _base(25, _heading(0), AppColors.textDark);

  static TextStyle get h2 =>
      _base(20, _heading(50), AppColors.textDark);

  static TextStyle get h3 =>
      _base(17, _heading(100), AppColors.textDark);

  static TextStyle get body =>
      _base(15, FontWeight.w500, AppColors.textDark);

  static TextStyle get bodyMuted =>
      _base(13.5, FontWeight.w500, AppColors.textMuted);

  static TextStyle get caption =>
      _base(12, FontWeight.w600, AppColors.textMuted);

  static TextStyle get button =>
      _base(16, FontWeight.w800, AppColors.white);

  static TextStyle get chip =>
      _base(13.5, FontWeight.w700, AppColors.textDark);
}

abstract final class AppTextTheme {
  static TextTheme get light {
    final base = GoogleFonts.cairoTextTheme().apply(
      bodyColor: AppColors.textDark,
      displayColor: AppColors.textDark,
    );
    return base.copyWith(
      displayLarge: GoogleFonts.cairo(
        fontSize: 38,
        fontWeight: FontWeight.w900,
        height: 1.12,
        color: AppColors.textDark,
      ),
      displayMedium: GoogleFonts.cairo(
        fontSize: 32,
        fontWeight: FontWeight.w900,
        height: 1.15,
        color: AppColors.textDark,
      ),
      headlineLarge: GoogleFonts.cairo(
        fontSize: 27,
        fontWeight: FontWeight.w900,
        height: 1.2,
        color: AppColors.textDark,
      ),
      headlineMedium: GoogleFonts.cairo(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        height: 1.25,
        color: AppColors.textDark,
      ),
      titleLarge: GoogleFonts.cairo(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: AppColors.textDark,
      ),
      titleMedium: GoogleFonts.cairo(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
      ),
      bodyLarge: GoogleFonts.cairo(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.5,
        color: AppColors.textDark,
      ),
      bodyMedium: GoogleFonts.cairo(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: AppColors.textDark,
      ),
      bodySmall: GoogleFonts.cairo(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textMuted,
      ),
      labelLarge: GoogleFonts.cairo(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppColors.textDark,
      ),
    );
  }
}
