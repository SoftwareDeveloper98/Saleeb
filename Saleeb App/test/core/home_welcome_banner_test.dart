import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/widgets/home_welcome_banner.dart';

void main() {
  group('HomeWelcomeBanner', () {
    testWidgets('fits narrow phone layouts and exposes labeled actions', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                HomeWelcomeBanner(
                  avatar: const CircleAvatar(child: Icon(Icons.person)),
                  greeting: 'Welcome, Mina',
                  message: 'A little progress adds up.',
                  actions: [
                    HomeWelcomeIconAction(
                      icon: Icons.notifications_outlined,
                      label: 'Notifications',
                      badge: 3,
                      onPressed: () {},
                    ),
                    const Chip(label: Text('120 points')),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Welcome, Mina'), findsOneWidget);
      expect(find.bySemanticsLabel('Notifications'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('remains usable with large accessibility text', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 700),
              textScaler: TextScaler.linear(1.8),
            ),
            child: Scaffold(
              body: ListView(
                children: [
                  HomeWelcomeBanner(
                    avatar: const CircleAvatar(child: Icon(Icons.person)),
                    greeting: 'Welcome, Mina',
                    message: 'A little progress adds up. Pick up where you left off.',
                    actions: [
                      HomeWelcomeIconAction(
                        icon: Icons.notifications_outlined,
                        label: 'Notifications',
                        onPressed: () {},
                      ),
                      const Chip(label: Text('120 points')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
