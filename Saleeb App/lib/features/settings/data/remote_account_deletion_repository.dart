import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/settings/domain/account_deletion_repository.dart';

/// Calls `POST api/v1/me/account-deletion` with the current password.
class RemoteAccountDeletionRepository implements AccountDeletionRepository {
  RemoteAccountDeletionRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<void>> deleteAccount({
    required String password,
    required bool confirm,
  }) async {
    if (password.isEmpty) {
      return const Result.err(ValidationFailure('Password is required.'));
    }
    if (!confirm) {
      return const Result.err(ValidationFailure('Confirm that you want to delete your account.'));
    }
    try {
      await _dio.post<void>(
        'me/account-deletion',
        data: {'password': password, 'confirm': true},
      );
      return const Result.ok(null);
    } on DioException catch (e) {
      final api = ApiError.from(e);
      if (api != null && (api.status == 401 || api.code == 'invalid_credentials')) {
        return const Result.err(UnauthorizedFailure());
      }
      return Result.err(apiFailure(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }
}
