import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/widgets/student_keyboard_guard.dart';

void main() {
  testWidgets('student cannot focus an editable field or open the keyboard', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    var buttonPressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: StudentKeyboardGuard(
          isStudent: true,
          child: Scaffold(
            body: Column(
              children: [
                TextField(focusNode: focusNode),
                ElevatedButton(
                  onPressed: () => buttonPressed = true,
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.text('Continue'));
    expect(buttonPressed, isTrue);
  });

  testWidgets('switching into a student session closes an open keyboard', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    late StateSetter updateHarness;
    var isStudent = false;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            updateHarness = setState;
            return StudentKeyboardGuard(
              isStudent: isStudent,
              child: Scaffold(body: TextField(focusNode: focusNode)),
            );
          },
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    updateHarness(() => isStudent = true);
    await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('non-student screens keep their normal editable fields', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: StudentKeyboardGuard(
          isStudent: false,
          child: Scaffold(body: TextField(focusNode: focusNode)),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });
}
