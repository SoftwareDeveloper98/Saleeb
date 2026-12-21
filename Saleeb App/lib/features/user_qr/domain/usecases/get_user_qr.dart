import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/user_qr/domain/entities/user_qr.dart';
import 'package:saleeb_app/features/user_qr/domain/repositories/user_qr_repository.dart';

/// Fetches a fresh personal QR for whoever is signed in.
class GetUserQr {
  const GetUserQr(this._repo);

  final UserQrRepository _repo;

  Future<Result<UserQr>> call() => _repo.myQr();
}
