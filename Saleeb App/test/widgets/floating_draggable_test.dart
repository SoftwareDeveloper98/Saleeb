import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/widgets/floating_draggable.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: SizedBox(width: 400, height: 800, child: child)));

void main() {
  setUp(FloatingPosStore.clearMemory);

  testWidgets('drags in every direction and stays inside the area', (t) async {
    var taps = 0;
    await t.pumpWidget(_host(FloatingDraggable(
      storageKey: 'k',
      defaultPos: (a, c) => const FloatingPos(1, 1),
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => taps++, child: const SizedBox(key: Key('w'), width: 80, height: 80)),
    )));
    final start = t.getTopLeft(find.byKey(const Key('w')));
    expect(start.dx, 320);
    await t.drag(find.byKey(const Key('w')), const Offset(-500, -2000));
    await t.pump();
    final top = t.getTopLeft(find.byKey(const Key('w')));
    expect(top.dx, 0);
    expect(top.dy, 0);
    await t.tap(find.byKey(const Key('w')));
    expect(taps, 1);
    expect(FloatingPosStore.read('k')!.fy, 0);
  });

  testWidgets('presenter calls onExited after the exit animation', (t) async {
    var exited = 0;
    Widget build(bool v) => _host(PromoPresenter(visible: v, onExited: () => exited++, child: const SizedBox(width: 10, height: 10)));
    await t.pumpWidget(build(true));
    await t.pumpAndSettle();
    await t.pumpWidget(build(false));
    expect(exited, 0);
    await t.pumpAndSettle();
    expect(exited, 1);
    await t.pumpWidget(build(false));
    await t.pumpAndSettle();
    expect(exited, 1);
  });
}
