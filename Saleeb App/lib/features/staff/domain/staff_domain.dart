import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';

class StudentRow extends Equatable {
  const StudentRow({
    required this.id,
    required this.name,
    required this.gradeName,
    required this.className,
    required this.balance,
    this.avatar,
    this.gradeNameEn = '',
    this.classNameEn = '',
  });

  final String id;
  final String name;
  final String gradeName;
  final String className;
  final int balance;
  final String? avatar;

  /// Additive English copies; empty falls back to the Arabic/base value.
  final String gradeNameEn;
  final String classNameEn;

  String get displayGradeName => localizedText(gradeName, gradeNameEn);
  String get displayClassName => localizedText(className, classNameEn);

  @override
  List<Object?> get props => [id, balance];
}

class StudentDetail extends Equatable {
  const StudentDetail({
    required this.row,
    required this.familyName,
    required this.guardianName,
    required this.guardianPhone,
    required this.birthDate,
    required this.present,
    required this.absent,
    required this.talents,
    required this.canAwardPoints,
    this.familyNameEn = '',
  });

  final StudentRow row;
  final String familyName;
  final String guardianName;
  final String guardianPhone;
  final String birthDate;
  final int present;
  final int absent;
  final List<String> talents;
  final bool canAwardPoints;

  /// Additive English copy; empty falls back to the Arabic/base value.
  final String familyNameEn;

  String get displayFamilyName => localizedText(familyName, familyNameEn);

  @override
  List<Object?> get props => [row, present, absent];
}

class GroupRow extends Equatable {
  const GroupRow({required this.id, required this.title, required this.subtitle, required this.count, this.titleEn = '', this.subtitleEn = ''});

  final String id;
  final String title;
  final String subtitle;
  final int count;

  /// Additive English copies; empty falls back to the Arabic/base value.
  final String titleEn;
  final String subtitleEn;

  String get displayTitle => localizedText(title, titleEn);
  String get displaySubtitle => localizedText(subtitle, subtitleEn);

  @override
  List<Object?> get props => [id, count];
}

class GroupDetail extends Equatable {
  const GroupDetail({required this.group, required this.students, required this.servants});

  final GroupRow group;
  final List<StudentRow> students;
  final List<String> servants;

  @override
  List<Object?> get props => [group, students];
}

abstract interface class StaffRepository {
  Future<Result<List<StudentRow>>> students(String actorId);

  Future<Result<StudentDetail>> student(String actorId, String studentId);

  Future<Result<void>> awardPoints({
    required String actorId,
    required String studentId,
    required int amount,
    required String reason,
  });

  Future<Result<List<GroupRow>>> families(String actorId);

  Future<Result<GroupDetail>> family(String actorId, String id);

  Future<Result<List<GroupRow>>> classes(String actorId);

  Future<Result<GroupDetail>> classDetail(String actorId, String id);
}
