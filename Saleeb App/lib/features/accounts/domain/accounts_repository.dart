import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/user_export.dart';
import 'package:saleeb_app/features/accounts/domain/user_profile.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Account creation and management. Every method re-checks the hierarchy
/// (who may create whom), the dynamic permission and the organisational scope.
abstract interface class AccountsRepository {
  Listenable get changes;

  /// Roles and organisation choices the actor may use in the creation form.
  Future<Result<AccountFormOptions>> options(AppUser actor);

  Future<Result<CreatedAccount>> create(AppUser actor, AccountDraft draft);

  /// People below the actor inside their scope, filtered by [query].
  Future<Result<List<AccountRow>>> list(AppUser actor, {AccountQuery query = const AccountQuery()});

  /// One **page** of [list]. Production contract: `GET /accounts?limit&cursor|page&q&role&familyId&stageId&groupId&managerId&active&sort`
  /// with server-side filtering and the actor's scope enforced in the query.
  /// The mock slices an in-memory list (flagged [PageSource.mock]).
  Future<Result<PageResult<AccountRow>>> page(AppUser actor, AccountQuery query, PageRequest request);

  /// Filter choices (families, stages, groups, managers, roles) for the actor's
  /// scope. Production contract: `GET /accounts/facets` (small, cacheable).
  Future<Result<AccountFacets>> facets(AppUser actor, {String? familyId, UserRole? role});

  /// One person's page, filtered to what [actor] may see (own page included).
  Future<Result<UserDetails>> details(AppUser actor, String userId);

  /// Edits personal data. Separate from credentials, role and assignments.
  Future<Result<void>> updateProfile(AppUser actor, String userId, UserProfile profile);

  /// Builds the text to copy for [userIds] after re-checking every id against
  /// the actor's scope and permissions, and records the action in the audit.
  /// The caller copies it through `ClipboardService` and reports success only
  /// after that finishes. Passwords and hashes can never be part of it.
  Future<Result<ExportResult>> export(AppUser actor, List<String> userIds, ExportFormat format, {required ExportTexts texts});

  /// Bulk activate / deactivate. All-or-nothing: one out-of-scope id rejects it.
  Future<Result<void>> setActiveMany(AppUser actor, List<String> userIds, {required bool active});

  /// Moves students into [groupId] under [servantId] (bulk reassignment).
  Future<Result<void>> reassignStudents(AppUser actor, List<String> studentIds, {required String groupId, required String servantId});

  Future<Result<void>> setActive(AppUser actor, String userId, {required bool active});

  Future<Result<void>> update(AppUser actor, String userId, {String? fullName, String? email, String? phone});

  Future<Result<List<AccountAuditEntry>>> history(AppUser actor);
}
