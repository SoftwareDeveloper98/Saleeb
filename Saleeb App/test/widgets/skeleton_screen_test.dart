import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';

void main() {
  testWidgets('page skeleton fits a short bounded viewport without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(height: 240, child: SkeletonScreen()),
      ),
    );

    expect(find.byType(SkeletonBox), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
