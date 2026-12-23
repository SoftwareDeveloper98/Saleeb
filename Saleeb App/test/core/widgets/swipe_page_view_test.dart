import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/widgets/swipe_page_view.dart';

void main() {
  group('SwipePageView', () {
    testWidgets('horizontal swipe updates the selected branch', (tester) async {
      _setPhoneViewport(tester);
      await tester.pumpWidget(const _SwipeHarness());

      await tester.drag(
        find.byKey(const Key('swipe-page-view')),
        const Offset(-320, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selected tab: 1'), findsOneWidget);
    });

    testWidgets('branch navigation state survives swiping away and back', (
      tester,
    ) async {
      _setPhoneViewport(tester);
      await tester.pumpWidget(const _SwipeHarness());
      await tester.tap(find.byKey(const Key('increment-first')));
      await tester.pump();
      expect(find.text('Count: 1'), findsOneWidget);

      await tester.drag(
        find.byKey(const Key('swipe-page-view')),
        const Offset(-320, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Selected tab: 1'), findsOneWidget);

      await tester.drag(
        find.byKey(const Key('swipe-page-view')),
        const Offset(320, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selected tab: 0'), findsOneWidget);
      expect(find.text('Count: 1'), findsOneWidget);
    });

    testWidgets('external tab selection jumps directly to the requested page', (tester) async {
      _setPhoneViewport(tester);
      await tester.pumpWidget(const _SwipeHarness());

      await tester.tap(find.byKey(const Key('select-third')));
      await tester.pump();

      expect(find.text('Selected tab: 2'), findsOneWidget);
      expect(tester.getCenter(find.text('Third branch')).dx, closeTo(195, 1));
    });
  });
}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _SwipeHarness extends StatefulWidget {
  const _SwipeHarness();

  @override
  State<_SwipeHarness> createState() => _SwipeHarnessState();
}

class _SwipeHarnessState extends State<_SwipeHarness> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Text('Selected tab: $_selectedIndex'),
            Expanded(
              child: SwipePageView(
                currentIndex: _selectedIndex,
                onPageChanged: (index) => setState(() => _selectedIndex = index),
                children: [
                  const _CounterBranch(key: Key('first-branch')),
                  const ColoredBox(
                    color: Colors.blue,
                    child: Center(child: Text('Second branch')),
                  ),
                  const ColoredBox(
                    color: Colors.green,
                    child: Center(child: Text('Third branch')),
                  ),
                ],
              ),
            ),
            TextButton(
              key: const Key('select-third'),
              onPressed: () => setState(() => _selectedIndex = 2),
              child: const Text('Select third'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterBranch extends StatefulWidget {
  const _CounterBranch({super.key});

  @override
  State<_CounterBranch> createState() => _CounterBranchState();
}

class _CounterBranchState extends State<_CounterBranch> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.red,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Count: $_count'),
            IconButton(
              key: const Key('increment-first'),
              onPressed: () => setState(() => _count++),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
    );
  }
}
