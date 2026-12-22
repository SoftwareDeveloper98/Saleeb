import 'package:flutter/material.dart';

/// Prevents student sessions from focusing editable controls, including the
/// selection-based bio and hobby editor. Staff and logged-out flows remain editable.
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
