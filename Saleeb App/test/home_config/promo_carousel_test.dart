import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/presentation/promo_carousel.dart';

void main() {
  testWidgets('compact RTL banner avoids bottom overflow with large text', (
    tester,
  ) async {
    const viewport = Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = viewport;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const item = HomeItem(
      id: 'promo-overflow-regression',
      titleAr: 'مساحة الأسرة والخدمات لكل الطلاب والخدام',
      subtitleAr: 'أنشطة واجتماعات ومحتوى يجمعنا',
      descAr: 'تابع آخر الأخبار والفعاليات والفرص المتاحة في أسرتي.',
      ctaAr: 'اكتشف المزيد الآن',
      route: '/community',
      occasion: 'christmasFast',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('ar'),
        supportedLocales: AppLocales.supported,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: MediaQuery(
          data: const MediaQueryData(
            size: viewport,
            // Stress the compact layout beyond typical default accessibility
            // sizing so both the title and CTA must fit the banner height.
            textScaler: TextScaler.linear(2.5),
          ),
          child: const Center(
            child: SizedBox(
              width: 379.4,
              height: 126.5,
              child: BannerCard(
                item: item,
                ar: true,
                nav: _ignoreNavigation,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BannerCard), findsOneWidget);
    expect(find.text(item.titleAr), findsOneWidget);
    expect(find.text(item.ctaAr), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _ignoreNavigation(String? route) {}
