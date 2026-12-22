import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/password_strength_indicator.dart';
import 'package:saleeb_app/core/widgets/saleeb_bottom_nav.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/stafro_chip.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/core/widgets/osrety_brand.dart';
import 'package:saleeb_app/features/settings/presentation/diagnostics_screen.dart';
import 'package:saleeb_app/features/placeholder/presentation/pages/coming_soon_page.dart';

void main() {
  const viewports = <_Viewport>[
    _Viewport('compact mobile', Size(320, 568)),
    _Viewport('compact mobile large text', Size(320, 568), textScale: 1.5),
    _Viewport('standard mobile', Size(390, 844)),
    _Viewport('tablet', Size(800, 1200)),
  ];
  const locales = <Locale>[AppLocales.en, AppLocales.ar];

  for (final viewport in viewports) {
    for (final locale in locales) {
      testWidgets(
        'shared UI fits ${viewport.name} in ${locale.languageCode}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = viewport.size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);

          final components = _auditComponents(locale);
          for (final component in components) {
            await tester.pumpWidget(
              _auditApp(
                locale: locale,
                viewport: viewport,
                component: component,
              ),
            );
            await tester.pump(const Duration(milliseconds: 250));

            expect(
              find.byType(component.widget.runtimeType),
              findsOneWidget,
              reason: '${component.name} did not render',
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '${component.name} at ${viewport.name} '
                  '(${locale.languageCode})',
            );
          }
        },
      );
    }
  }
}

class _Viewport {
  const _Viewport(this.name, this.size, {this.textScale = 1});

  final String name;
  final Size size;
  final double textScale;
}

class _AuditComponent {
  const _AuditComponent(this.name, this.widget, {this.fullScreen = false});

  final String name;
  final Widget widget;
  final bool fullScreen;
}

List<_AuditComponent> _auditComponents(Locale locale) {
  final isArabic = locale.languageCode == 'ar';
  final items = [
    NavItemData(
      icon: Icons.home_rounded,
      label: isArabic ? 'الرئيسية' : 'Home',
    ),
    NavItemData(
      icon: Icons.video_library_rounded,
      label: isArabic ? 'الفيديوهات' : 'Videos',
      badge: 12,
    ),
    NavItemData(
      icon: Icons.person_rounded,
      label: isArabic ? 'حسابي' : 'Account',
    ),
  ];

  return [
    _AuditComponent(
      'ComingSoonPage',
      ComingSoonPage(title: isArabic ? 'خدمات الأسرة' : 'Family services'),
      fullScreen: true,
    ),
    const _AuditComponent(
      'DiagnosticsScreen',
      DiagnosticsScreen(),
      fullScreen: true,
    ),
    _AuditComponent(
      'EmptyState',
      EmptyState(
        icon: Icons.inbox_outlined,
        title: isArabic ? 'لا توجد عناصر بعد' : 'Nothing here yet',
        message: isArabic
            ? 'ستظهر العناصر الجديدة هنا عند توفرها.'
            : 'New items will appear here when available.',
      ),
    ),
    _AuditComponent(
      'SaleebBottomNav',
      SaleebBottomNav(items: items, currentIndex: 0, onTap: (_) {}),
      fullScreen: true,
    ),
    _AuditComponent(
      'PasswordStrengthIndicator',
      const PasswordStrengthIndicator(password: 'StrongPass123!'),
    ),
    const _AuditComponent('StavroChip', StafroChip(amount: 1250)),
    _AuditComponent(
      'SaleebCard',
      SaleebCard(
        child: Text(
          isArabic
              ? 'مساحة آمنة للطلاب والخدام تجمع الأسرة على المحبة والانتماء.'
              : 'A welcoming space where students and servants belong together.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
    _AuditComponent(
      'PrimaryButton',
      PrimaryButton(
        label: isArabic ? 'متابعة إلى الخطوة التالية' : 'Continue to the next step',
        icon: Icons.arrow_forward_rounded,
        onPressed: () {},
      ),
    ),
    _AuditComponent(
      'SecondaryButton',
      SecondaryButton(
        label: isArabic ? 'العودة إلى الصفحة السابقة' : 'Go back to the previous page',
        icon: Icons.arrow_back_rounded,
        onPressed: () {},
      ),
    ),
    const _AuditComponent(
      'OsretyBrand',
      OsretyBrand(scale: 0.72, showIcon: true, showDescription: true),
    ),
    _AuditComponent(
      'UserAvatar',
      UserAvatar(name: isArabic ? 'مينا جرجس' : 'Mina Girgis', radius: 30),
    ),
    _AuditComponent(
      'GoldPill',
      GoldPill(
        isArabic ? 'مساحة الأسرة والخدمات' : 'Family community and services',
      ),
    ),
  ];
}

Widget _auditApp({
  required Locale locale,
  required _Viewport viewport,
  required _AuditComponent component,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    locale: locale,
    supportedLocales: AppLocales.supported,
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: MediaQuery(
      data: MediaQueryData(
        size: viewport.size,
        textScaler: TextScaler.linear(viewport.textScale),
      ),
      child: Builder(
        builder: (context) {
          if (component.name == 'SaleebBottomNav') {
            return Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: component.widget,
            );
          }
          if (component.fullScreen) return component.widget;

          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: viewport.size.width - 32,
                    child: component.widget,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
