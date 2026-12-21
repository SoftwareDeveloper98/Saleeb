import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';

abstract interface class HomeRepository {
  Future<Result<StudentHomeData>> getStudentHome(String studentId);
}
