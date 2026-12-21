import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';

enum AttendanceStatus {
  present,
  late,
  absent,
  excused;

  static AttendanceStatus parse(String? value) => AttendanceStatus.values
      .firstWhere((s) => s.name == value, orElse: () => absent);

  String get label => tr('attendance.status.$name');

  bool get countsAsAttended => this == present || this == late;
}

enum SessionStatus {
  scheduled,
  open,
  closed;

  static SessionStatus parse(String? value) => SessionStatus.values.firstWhere(
    (s) => s.name == value,
    orElse: () => scheduled,
  );

  String get label => tr('attendance.session.$name');
}

class AttendanceSession extends Equatable {
  const AttendanceSession({
    required this.id,
    required this.classId,
    required this.className,
    required this.title,
    required this.scheduledAt,
    required this.status,
    this.openedAt,
    this.presentCount = 0,
    this.lateCount = 0,
    this.excusedCount = 0,
    this.totalStudents = 0,
    this.titleEn = '',
    this.classNameEn = '',
  });

  final String id;
  final String classId;
  final String className;
  final String title;
  final DateTime scheduledAt;
  final SessionStatus status;
  final DateTime? openedAt;
  final int presentCount;
  final int lateCount;
  final int excusedCount;
  final int totalStudents;
  final String titleEn;
  final String classNameEn;

  String get displayTitle => localizedText(title, titleEn);
  String get displayClassName => localizedText(className, classNameEn);

  int get attendedCount => presentCount + lateCount;

  int get absentCount =>
      (totalStudents - attendedCount - excusedCount).clamp(0, totalStudents);

  bool get isOpen => status == SessionStatus.open;

  @override
  List<Object?> get props => [
    id,
    classId,
    className,
    title,
    scheduledAt,
    status,
    openedAt,
    presentCount,
    lateCount,
    excusedCount,
    totalStudents,
  ];
}

/// The student as shown in attendance lists and scan results.
class AttendanceStudent extends Equatable {
  const AttendanceStudent({
    required this.id,
    required this.name,
    required this.gradeName,
    required this.className,
    this.avatar,
    this.gradeNameEn = '',
    this.classNameEn = '',
  });

  final String id;
  final String name;
  final String gradeName;
  final String className;
  final String? avatar;
  final String gradeNameEn;
  final String classNameEn;

  String get displayGradeName => localizedText(gradeName, gradeNameEn);
  String get displayClassName => localizedText(className, classNameEn);

  @override
  List<Object?> get props => [id, name, gradeName, className, avatar];
}

class AttendanceRecord extends Equatable {
  const AttendanceRecord({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.status,
    required this.recordedAt,
    required this.method,
  });

  final String id;
  final String sessionId;
  final String studentId;
  final AttendanceStatus status;
  final DateTime recordedAt;

  /// `qr` or `manual`.
  final String method;

  @override
  List<Object?> get props => [
    id,
    sessionId,
    studentId,
    status,
    recordedAt,
    method,
  ];
}

/// One line of the session roster.
class SessionRow extends Equatable {
  const SessionRow({required this.student, this.record});

  final AttendanceStudent student;
  final AttendanceRecord? record;

  AttendanceStatus get status => record?.status ?? AttendanceStatus.absent;

  @override
  List<Object?> get props => [student, record];
}

class SessionDetails extends Equatable {
  const SessionDetails({required this.session, required this.rows});

  final AttendanceSession session;
  final List<SessionRow> rows;

  @override
  List<Object?> get props => [session, rows];
}

class ScanSuccess extends Equatable {
  const ScanSuccess({
    required this.record,
    required this.student,
    required this.session,
    required this.pointsAwarded,
  });

  final AttendanceRecord record;
  final AttendanceStudent student;
  final AttendanceSession session;
  final int pointsAwarded;

  @override
  List<Object?> get props => [record, student, session, pointsAwarded];
}

class StudentQrCode extends Equatable {
  const StudentQrCode({
    required this.studentId,
    required this.payload,
    required this.issuedAt,
    required this.expiresAt,
  });

  final String studentId;
  final String payload;
  final DateTime issuedAt;
  final DateTime expiresAt;

  @override
  List<Object?> get props => [studentId, payload, issuedAt, expiresAt];
}

class StudentAttendanceEntry extends Equatable {
  const StudentAttendanceEntry({required this.session, required this.status});

  final AttendanceSession session;
  final AttendanceStatus status;

  @override
  List<Object?> get props => [session, status];
}
