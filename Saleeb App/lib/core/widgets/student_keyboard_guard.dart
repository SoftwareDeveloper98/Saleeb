import 'package:flutter/material.dart';

/// Prevents student sessions from focusing editable controls, so the software
/// keyboard cannot open and typed text cannot be entered anywhere in the app.
/// Touch interaction and semantic actions on non-editable controls still work.
class StudentKeyboardGuard extends StatefulWidget {
  const StudentKeyboardGuard({
    required this.isStudent,
    required this.child,
    super.key,
  });

  final bool isStudent;
  final Widget child;

  @override
  State<StudentKeyboardGuard> createState() => _StudentKeyboardGuardState();
}

class _StudentKeyboardGuardState extends State<StudentKeyboardGuard> {
  @override
  void didUpdateWidget(StudentKeyboardGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isStudent && widget.isStudent) {
      // Close a login field's IME when authentication changes into a student
      // session, before the student destination becomes interactive.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) FocusManager.instance.primaryFocus?.unfocus();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
        descendantsAreFocusable: !widget.isStudent,
        child: widget.child,
      );
}
