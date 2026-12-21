import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.light(
      primary: AppColors.wine,
      onPrimary: AppColors.white,
      secondary: AppColors.gold,
      onSecondary: AppColors.textDark,
      tertiary: AppColors.purple,
      onTertiary: AppColors.white,
      surface: AppColors.ivory,
      onSurface: AppColors.textDark,
      error: AppColors.danger,
      onError: AppColors.white,
    );
    final outline = AppColors.wine.withValues(alpha: 0.2);
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.cream,
      canvasColor: AppColors.cream,
      textTheme: AppTextTheme.light,
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppText.h2,
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.gold.withValues(alpha: 0.25),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.ivory,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: AppText.bodyMuted,
        labelStyle: AppText.bodyMuted,
        floatingLabelStyle: AppText.body.copyWith(color: AppColors.wine),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.wine, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: rounded,
          textStyle: AppText.button,
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: rounded,
          textStyle: AppText.button,
          elevation: 2,
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          shape: rounded,
          side: BorderSide(color: AppColors.wine.withValues(alpha: 0.6)),
          textStyle: AppText.h3.copyWith(color: AppColors.wine),
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.wine,
          shape: rounded,
          textStyle: AppText.h3.copyWith(color: AppColors.wine),
          animationDuration: const Duration(milliseconds: 160),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.blush,
        selectedColor: AppColors.wine,
        disabledColor: AppColors.lavender,
        secondarySelectedColor: AppColors.wine,
        labelStyle: AppText.chip,
        secondaryLabelStyle: AppText.chip.copyWith(color: AppColors.white),
        shape: const StadiumBorder(),
        side: BorderSide(color: AppColors.wine.withValues(alpha: 0.12)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        showCheckmark: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: AppText.h2,
        contentTextStyle: AppText.body,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textDark,
        contentTextStyle: AppText.body.copyWith(color: AppColors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.all(16),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.textDark,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: AppText.caption.copyWith(color: AppColors.white),
      ),
    );
  }
}
