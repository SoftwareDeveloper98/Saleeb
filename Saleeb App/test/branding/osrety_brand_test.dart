import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/l10n/translations_ar.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';
import 'package:saleeb_app/core/widgets/osrety_brand.dart';

void main() {
  Future<void> pumpBrand(WidgetTester tester, Locale locale) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      locale: locale,
      supportedLocales: AppLocales.supported,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const Scaffold(
        body: OsretyBrand(showDescription: true),
      ),
    ));
    await tester.pump();
  }

  testWidgets('shows the bilingual Osrety identity and English positioning', (tester) async {
    await pumpBrand(tester, AppLocales.en);
    expect(find.text('Osrety'), findsOneWidget);
    expect(find.text('أسرتي'), findsOneWidget);
    expect(find.text('“My family”'), findsOneWidget);
    expect(find.text(enStrings['app.description']!), findsOneWidget);
  });

  testWidgets('keeps the identity and description localized in Arabic', (tester) async {
    await pumpBrand(tester, AppLocales.ar);
    expect(find.text('Osrety'), findsOneWidget);
    expect(find.text('أسرتي'), findsOneWidget);
    expect(find.text('“My family”'), findsOneWidget);
    expect(find.text(arStrings['app.description']!), findsOneWidget);
  });
}
