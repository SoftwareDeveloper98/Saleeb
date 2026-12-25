import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// Bundled Cairo font family (variable weight, SIL Open Font License 1.1).
const String kAppFontFamily = 'Cairo';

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
      TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: size * fontScale,
        fontWeight: weight,
        color: color,
        height: 1.35,
        fontFeatures: const [FontFeature.tabularFigures()],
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
  static FontWeight _seasonalHeading(int offset) {
    final weight = (AppText.headingWeight - offset).clamp(500, 900);
    return FontWeight.values[(weight ~/ 100) - 1];
  }

  static TextStyle _style(
    double size,
    FontWeight weight, {
    double? height,
    Color? color,
  }) =>
      TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: size * AppText.fontScale,
        fontWeight: weight,
        height: height,
        color: color ?? AppColors.textDark,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextTheme get light {
    final base = Typography.material2021().black.apply(
      fontFamily: kAppFontFamily,
      bodyColor: AppColors.textDark,
      displayColor: AppColors.textDark,
    );
    return base.copyWith(
      displayLarge: _style(36, FontWeight.w900, height: 1.12),
      displayMedium: _style(30, FontWeight.w900, height: 1.16),
      displaySmall: _style(26, FontWeight.w800, height: 1.2),
      headlineLarge: _style(26, _seasonalHeading(0), height: 1.22),
      headlineMedium: _style(22, _seasonalHeading(50), height: 1.28),
      headlineSmall: _style(19, _seasonalHeading(100), height: 1.3),
      titleLarge: _style(19, _seasonalHeading(100), height: 1.35),
      titleMedium: _style(16, FontWeight.w700, height: 1.35),
      titleSmall: _style(14, FontWeight.w700, height: 1.35),
      bodyLarge: _style(16, FontWeight.w500, height: 1.55),
      bodyMedium: _style(14, FontWeight.w500, height: 1.5),
      bodySmall: _style(12, FontWeight.w500, height: 1.45, color: AppColors.textMuted),
      labelLarge: _style(14, FontWeight.w700, height: 1.25),
      labelMedium: _style(12, FontWeight.w600, height: 1.25),
      labelSmall: _style(11, FontWeight.w600, height: 1.25),
    );
  }
}
