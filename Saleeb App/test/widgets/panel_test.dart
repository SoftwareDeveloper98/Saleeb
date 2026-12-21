import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';

void main() {
  testWidgets('tappable list tiles inside a Panel paint on its surface (no ListTile background warning)', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Panel(
          title: 'Recent students',
          child: Column(children: [
            ListTile(dense: true, contentPadding: EdgeInsets.zero, title: const Text('Mina'), onTap: () {}),
            SwitchListTile(dense: true, value: true, onChanged: (_) {}, title: const Text('On')),
          ]),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Mina'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('column chart fits its box at text scale $scale', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const Scaffold(
            body: SizedBox(
              width: 360,
              child: ColumnChart(entries: [MapEntry('السبت', 12), MapEntry('الأحد', 30), MapEntry('الاثنين', 0)]),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
    });
  }
}
