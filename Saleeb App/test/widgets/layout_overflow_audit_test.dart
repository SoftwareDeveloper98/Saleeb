import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/presentation/student/category_banner_carousel.dart';
import 'package:saleeb_app/features/shop/presentation/student/offer_banner.dart';

void main() {
  const profiles = <_Profile>[
    _Profile('small phone', Size(320, 568), 1),
    _Profile('small phone, large text', Size(320, 568), 1.5),
    _Profile('phone, very large text', Size(390, 844), 2),
    _Profile('tablet, large text', Size(800, 1200), 1.5),
  ];

  for (final profile in profiles) {
    for (final locale in AppLocales.supported) {
      testWidgets(
        'promotional cards fit ${profile.name} in ${locale.languageCode}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = profile.size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);

          for (final widget in _widgets(locale)) {
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light,
                locale: locale,
                supportedLocales: AppLocales.supported,
                localizationsDelegates: [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                home: MediaQuery(
                  data: MediaQueryData(
                    size: profile.size,
                    textScaler: TextScaler.linear(profile.textScale),
                  ),
                  child: Scaffold(
                    body: SafeArea(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: widget,
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: widget.runtimeType.toString());
          }
        },
      );
    }
  }
}

class _Profile {
  const _Profile(this.name, this.size, this.textScale);

  final String name;
  final Size size;
  final double textScale;
}

List<Widget> _widgets(Locale locale) {
  final arabic = locale.languageCode == 'ar';
  final product = ShopProduct(
    id: 'layout-audit-product',
    familyId: 'layout-audit-family',
    nameAr: 'منتج طويل الاسم يناسب اختبار تخطيط البطاقات',
    nameEn: 'A long product name for the responsive card layout audit',
    descAr: 'وصف إضافي طويل لاختبار عدم تجاوز المساحة المتاحة عند تكبير الخط.',
    descEn: 'Supporting product details that should not overflow a compact card.',
    categoryId: 'layout-audit-category',
    price: 720,
    status: ProductStatus.active,
  );
  final banner = CategoryBanner(
    id: 'layout-audit-banner',
    familyId: product.familyId,
    categoryId: product.categoryId,
    titleAr: 'عروض مميزة للأسرة',
    titleEn: 'Featured offers for the family',
    subtitleAr: 'منتجات مختارة بعناية',
    subtitleEn: 'A selection of hand-picked products',
    autoPlay: false,
    showCountdown: false,
    cta: BannerCta.none,
  );
  final view = BannerView(
    banner,
    [BannerItem(product, const PriceQuote(unit: 720, regular: 720))],
  );

  return [
    CategoryBannerSection(
      view: view,
      currency: const ShopCurrency(nameAr: 'ستافرو', nameEn: 'Stafros'),
      onCta: (_) {},
    ),
    ShopOfferBanner(
      title: arabic
          ? 'عروض لفترة محدودة لجميع أفراد الأسرة'
          : 'Limited-time offers for everyone in the family',
      preview: true,
      showCountdown: true,
      showViewAll: true,
    ),
  ];
}
