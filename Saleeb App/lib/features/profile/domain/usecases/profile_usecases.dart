import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/profile/domain/entities/student_profile.dart';
import 'package:saleeb_app/features/profile/domain/repositories/profile_repository.dart';

class GetStudentProfile {
  const GetStudentProfile(this._repo);

  final ProfileRepository _repo;

  Future<Result<StudentProfile>> call(String studentId) =>
      _repo.getProfile(studentId);
}
