import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';

sealed class AttendanceFailure extends Failure {
  const AttendanceFailure();
}

/// Not a Saleeb QR code, or malformed.
final class InvalidQrFailure extends AttendanceFailure {
  const InvalidQrFailure();
}

final class ExpiredQrFailure extends AttendanceFailure {
  const ExpiredQrFailure();
}

final class StudentNotFoundFailure extends AttendanceFailure {
  const StudentNotFoundFailure();
}

final class SessionNotFoundFailure extends AttendanceFailure {
  const SessionNotFoundFailure();
}

final class SessionNotOpenFailure extends AttendanceFailure {
  const SessionNotOpenFailure();
}

/// The student was already recorded; [student]/[record] describe that entry.
final class DuplicateAttendanceFailure extends AttendanceFailure {
  const DuplicateAttendanceFailure({
    required this.student,
    required this.record,
  });

  final AttendanceStudent student;
  final AttendanceRecord record;

  @override
  List<Object?> get props => [student, record];
}

final class UnauthorizedServantFailure extends AttendanceFailure {
  const UnauthorizedServantFailure();
}

final class StudentNotInClassFailure extends AttendanceFailure {
  const StudentNotInClassFailure();
}
