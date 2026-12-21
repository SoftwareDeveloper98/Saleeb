import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';

AppUser _u(String id, UserRole role) => AppUser(id: id, fullName: id, displayName: id, role: role);

void main() {
  final admin = _u('A1', UserRole.admin);
  final admin2 = _u('A2', UserRole.admin);
  final sec = _u('S1', UserRole.secretary);

  test('only an admin can select a family', () {
    final c = FamilyContext();
    c.select(sec, 'FAM-001');
    expect(c.selectedFor(sec), isNull);
    c.select(admin, 'FAM-001');
    expect(c.selectedFor(admin), 'FAM-001');
  });

  test('another account never inherits the selection', () {
    final c = FamilyContext()..select(admin, 'FAM-001');
    expect(c.selectedFor(admin2), isNull);
    expect(c.selectedFor(sec), isNull);
    expect(c.selectedFor(null), isNull);
  });

  test('null means all families; clear forgets everything', () {
    final c = FamilyContext()..select(admin, 'FAM-001');
    c.saveQuery(admin, 'students', const AccountQuery(search: 'x'));
    expect(c.queryFor(admin, 'students').search, 'x');
    c.select(admin, null);
    expect(c.selectedFor(admin), isNull);
    expect(c.queryFor(admin, 'students').search, '');
    c.select(admin, 'FAM-002');
    expect(c.queryFor(admin, 'students').search, '');
    c.clear();
    expect(c.selectedFor(admin), isNull);
  });

  test('filters are remembered per family and section', () {
    final c = FamilyContext()..select(admin, 'FAM-001');
    c.saveQuery(admin, 'students', const AccountQuery(search: 'a'));
    c.select(admin, 'FAM-002');
    c.saveQuery(admin, 'students', const AccountQuery(search: 'b'));
    c.select(admin, 'FAM-001');
    expect(c.queryFor(admin, 'students').search, 'a');
    expect(c.queryFor(admin, 'servants').search, '');
  });
}
