import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

class SessionStat {
  const SessionStat({required this.id, required this.title, required this.className, required this.at, required this.status, required this.present, required this.absent});

  final String id;
  final String title;
  final String className;
  final DateTime at;
  final String status;
  final int present;
  final int absent;

  int get total => present + absent;

  double get rate => total == 0 ? 0 : present / total;
}

class PersonRow {
  const PersonRow({required this.id, required this.name, required this.role, required this.subtitle, this.avatar});

  final String id;
  final String name;
  final UserRole role;
  final String subtitle;
  final String? avatar;
}

/// Everything the overview needs, already limited to what the signed-in
/// user's role and scope may see.
class DashboardSummary {
  const DashboardSummary({
    required this.students,
    required this.servants,
    required this.families,
    required this.classes,
    required this.attendanceRate,
    required this.pointsTotal,
    required this.sessions,
    required this.studentsByGrade,
    required this.topStudents,
    required this.recentStudents,
    required this.upcoming,
  });

  final int students;

  /// `null` = this role may not see staff counts.
  final int? servants;
  final int? families;
  final int? classes;

  /// 0..1, `null` when there are no records in scope.
  final double? attendanceRate;
  final int pointsTotal;

  /// Newest first.
  final List<SessionStat> sessions;
  final List<MapEntry<String, int>> studentsByGrade;
  final List<MapEntry<String, int>> topStudents;
  final List<PersonRow> recentStudents;
  final List<SessionStat> upcoming;
}

abstract interface class DashboardRepository {
  Future<Result<DashboardSummary>> summary(AppUser actor);

  /// Admin: every staff member. Others get only people inside their scope.
  Future<Result<List<PersonRow>>> staff(AppUser actor);
}
