import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/usecase/usecase.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/home/domain/repositories/home_repository.dart';

class GetStudentHome implements UseCase<StudentHomeData, String> {
  const GetStudentHome(this._repo);

  final HomeRepository _repo;

  @override
  Future<Result<StudentHomeData>> call(String studentId) =>
      _repo.getStudentHome(studentId);
}
