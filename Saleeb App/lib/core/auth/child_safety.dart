import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Child-safety rules for communication. Students are minors, so:
///
/// * a student can chat privately only with staff;
/// * student-to-student conversations exist only as supervised groups that
///   include at least one staff member;
/// * staff can start a private chat with a student only with the
///   `chatWithStudents` permission (and inside their scope).
///
/// Evaluated in the repositories, not only in the UI.
abstract final class ChildSafety {
  static bool canStartPrivateChat({
    required AppUser from,
    required AppUser to,
  }) {
    if (from.id == to.id) return false;
    if (from.isStudent && to.isStudent) return false;
    if (from.isStudent && to.isStaff) return true;
    if (from.isStaff && to.isStudent) {
      return Rbac.can(
        from,
        Permission.chatWithStudents,
        classId: to.classId,
        familyId: to.familyId,
        churchId: to.churchId,
      );
    }
    return true; // staff <-> staff
  }

  /// A group with students must include a supervising staff member.
  static bool isGroupAllowed(Iterable<AppUser> members) {
    final hasStudent = members.any((m) => m.isStudent);
    final hasStaff = members.any((m) => m.isStaff);
    return !hasStudent || hasStaff;
  }

  /// Very small mock text filter (a real service must moderate server-side).
  static const _blocked = ['شتيمة', 'badword', 'spam-link'];

  static bool isTextAllowed(String text) {
    final lower = text.toLowerCase();
    return !_blocked.any(lower.contains);
  }
}
