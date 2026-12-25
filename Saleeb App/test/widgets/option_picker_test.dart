import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/widgets/saleeb_text_field.dart';

Widget _host(Widget child) => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocales.supported,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('showOptionPicker filters options and disposes controller cleanly without throwing', (tester) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              selected = await showOptionPicker(
                context,
                title: 'Select Item',
                options: const [
                  (id: '1', label: 'Apple'),
                  (id: '2', label: 'Banana'),
                  (id: '3', label: 'Cherry'),
                ],
              );
            },
            child: const Text('Open Picker'),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Open Picker'));
    await tester.pumpAndSettle();

    expect(find.text('Select Item'), findsOneWidget);
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Banana'), findsOneWidget);

    // Type in search field
    await tester.enterText(find.byType(TextField), 'Ban');
    await tester.pumpAndSettle();

    expect(find.text('Apple'), findsNothing);
    expect(find.text('Banana'), findsOneWidget);

    // Tap Banana
    await tester.tap(find.text('Banana'));
    await tester.pumpAndSettle();

    expect(selected, equals('2'));
    expect(tester.takeException(), isNull);
  });
}
