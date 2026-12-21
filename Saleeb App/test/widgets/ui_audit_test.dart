import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/stafro_chip.dart';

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
}
