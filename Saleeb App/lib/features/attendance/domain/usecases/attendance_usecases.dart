import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/entities/qr_payload.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';
import 'package:saleeb_app/features/attendance/domain/repositories/attendance_repository.dart';

class GetStudentQr {
  const GetStudentQr(this._repo);

  final AttendanceRepository _repo;

  Future<Result<StudentQrCode>> call(String studentId) =>
      _repo.getStudentQr(studentId);
}

class GetStudentHistory {
  const GetStudentHistory(this._repo);

  final AttendanceRepository _repo;

  Future<Result<List<StudentAttendanceEntry>>> call(String studentId) =>
      _repo.getStudentHistory(studentId);
}

class GetSessions {
  const GetSessions(this._repo);

  final AttendanceRepository _repo;

  Future<Result<List<AttendanceSession>>> call(String servantId) =>
      _repo.getSessions(servantId);
}

class GetSessionDetails {
  const GetSessionDetails(this._repo);

  final AttendanceRepository _repo;

  Future<Result<SessionDetails>> call({
    required String sessionId,
    required String servantId,
  }) => _repo.getSessionDetails(sessionId: sessionId, servantId: servantId);
}

class SetSessionOpen {
  const SetSessionOpen(this._repo);

  final AttendanceRepository _repo;

  Future<Result<AttendanceSession>> call({
    required String sessionId,
    required String servantId,
    required bool open,
  }) => _repo.setSessionOpen(
    sessionId: sessionId,
    servantId: servantId,
    open: open,
  );
}

/// Parses the scanned text, then asks the repository to validate and record.
class ScanAttendance {
  const ScanAttendance(this._repo);

  final AttendanceRepository _repo;

  Future<Result<ScanSuccess>> call({
    required String sessionId,
    required String servantId,
    required String rawCode,
  }) async {
    final payload = QrPayload.parse(rawCode);
    if (payload == null) return const Result.err(InvalidQrFailure());
    return _repo.recordByQr(
      sessionId: sessionId,
      servantId: servantId,
      payload: payload,
    );
  }
}

class MarkAttendanceManually {
  const MarkAttendanceManually(this._repo);

  final AttendanceRepository _repo;

  Future<Result<AttendanceRecord>> call({
    required String sessionId,
    required String servantId,
    required String studentId,
    required AttendanceStatus status,
  }) => _repo.markManually(
    sessionId: sessionId,
    servantId: servantId,
    studentId: studentId,
    status: status,
  );
}

class GetAssignedStudents {
  const GetAssignedStudents(this._repo);

  final AttendanceRepository _repo;

  Future<Result<List<AttendanceStudent>>> call({
    required String servantId,
    String query = '',
  }) => _repo.getAssignedStudents(servantId: servantId, query: query);
}
