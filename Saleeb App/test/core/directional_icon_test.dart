import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';

void main() {
  testWidgets('mirrors a directional icon in RTL and keeps its base glyph LTR', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.rtl,
      child: DirectionalIcon(Icons.arrow_back),
    ));

    final transform = tester.widget<Transform>(find.byType(Transform));
    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(transform.transform.storage[0], -1.0);
    expect(icon.textDirection, TextDirection.ltr);
  });

  testWidgets('does not mirror a directional icon in LTR', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: DirectionalIcon(Icons.arrow_back),
    ));

    final transform = tester.widget<Transform>(find.byType(Transform));
    expect(transform.transform.storage[0], 1.0);
  });
}
