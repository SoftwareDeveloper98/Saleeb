import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/widgets/pill_tabs.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';

void main() {
  testWidgets('primary actions preserve a 48dp minimum target', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PrimaryButton(label: 'Continue', onPressed: () {}),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(PrimaryButton)).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter tabs expand for large text and stay within the viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 420),
            textScaler: TextScaler.linear(2),
          ),
          child: const Scaffold(
            body: PillTabs(
              labels: ['Posts', 'Reels', 'Events'],
              selected: 0,
              onChanged: _ignoreIndex,
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(PillTabs)).height, greaterThanOrEqualTo(96));
    expect(tester.takeException(), isNull);
  });
}

void _ignoreIndex(int _) {}
