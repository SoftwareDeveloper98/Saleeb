import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Registration contract with legal/consent and age/guardian fields.
///
/// Kept separate from [AuthRepository] so the existing auth contract and test
/// fakes are unchanged. [RegisterStudent] uses this contract when a legal
/// version is supplied (always in the app) and the original contract otherwise.
abstract interface class StudentRegistrationRepository {
  Future<Result<RegistrationReceipt>> register({
    required String fullName,
    required String phone,
    required String password,
    required String gradeId,
    required String groupId,
    required String egyptianFootballTeamId,
    required String internationalFootballTeamId,
    required String nationalId,
    required String fatherPhone,
    required String motherPhone,
    required String confessionFather,
    required String confessionChurch,
    required bool isDeacon,
    required bool outsideArea,
    String? whatsAppPhone,
    String? registrationNotes,
    required String acceptedLegalVersion,
    required String birthDate,
    String? guardianName,
    String? guardianPhone,
    bool? guardianConsent,
  });
}
