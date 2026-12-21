import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

AppUser _u(UserRole r) => AppUser(id: 'u-${r.id}', role: r, fullName: r.id, displayName: r.id, phone: '0', gradeId: 'g1', familyId: 'f1', classIds: const ['c1']);

void main() {
  tearDown(Rbac.clearOverrides);

  test('students can never open the dashboard', () {
    final s = _u(UserRole.student);
    expect(Rbac.has(s, Permission.accessDashboard), isFalse);
    expect(Rbac.canAccessPath(s, '/dash'), isFalse);
    expect(Rbac.canAccessPath(s, '/dash/seasons'), isFalse);
  });

  test('every staff role reaches the overview', () {
    for (final r in [UserRole.servant, UserRole.assistantSecretary, UserRole.secretary, UserRole.admin]) {
      expect(Rbac.canAccessPath(_u(r), '/dash'), isTrue, reason: r.id);
    }
  });

  test('seasons, roles and app settings are admin only by default', () {
    for (final r in [UserRole.servant, UserRole.assistantSecretary, UserRole.secretary]) {
      expect(Rbac.canAccessPath(_u(r), '/dash/seasons'), isFalse, reason: r.id);
      expect(Rbac.canAccessPath(_u(r), '/dash/roles'), isFalse, reason: r.id);
      expect(Rbac.canAccessPath(_u(r), '/dash/app'), isFalse, reason: r.id);
    }
    final a = _u(UserRole.admin);
    expect(Rbac.canAccessPath(a, '/dash/seasons'), isTrue);
    expect(Rbac.canAccessPath(a, '/dash/roles'), isTrue);
  });

  test('admin overrides change access, are reversible and never touch admin/student', () {
    final sec = _u(UserRole.secretary);
    Rbac.setOverride(UserRole.secretary, Permission.manageSeasons, Scope.church);
    expect(Rbac.canAccessPath(sec, '/dash/seasons'), isTrue);
    Rbac.setOverride(UserRole.admin, Permission.manageSeasons, Scope.none);
    expect(Rbac.has(_u(UserRole.admin), Permission.manageSeasons), isTrue);
    Rbac.setOverride(UserRole.student, Permission.accessDashboard, Scope.all);
    expect(Rbac.has(_u(UserRole.student), Permission.accessDashboard), isFalse);
    Rbac.clearOverrides();
    expect(Rbac.canAccessPath(sec, '/dash/seasons'), isFalse);
  });

  test('overrides survive a JSON round trip', () {
    Rbac.setOverride(UserRole.servant, Permission.viewAnalytics, Scope.none);
    final json = Rbac.overridesToJson();
    Rbac.clearOverrides();
    Rbac.restoreOverrides(json);
    expect(Rbac.scopeOf(UserRole.servant, Permission.viewAnalytics), Scope.none);
    expect(Rbac.canAccessPath(_u(UserRole.servant), '/dash/analytics'), isFalse);
  });

  test('scope narrows from church to classes to family for the same permission', () {
    expect(Rbac.scopeOf(UserRole.secretary, Permission.accessDashboard), Scope.family);
    expect(Rbac.scopeOf(UserRole.assistantSecretary, Permission.accessDashboard), Scope.classes);
    expect(Rbac.scopeOf(UserRole.servant, Permission.accessDashboard), Scope.classes);
  });

  group('custom roles', () {
    test('a custom role replaces the built-in table for its holders only', () {
      Rbac.clearCustom();
      Rbac.saveCustomRole(const CustomRole(id: 'R1', nameAr: 'a', nameEn: 'Shop lead', baseRole: UserRole.servant, scopes: {Permission.accessDashboard: Scope.church, Permission.manageSeasons: Scope.church}));
      final holder = _u(UserRole.servant);
      final other = AppUser(id: 'other', role: UserRole.servant, fullName: 'o', displayName: 'o', phone: '0');
      expect(Rbac.has(holder, Permission.manageSeasons), isFalse);
      Rbac.assignCustomRole(holder.id, 'R1');
      expect(Rbac.has(holder, Permission.manageSeasons), isTrue);
      expect(Rbac.canAccessPath(holder, '/dash/seasons'), isTrue);
      expect(Rbac.has(holder, Permission.takeAttendance), isFalse);
      expect(Rbac.has(other, Permission.manageSeasons), isFalse);
      expect(Rbac.has(other, Permission.takeAttendance), isTrue);
      Rbac.clearCustom();
    });

    test('admin and students can never get a custom role', () {
      Rbac.clearCustom();
      Rbac.saveCustomRole(const CustomRole(id: 'R2', nameAr: 'x', nameEn: 'x', baseRole: UserRole.servant, scopes: {}));
      final admin = _u(UserRole.admin);
      Rbac.assignCustomRole(admin.id, 'R2');
      expect(Rbac.has(admin, Permission.manageRoles), isTrue);
      final student = _u(UserRole.student);
      Rbac.assignCustomRole(student.id, 'R2');
      expect(Rbac.has(student, Permission.accessDashboard), isFalse);
      Rbac.clearCustom();
    });

    test('a role in use cannot be deleted; JSON round trip keeps assignments', () {
      Rbac.clearCustom();
      Rbac.saveCustomRole(const CustomRole(id: 'R3', nameAr: 'a', nameEn: 'b', baseRole: UserRole.secretary, scopes: {Permission.accessDashboard: Scope.family}));
      Rbac.assignCustomRole('u1', 'R3');
      expect(Rbac.deleteCustomRole('R3'), isFalse);
      final json = Rbac.customToJson();
      Rbac.clearCustom();
      Rbac.restoreCustom(json);
      expect(Rbac.customRoleOf('u1')?.baseRole, UserRole.secretary);
      Rbac.assignCustomRole('u1', null);
      expect(Rbac.deleteCustomRole('R3'), isTrue);
      Rbac.clearCustom();
    });
  });
}
