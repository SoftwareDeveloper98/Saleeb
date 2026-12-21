import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/entities/qr_payload.dart';

/// Attendance contract (mock now, .NET API later).
abstract interface class AttendanceRepository {
  // Student side
  Future<Result<StudentQrCode>> getStudentQr(String studentId);

  Future<Result<List<StudentAttendanceEntry>>> getStudentHistory(
    String studentId,
  );

  // Servant side
  Future<Result<List<AttendanceSession>>> getSessions(String servantId);

  Future<Result<SessionDetails>> getSessionDetails({
    required String sessionId,
    required String servantId,
  });

  /// Opens a scheduled/closed session or closes an open one.
  Future<Result<AttendanceSession>> setSessionOpen({
    required String sessionId,
    required String servantId,
    required bool open,
  });

  Future<Result<ScanSuccess>> recordByQr({
    required String sessionId,
    required String servantId,
    required QrPayload payload,
  });

  Future<Result<AttendanceRecord>> markManually({
    required String sessionId,
    required String servantId,
    required String studentId,
    required AttendanceStatus status,
  });

  Future<Result<List<AttendanceStudent>>> getAssignedStudents({
    required String servantId,
    String query = '',
  });
}
