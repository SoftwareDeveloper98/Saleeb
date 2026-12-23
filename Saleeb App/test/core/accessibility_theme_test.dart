import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/theme/season_palette.dart';

void main() {
  group('core palette contrast', () {
    test('theme foreground pairs meet WCAG AA for normal text', () {
      final previous = AppColors.palette;
      addTearDown(() => AppColors.applyPalette(previous));
      AppColors.applyPalette(SeasonPalette.classic);
      final scheme = AppTheme.light.colorScheme;

      expect(_contrast(scheme.onPrimary, scheme.primary), greaterThanOrEqualTo(4.5));
      expect(_contrast(scheme.onSecondary, scheme.secondary), greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.textDark, AppColors.ivory), greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.textMuted, AppColors.ivory), greaterThanOrEqualTo(4.5));
      expect(
        _contrast(AppColors.onWineGradient, AppColors.palette.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColors.onGoldGradient, AppColors.palette.accentGradTop),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColors.onGoldGradient, AppColors.palette.accentGradBottom),
        greaterThanOrEqualTo(4.5),
      );
      expect(_contrast(AppColors.textDark, AppColors.goldLight), greaterThanOrEqualTo(4.5));
    });
  });

  group('shared design system', () {
    test('compact radii token is available for native control shapes', () {
      expect(AppRadii.xs, 4);
    });

    test('native controls use the existing brand surfaces and touch sizing', () {
      final theme = AppTheme.light;
      expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
      expect(theme.bottomSheetTheme.backgroundColor, AppColors.ivory);
      expect(theme.navigationBarTheme.backgroundColor, AppColors.ivory);
      expect(theme.textSelectionTheme.cursorColor, AppColors.wine);
      expect(theme.bottomSheetTheme.showDragHandle, isTrue);
    });

    test('Material typography follows the seasonal type scale', () {
      final oldWeight = AppText.headingWeight;
      final oldScale = AppText.fontScale;
      addTearDown(() => AppText.configure(headingWeight: oldWeight, fontScale: oldScale));
      AppText.configure(headingWeight: 700, fontScale: 1.1);
      final textTheme = AppTextTheme.light;
      expect(textTheme.bodyLarge!.fontSize, 17.6);
      expect(textTheme.headlineLarge!.fontWeight, FontWeight.w700);
    });
  });
}

double _contrast(Color a, Color b) {
  final luminances = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (luminances[1] + 0.05) / (luminances[0] + 0.05);
}
