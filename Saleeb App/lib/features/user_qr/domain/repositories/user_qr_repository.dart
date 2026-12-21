import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/user_qr/domain/entities/user_qr.dart';

/// The signed-in user's own rotating QR, independent of the attendance QR.
abstract interface class UserQrRepository {
  Future<Result<UserQr>> myQr();
}
