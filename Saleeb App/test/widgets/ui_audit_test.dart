import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/osrety_brand.dart';
import 'package:saleeb_app/core/widgets/password_strength_indicator.dart';
import 'package:saleeb_app/core/widgets/saleeb_bottom_nav.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/stafro_chip.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/placeholder/presentation/pages/coming_soon_page.dart';
import 'package:saleeb_app/features/settings/presentation/diagnostics_screen.dart';

/// Target viewport profile for layout stress-testing.
class AuditViewport {
  final String name;
  final Size size;
  final double textScale;

  const AuditViewport({
    required this.name,
    required this.size,
    this.textScale = 1.0,
  });
}

Widget _buildTestHarness({
  required Widget child,
  required AuditViewport viewport,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocales.supported,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(
        size: viewport.size,
        textScaler: TextScaler.linear(viewport.textScale),
      ),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets(
    'current shared UI controls build and respond to taps',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const StafroChip(amount: 50),
                PrimaryButton(
                  label: 'Continue',
                  icon: Icons.star,
                  onPressed: () => taps++,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(StafroChip), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    },
  );

  group('UI & Layout Audit Suite', () {
    const viewports = <AuditViewport>[
      AuditViewport(name: 'Compact Mobile (320x568)', size: Size(320, 568)),
      AuditViewport(name: 'Compact Mobile 1.5x Text (320x568 @ 1.5x)', size: Size(320, 568), textScale: 1.5),
      AuditViewport(name: 'Standard Mobile (390x844)', size: Size(390, 844)),
      AuditViewport(name: 'Tablet (800x1200)', size: Size(800, 1200)),
    ];

    const locales = <Locale>[
      Locale('en'),
      Locale('ar'),
    ];

    testWidgets('Audits core screens and widgets across constrained viewports and locales for RenderFlex overflows', (tester) async {
      final targetComponents = <String, Widget>{
        'ComingSoonPage': const ComingSoonPage(title: 'Spiritual Trips'),
        'DiagnosticsScreen': const DiagnosticsScreen(),
        'EmptyState': const EmptyState(
          icon: Icons.search_off_rounded,
          title: 'No Data Available',
          message: 'Please try searching again later.',
        ),
        'SaleebBottomNav': SaleebBottomNav(
          currentIndex: 0,
          onTap: (_) {},
          items: const [
            NavItemData(icon: Icons.home, label: 'Home'),
            NavItemData(icon: Icons.groups, label: 'Students'),
            NavItemData(icon: Icons.qr_code, label: 'Attendance'),
            NavItemData(icon: Icons.notifications, label: 'Notifications'),
            NavItemData(icon: Icons.person, label: 'Profile'),
          ],
        ),
        'PasswordStrengthIndicator': const PasswordStrengthIndicator(password: 'Saleeb@2025!StrongPass'),
        'StafroChip': const StafroChip(amount: 50),
        'SaleebCard': const SaleebCard(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('Card Content Test with Long Descriptive Paragraph to Check Padding and Layout'),
          ),
        ),
        'PrimaryButton': PrimaryButton(
          label: 'Submit Attendance Scan Now',
          onPressed: () {},
        ),
        'SecondaryButton': SecondaryButton(
          label: 'Cancel Action',
          onPressed: () {},
        ),
        'OsretyBrand': const OsretyBrand(showDescription: true),
        'UserAvatar': const UserAvatar(name: 'George Victor'),
        'GoldPill': const GoldPill('Stafro Rewards'),
      };

      final collectedErrors = <String>[];
      final oldOnError = FlutterError.onError;

      // Intercept errors without aborting test loop early
      FlutterError.onError = (details) {
        collectedErrors.add(details.exceptionAsString());
      };

      try {
        for (final locale in locales) {
          for (final viewport in viewports) {
            tester.view.physicalSize = viewport.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            for (final entry in targetComponents.entries) {
              final widget = entry.value;

              await tester.pumpWidget(
                _buildTestHarness(
                  child: widget,
                  viewport: viewport,
                  locale: locale,
                ),
              );

              await tester.pump();
              try {
                await tester.pumpAndSettle(const Duration(milliseconds: 100));
              } catch (_) {
                // Bounded pump catches infinite spinners/animations gracefully
              }
            }
          }
        }
      } finally {
        FlutterError.onError = oldOnError;
      }

      if (collectedErrors.isNotEmpty) {
        debugPrint('\n========================================');
        debugPrint('UI AUDIT REPORT: ${collectedErrors.length} Layout Error(s) Found');
        debugPrint('========================================');
        for (var i = 0; i < collectedErrors.length; i++) {
          debugPrint('[Error #${i + 1}]:\n${collectedErrors[i]}\n');
        }
      }

      expect(
        collectedErrors,
        isEmpty,
        reason: 'Detected ${collectedErrors.length} RenderFlex / UI error(s) during multi-viewport and multi-locale audit.',
      );
    });
  });
}
