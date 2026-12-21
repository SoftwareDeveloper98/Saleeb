import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/staff/domain/staff_domain.dart';

class StudentsCubit extends AsyncCubit<List<StudentRow>> {
  StudentsCubit(this.repo, this.actorId);

  final StaffRepository repo;
  final String actorId;

  @override
  Future<Result<List<StudentRow>>> fetch() => repo.students(actorId);
}

class StudentDetailCubit extends AsyncCubit<StudentDetail> {
  StudentDetailCubit(this.repo, this.actorId, this.studentId);

  final StaffRepository repo;
  final String actorId;
  final String studentId;

  @override
  Future<Result<StudentDetail>> fetch() => repo.student(actorId, studentId);

  Future<Failure?> award(int amount, String reason) => mutate(
    () => repo.awardPoints(actorId: actorId, studentId: studentId, amount: amount, reason: reason),
  );
}

class GroupsCubit extends AsyncCubit<List<GroupRow>> {
  GroupsCubit(this._fetch);

  final Future<Result<List<GroupRow>>> Function() _fetch;

  @override
  Future<Result<List<GroupRow>>> fetch() => _fetch();
}

class GroupDetailCubit extends AsyncCubit<GroupDetail> {
  GroupDetailCubit(this._fetch);

  final Future<Result<GroupDetail>> Function() _fetch;

  @override
  Future<Result<GroupDetail>> fetch() => _fetch();
}
