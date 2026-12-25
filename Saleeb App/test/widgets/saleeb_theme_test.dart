import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_look.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/theme/season_palette.dart';
import 'package:saleeb_app/core/widgets/saleeb_bottom_nav.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';

void main() {
  tearDown(() => AppColors.applyPalette(SeasonPalette.classic));

  group('theme extension', () {
    test('keywords and defaults cover shapes, borders and shadows', () {
      final look = SaleebLook.ofPalette(dark: false);
      expect(look.cardRadius, AppRadii.card);
      expect(look.controlRadius, AppRadii.control);
      expect(look.heroRadius, AppRadii.hero);
      expect(look.isDark, isFalse);
      expect(look.cardBorder, isNot(AppColors.gold));
      expect(look.cardShadow, isNotEmpty);
      final dark = SaleebLook.ofPalette(dark: true);
      expect(dark.isDark, isTrue);
      expect(dark.cardBorder.a, lessThan(0.2));
    });

    test('light and dark themes expose the extension', () {
      AppColors.applyPalette(SeasonPalette.classic);
      expect(AppTheme.light.extension<SaleebLook>()?.isDark, isFalse);
      expect(AppTheme.dark.brightness, Brightness.dark);
      expect(AppTheme.dark.extension<SaleebLook>()?.isDark, isTrue);
    });
  });

  group('dark palette guardrails', () {
    test('dark season palette keeps normal text and brand foregrounds readable', () {
      AppColors.applyPalette(SeasonPalette.classic, dark: true);
      expect(AppColors.isDark, isTrue);
      expect(_contrast(AppColors.textDark, AppColors.ivory), greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.textMuted, AppColors.ivory), greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.onWine, AppColors.wine), greaterThanOrEqualTo(4.5));
      expect(
        _contrast(AppColors.onWineGradient, AppColors.palette.primary),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('switching back to light restores the classic palette', () {
      AppColors.applyPalette(SeasonPalette.classic, dark: true);
      AppColors.setDark(false);
      expect(AppColors.isDark, isFalse);
      expect(AppColors.palette, SeasonPalette.classic);
    });
  });

  group('shared surface guards', () {
    testWidgets('SaleebCard uses the shared radius and a soft border', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: SaleebCard(child: Text('card'))),
        ),
      );
      final ink = tester.widget<Ink>(
        find.descendant(of: find.byType(SaleebCard), matching: find.byType(Ink)).first,
      );
      final decoration = ink.decoration! as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.circular(AppRadii.card));
      final border = decoration.border! as Border;
      expect(border.top.color, SaleebLook.ofPalette(dark: false).cardBorder);
      expect(border.top.color, isNot(AppColors.gold));
      expect(tester.takeException(), isNull);
    });

    testWidgets('bottom nav draws a moving pill for the selected item', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SaleebBottomNav(
                items: const [
                  NavItemData(icon: Icons.home_rounded, label: 'Home'),
                  NavItemData(icon: Icons.video_library_rounded, label: 'Videos'),
                  NavItemData(icon: Icons.person_rounded, label: 'Account'),
                ],
                currentIndex: 1,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AnimatedPositionedDirectional), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

double _contrast(Color a, Color b) {
  final luminances = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (luminances[1] + 0.05) / (luminances[0] + 0.05);
}
