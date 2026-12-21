import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/auth/child_safety.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

AppUser _u(String id, UserRole r, {List<String> classIds = const [], String? classId}) => AppUser(
  id: id,
  role: r,
  fullName: 'a b',
  displayName: 'a',
  phone: '1',
  classIds: classIds,
  classId: classId,
  familyId: 'FAM-001',
  churchId: 'CH-001',
);

void main() {
  final student = _u('STU-1', UserRole.student, classId: 'C1');
  final servant = _u('SRV-1', UserRole.servant, classIds: ['C1']);
  final secretary = _u('SRV-3', UserRole.secretary);
  final admin = _u('SRV-5', UserRole.admin);

  test('students cannot manage or view other students', () {
    expect(Rbac.has(student, Permission.viewStudents), isFalse);
    expect(Rbac.has(student, Permission.manageEvents), isFalse);
    // Students do not publish by default; an explicit grant is required (see community tests).
    expect(Rbac.has(student, Permission.createPost), isFalse);
    expect(Rbac.has(student, Permission.uploadReel), isFalse);
  });

  test('servants are limited to their classes', () {
    expect(Rbac.can(servant, Permission.viewStudents, classId: 'C1'), isTrue);
    expect(Rbac.can(servant, Permission.viewStudents, classId: 'C2'), isFalse);
    expect(Rbac.has(servant, Permission.manageFamilies), isFalse);
  });

  test('secretary manages their own family only; admin everything', () {
    expect(Rbac.can(secretary, Permission.manageEvents, familyId: 'FAM-001', churchId: 'CH-001'), isTrue);
    expect(Rbac.can(secretary, Permission.manageEvents, familyId: 'FAM-002', churchId: 'CH-001'), isFalse);
    expect(Rbac.can(secretary, Permission.viewStudents, familyId: 'FAM-002', churchId: 'CH-001'), isFalse);
    expect(Rbac.has(secretary, Permission.manageFamilies), isFalse);
    expect(Rbac.has(secretary, Permission.manageOrg), isTrue);
    expect(Rbac.can(admin, Permission.manageShop, churchId: 'CH-999'), isTrue);
  });

  test('path guard follows the matrix', () {
    expect(Rbac.canAccessPath(servant, '/staff/students'), isTrue);
    expect(Rbac.canAccessPath(servant, '/staff/families'), isFalse);
    expect(Rbac.canAccessPath(secretary, '/staff/families/FAM-001'), isTrue);
    expect(Rbac.canAccessPath(student, '/shared/events'), isTrue);
  });

  group('child safety', () {
    test('students cannot start private chats with students', () {
      expect(ChildSafety.canStartPrivateChat(from: student, to: _u('STU-2', UserRole.student)), isFalse);
    });

    test('servants may only message students in scope', () {
      expect(ChildSafety.canStartPrivateChat(from: servant, to: student), isTrue);
      expect(ChildSafety.canStartPrivateChat(from: servant, to: _u('STU-9', UserRole.student, classId: 'C9')), isFalse);
    });

    test('groups with students need a staff member', () {
      expect(ChildSafety.isGroupAllowed([student, _u('STU-2', UserRole.student)]), isFalse);
      expect(ChildSafety.isGroupAllowed([student, servant]), isTrue);
    });
  });
}
