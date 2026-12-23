import 'package:saleeb_app/core/result/result.dart';

/// Self-service account deletion (`POST api/v1/me/account-deletion`).
///
/// Kept separate from the authentication contract so auth fakes and tests
/// stay unchanged; the server revokes every session after a successful call.
abstract interface class AccountDeletionRepository {
  /// Verifies the signed-in user's password and irreversibly de-identifies
  /// the account. The caller ends the local session on success.
  Future<Result<void>> deleteAccount({
    required String password,
    required bool confirm,
  });
}
