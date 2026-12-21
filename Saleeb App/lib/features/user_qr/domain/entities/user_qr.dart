import 'package:equatable/equatable.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// The signed-in person's personal QR (any role), issued by
/// `GET api/v1/auth/me/qr`. The payload is signed and short-lived.
class UserQr extends Equatable {
  const UserQr({
    required this.userId,
    required this.role,
    required this.fullName,
    this.nationalId,
    required this.payload,
    required this.issuedAt,
    required this.expiresAt,
  });

  final String userId;
  final UserRole role;
  final String fullName;
  final String? nationalId;
  final String payload;
  final DateTime issuedAt;
  final DateTime expiresAt;

  int get validitySeconds =>
      expiresAt.difference(issuedAt).inSeconds.clamp(1, 1 << 30);

  int secondsLeft([DateTime? now]) =>
      expiresAt.difference(now ?? DateTime.now().toUtc()).inSeconds
          .clamp(0, 1 << 30);

  @override
  List<Object?> get props => [
    userId,
    role,
    fullName,
    nationalId,
    payload,
    issuedAt,
    expiresAt,
  ];
}
