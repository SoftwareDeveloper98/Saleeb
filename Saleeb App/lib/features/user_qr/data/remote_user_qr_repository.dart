import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/user_qr/domain/entities/user_qr.dart';
import 'package:saleeb_app/features/user_qr/domain/repositories/user_qr_repository.dart';

/// Personal QR from `GET api/v1/auth/me/qr` (signed-in, any role).
class RemoteUserQrRepository implements UserQrRepository {
  RemoteUserQrRepository(this._dio);

  final Dio _dio;

  static UserQr fromJson(Map<String, dynamic> j) {
    final issued = DateTime.tryParse('${j['issuedAt'] ?? ''}')?.toUtc();
    final expires = DateTime.tryParse('${j['expiresAt'] ?? ''}')?.toUtc();
    final now = DateTime.now().toUtc();
    final nid = j['nationalId'];
    return UserQr(
      userId: '${j['userId'] ?? ''}',
      role: UserRole.fromId(j['role'] as String?),
      fullName: '${j['fullName'] ?? ''}',
      nationalId: nid is String && nid.trim().isNotEmpty ? nid.trim() : null,
      payload: '${j['payload'] ?? ''}',
      issuedAt: issued ?? now,
      expiresAt: expires ?? now.add(const Duration(seconds: 120)),
    );
  }

  @override
  Future<Result<UserQr>> myQr() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('auth/me/qr');
      final data = res.data;
      if (data == null || '${data['payload'] ?? ''}'.isEmpty) {
        return const Result.err(NotFoundFailure('qr'));
      }
      return Result.ok(fromJson(data));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
