import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';

abstract final class AppTheme {
  static ThemeData get light {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.cream,
      colorScheme: ColorScheme.light(
        primary: AppColors.wine,
        onPrimary: AppColors.white,
        secondary: AppColors.gold,
        onSecondary: AppColors.textDark,
        surface: AppColors.ivory,
        onSurface: AppColors.textDark,
        error: AppColors.danger,
      ),
      textTheme: AppTextTheme.light,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.gold.withValues(alpha: 0.35),
        thickness: 1,
      ),
    );
  }
}