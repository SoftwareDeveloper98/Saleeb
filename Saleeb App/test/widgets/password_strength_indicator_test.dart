import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/l10n/translations_ar.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';
import 'package:saleeb_app/core/widgets/password_strength_indicator.dart';

Widget _host(String password, {Locale locale = const Locale('en')}) =>
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocales.supported,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: PasswordStrengthIndicator(password: password)),
    );

int _activeBars(WidgetTester tester) {
  return tester
      .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
      .where((container) {
        final decoration = container.decoration;
        return decoration is BoxDecoration &&
            decoration.color != AppColors.lavender;
      })
      .length;
}

void main() {
  testWidgets('labels each strength level and fills matching bars', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      final cases = <(String, String, int)>[
        ('abc', enStrings['auth.passwordStrength.weak']!, 1),
        ('abcdefg1', enStrings['auth.passwordStrength.fair']!, 2),
        ('Abcdefg1', enStrings['auth.passwordStrength.good']!, 3),
        ('Abcdefg1!', enStrings['auth.passwordStrength.strong']!, 4),
      ];
      for (final (password, label, bars) in cases) {
        await tester.pumpWidget(_host(password));
        await tester.pump();
        expect(find.text(label), findsOneWidget, reason: password);
        expect(_activeBars(tester), bars, reason: password);
        final semanticsLabel = enStrings['auth.passwordStrength.label']!
            .replaceAll('{level}', label);
        expect(find.bySemanticsLabel(semanticsLabel), findsOneWidget);
      }
    } finally {
      handle.dispose();
    }
  });

  testWidgets('uses Arabic labels under the Arabic locale', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(_host('Abcdefg1', locale: AppLocales.ar));
      await tester.pump();
      expect(
        find.text(arStrings['auth.passwordStrength.good']!),
        findsOneWidget,
      );
      final semanticsLabel = arStrings['auth.passwordStrength.label']!
          .replaceAll('{level}', arStrings['auth.passwordStrength.good']!);
      expect(find.bySemanticsLabel(semanticsLabel), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });
}
