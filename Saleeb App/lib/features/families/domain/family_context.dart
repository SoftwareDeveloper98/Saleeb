import 'package:flutter/foundation.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// The family the admin is currently working in, plus the last filters used
/// there, so opening a person and coming back keeps the place.
///
/// This is a **usability** aid only. It is never a security input: every
/// repository call re-derives what the signed-in user may reach, and a
/// non-admin never has a selected family at all. The state belongs to one
/// account: another user (or no user) always reads `null`, so nothing from a
/// previous session shows after signing in as someone else.
class FamilyContext extends ChangeNotifier {
  String? _ownerId;
  String? _familyId;
  final Map<String, AccountQuery> _queries = {};

  /// The selected family for [user], or `null` (all families / not an admin).
  String? selectedFor(AppUser? user) {
    if (user == null || user.role != UserRole.admin || user.id != _ownerId) return null;
    return _familyId;
  }

  /// Admin only; any other caller is ignored. `null` = All families.
  void select(AppUser user, String? familyId) {
    if (user.role != UserRole.admin) return;
    if (_ownerId == user.id && _familyId == familyId) return;
    _ownerId = user.id;
    _familyId = familyId;
    notifyListeners();
  }

  /// The filters last used on [section] of the selected family.
  AccountQuery queryFor(AppUser user, String section) => selectedFor(user) == null ? const AccountQuery() : (_queries['$_familyId/$section'] ?? const AccountQuery());

  void saveQuery(AppUser user, String section, AccountQuery q) {
    if (selectedFor(user) == null) return;
    _queries['$_familyId/$section'] = q;
  }

  /// Forget everything (sign-out, account switch).
  void clear() {
    _ownerId = null;
    _familyId = null;
    _queries.clear();
    notifyListeners();
  }
}
