import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';

AppUser u(UserRole r, {String? family = 'FAM-001'}) => AppUser(id: 'x', role: r, fullName: 'x', displayName: 'x', phone: '0', familyId: family, churchId: 'CH-001');

void main() {
  group('hierarchy', () {
    test('ranks run admin > secretary > assistant > servant > student', () {
      expect(roleRank(UserRole.admin) > roleRank(UserRole.secretary), isTrue);
      expect(roleRank(UserRole.secretary) > roleRank(UserRole.assistantSecretary), isTrue);
      expect(roleRank(UserRole.assistantSecretary) > roleRank(UserRole.servant), isTrue);
      expect(roleRank(UserRole.servant) > roleRank(UserRole.student), isTrue);
    });

    test('family roles exclude admin', () {
      expect(familyRoles.contains(UserRole.admin), isFalse);
      expect(familyRoles.length, equals(4));
    });
  });

  group('member management scope', () {
    test('admin manages any family; secretary and assistant only their own', () {
      expect(Rbac.can(u(UserRole.admin), Permission.manageFamilyMembers, familyId: 'FAM-002', churchId: 'CH-001'), isTrue);
      expect(Rbac.can(u(UserRole.secretary), Permission.manageFamilyMembers, familyId: 'FAM-001', churchId: 'CH-001'), isTrue);
      expect(Rbac.can(u(UserRole.secretary), Permission.manageFamilyMembers, familyId: 'FAM-002', churchId: 'CH-001'), isFalse);
      expect(Rbac.has(u(UserRole.assistantSecretary), Permission.manageFamilyMembers), isFalse);
    });

    test('servants and students cannot manage members', () {
      expect(Rbac.can(u(UserRole.servant), Permission.manageFamilyMembers, familyId: 'FAM-001', churchId: 'CH-001'), isFalse);
      expect(Rbac.can(u(UserRole.student), Permission.manageFamilyMembers, familyId: 'FAM-001', churchId: 'CH-001'), isFalse);
    });

    test('only admin has the widest scope for creating/deleting families', () {
      expect(Rbac.scopeFor(u(UserRole.admin), Permission.manageFamilies), equals(Scope.all));
      expect(Rbac.scopeFor(u(UserRole.secretary), Permission.manageFamilies) == Scope.all, isFalse);
    });
  });

  test('stats totals', () {
    const s = FamilyStats(secretaries: 1, assistants: 2, servants: 3, students: 10);
    expect(s.members, equals(16));
  });
}
