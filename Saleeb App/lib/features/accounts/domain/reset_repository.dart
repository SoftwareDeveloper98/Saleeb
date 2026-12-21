import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Password reset requests. `submit` is public (the person cannot log in);
/// everything else is for the responsible managers and is validated against
/// the *current* hierarchy on every call.
abstract interface class ResetRepository {
  Listenable get changes;

  /// [studentMode] = the Student-ID-only form. Always answers `ok`, whether or
  /// not the account exists or matches the form (no account enumeration).
  Future<Result<void>> submit({required String identifier, required bool studentMode});

  Future<Result<List<ResetRequest>>> list(AppUser actor, {ResetStatus? status, String query = ''});

  Future<Result<ResetRequest>> detail(AppUser actor, String id);

  Future<Result<int>> pendingCount(AppUser actor);

  Future<Result<void>> startReview(AppUser actor, String id);

  Future<Result<void>> approve(AppUser actor, String id);

  Future<Result<void>> reject(AppUser actor, String id, {String note = ''});

  /// Sets a new password chosen by the handler and completes the request.
  Future<Result<void>> setPassword(AppUser actor, String id, String newPassword);

  /// Generates a temporary password, completes the request and returns the
  /// password **once** (it is never stored in clear text).
  Future<Result<String>> generateTemporary(AppUser actor, String id);

  Future<Result<void>> addNote(AppUser actor, String id, String text);

  Future<Result<void>> cancel(AppUser actor, String id);

  Future<Result<List<ResetAuditEntry>>> history(AppUser actor, String id);
}
