import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/widgets/saleeb_bottom_nav.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';

void main() {
  group('responsive layout primitives', () {
    testWidgets('responsive viewport uses available width on phones', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: ResponsiveViewport(child: SizedBox.expand(key: Key('content')))),
      ));

      expect(tester.getSize(find.byKey(const Key('content'))).width, 320);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mobile navigation hides labels before they crowd five tabs', (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          bottomNavigationBar: SaleebBottomNav(
            items: const [
              NavItemData(icon: Icons.home, label: 'Home'),
              NavItemData(icon: Icons.groups, label: 'Students'),
              NavItemData(icon: Icons.qr_code, label: 'Attendance'),
              NavItemData(icon: Icons.notifications, label: 'Notifications'),
              NavItemData(icon: Icons.person, label: 'Profile'),
            ],
            currentIndex: 0,
            onTap: (_) {},
          ),
        ),
      ));

      expect(find.text('Students'), findsNothing);
      expect(find.bySemanticsLabel('Students'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('bottom navigation preserves screen-reader labels with large text', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844), textScaler: TextScaler.linear(2)),
          child: Scaffold(
            bottomNavigationBar: SaleebBottomNav(
              items: const [
                NavItemData(icon: Icons.home, label: 'Home'),
                NavItemData(icon: Icons.groups, label: 'Students'),
                NavItemData(icon: Icons.qr_code, label: 'Attendance'),
                NavItemData(icon: Icons.notifications, label: 'Notifications'),
                NavItemData(icon: Icons.person, label: 'Profile'),
              ],
              currentIndex: 1,
              onTap: (_) {},
            ),
          ),
        ),
      ));

      expect(find.bySemanticsLabel('Students'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('buttons grow with large text instead of clipping to fixed height', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(320, 700), textScaler: TextScaler.linear(2)),
          child: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 280,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  PrimaryButton(label: 'Continue to the next screen', onPressed: null),
                  SizedBox(height: 8),
                  SecondaryButton(label: 'Cancel and return', onPressed: null),
                ]),
              ),
            ),
          ),
        ),
      ));

      expect(tester.takeException(), isNull);
    });
  });
}
