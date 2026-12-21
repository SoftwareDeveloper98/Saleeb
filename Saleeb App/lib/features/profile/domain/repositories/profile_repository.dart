import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/profile/domain/entities/student_profile.dart';

abstract interface class ProfileRepository {
  Future<Result<StudentProfile>> getProfile(String studentId);

  Future<Result<StudentProfile>> updateProfile(
    String studentId,
    ProfileUpdate update,
  );
}
