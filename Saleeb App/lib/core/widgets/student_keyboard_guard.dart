import 'package:flutter/material.dart';

/// Prevents student sessions from focusing editable controls, including the
/// selection-based bio and hobby editor. Staff and logged-out flows remain editable.
class StudentKeyboardGuard extends StatefulWidget {
  const StudentKeyboardGuard({
    required this.isStudent,
    required this.child,
    this.allowTextInput = false,
    super.key,
  });

  final bool isStudent;

  /// Exempts a narrow route (for example the forced password-change screen)
  /// from the student text-input lock.
  final bool allowTextInput;
  final Widget child;

  @override
  State<StudentKeyboardGuard> createState() => _StudentKeyboardGuardState();
}

class _StudentKeyboardGuardState extends State<StudentKeyboardGuard> {
  bool get _locked => widget.isStudent && !widget.allowTextInput;

  @override
  void didUpdateWidget(StudentKeyboardGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasLocked = oldWidget.isStudent && !oldWidget.allowTextInput;
    if (!wasLocked && _locked) {
      // Close a login field's IME when authentication changes into a student
      // session, before the student destination becomes interactive.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) FocusManager.instance.primaryFocus?.unfocus();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
        descendantsAreFocusable: !_locked,
        child: widget.child,
      );
}
