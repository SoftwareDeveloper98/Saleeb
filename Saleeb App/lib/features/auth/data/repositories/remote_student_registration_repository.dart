import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/repositories/student_registration_repository.dart';

/// Student registration including legal consent version and age/guardian data
/// (`POST api/v1/auth/register`).
class RemoteStudentRegistrationRepository implements StudentRegistrationRepository {
  RemoteStudentRegistrationRepository(this._dio);

  final Dio _dio;

  @override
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
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'auth/register',
        data: {
          'fullName': fullName.trim(),
          'phone': phone.trim(),
          'password': password,
          'gradeId': gradeId,
          'groupId': groupId,
          'egyptianFootballTeamId': egyptianFootballTeamId,
          'internationalFootballTeamId': internationalFootballTeamId,
          'nationalId': nationalId.trim(),
          'fatherPhone': fatherPhone.trim(),
          'motherPhone': motherPhone.trim(),
          'confessionFather': confessionFather.trim(),
          'confessionChurch': confessionChurch.trim(),
          'isDeacon': isDeacon,
          'outsideArea': outsideArea,
          if (whatsAppPhone?.trim().isNotEmpty == true) 'whatsAppPhone': whatsAppPhone!.trim(),
          if (registrationNotes?.trim().isNotEmpty == true) 'registrationNotes': registrationNotes!.trim(),
          'acceptedLegalVersion': acceptedLegalVersion.trim(),
          'birthDate': birthDate.trim(),
          if (guardianName?.trim().isNotEmpty == true) 'guardianName': guardianName!.trim(),
          if (guardianPhone?.trim().isNotEmpty == true) 'guardianPhone': guardianPhone!.trim(),
          'guardianConsent': ?guardianConsent,
        },
      );
      final body = res.data!;
      return Result.ok(RegistrationReceipt(
        id: '${body['id']}',
        fullName: '${body['fullName']}',
        nationalId: '${body['nationalId']}',
        status: '${body['status'] ?? 'pending'}',
      ));
    } on DioException catch (e) {
      return Result.err(RemoteAuthRepository.mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }
}
