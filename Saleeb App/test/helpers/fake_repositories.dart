import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/entities/qr_payload.dart';
import 'package:saleeb_app/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';
import 'package:saleeb_app/features/auth/domain/repositories/auth_repository.dart';

const Result<void> okVoid = Ok<void>(null);

/// Error used when a test forgets to script a fake handler.
Result<T> unscripted<T>(String what) =>
    Result<T>.err(UnexpectedFailure('unscripted: $what'));

/// Scriptable in-memory [AuthRepository] for cubit/bloc tests.
///
/// Every call is recorded in [calls]. Each handler can be replaced by a test;
/// by default reads succeed with neutral values and writes fail loudly.
class FakeAuthRepository implements AuthRepository {
  final List<String> calls = [];

  Future<Result<AppUser?>> Function()? restoreHandler;
  Future<Result<AppUser>> Function(String identifier, String password)?
  logInHandler;
  Future<Result<void>> Function(
    String userId,
    String currentPassword,
    String newPassword,
  )?
  changePasswordHandler;
  Future<Result<RegistrationReceipt>> Function(
    String fullName,
    String phone,
    String password,
    String gradeId,
  )?
  registerHandler;
  Future<Result<List<RegistrationGroup>>> Function(String gradeId)? groupsHandler;
  Future<Result<void>> Function()? logOutHandler;
  Future<Result<List<GradeOption>>> Function()? gradesHandler;
  Future<Result<AppUser>> Function(String userId)? refreshHandler;
  Future<Result<String?>> Function(String identifier)? requestResetHandler;
  Future<Result<void>> Function(
    String identifier,
    String code,
    String newPassword,
  )?
  resetPasswordHandler;

  @override
  Future<Result<AppUser?>> restoreSession() {
    calls.add('restoreSession');
    return restoreHandler?.call() ?? Future.value(const Ok<AppUser?>(null));
  }

  @override
  Future<Result<AppUser>> logIn({
    required String identifier,
    required String password,
  }) {
    calls.add('logIn:$identifier');
    return logInHandler?.call(identifier, password) ??
        Future.value(unscripted('logIn'));
  }

  @override
  Future<Result<void>> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) {
    calls.add('changePassword:$userId');
    return changePasswordHandler?.call(userId, currentPassword, newPassword) ??
        Future.value(unscripted('changePassword'));
  }

  @override
  Future<Result<RegistrationReceipt>> register({
    required String fullName,
    required String phone,
    required String password,
    required String gradeId,
    required String groupId,
    required String egyptianFootballTeamId,
    required String internationalFootballTeamId,
    required String nationalId,
    required String fatherPhone,
    required String motherPhone,
    required String confessionFather,
    required String confessionChurch,
    required bool isDeacon,
    required bool outsideArea,
    String? whatsAppPhone,
    String? registrationNotes,
  }) {
    calls.add('register:$phone');
    return registerHandler?.call(fullName, phone, password, gradeId) ??
        Future.value(unscripted('register'));
  }

  @override
  Future<Result<void>> logOut() {
    calls.add('logOut');
    return logOutHandler?.call() ?? Future.value(okVoid);
  }

  @override
  Future<Result<List<GradeOption>>> getGrades() {
    calls.add('getGrades');
    return gradesHandler?.call() ??
        Future.value(const Ok<List<GradeOption>>([]));
  }

  @override
  Future<Result<List<RegistrationGroup>>> getGroups(String gradeId) {
    calls.add('getGroups:$gradeId');
    return groupsHandler?.call(gradeId) ?? Future.value(const Ok<List<RegistrationGroup>>([]));
  }

  @override
  Future<Result<List<FootballTeamOption>>> getFootballTeams(String category) {
    calls.add('getFootballTeams:$category');
    return Future.value(const Ok<List<FootballTeamOption>>([]));
  }

  @override
  Future<Result<AppUser>> refreshUser(String userId) {
    calls.add('refreshUser:$userId');
    return refreshHandler?.call(userId) ?? Future.value(unscripted('refresh'));
  }

  @override
  Future<Result<String?>> requestPasswordReset(String identifier) {
    calls.add('requestPasswordReset:$identifier');
    return requestResetHandler?.call(identifier) ??
        Future.value(const Ok<String?>(null));
  }

  @override
  Future<Result<void>> resetPassword({
    required String identifier,
    required String code,
    required String newPassword,
  }) {
    calls.add('resetPassword:$identifier');
    return resetPasswordHandler?.call(identifier, code, newPassword) ??
        Future.value(unscripted('resetPassword'));
  }
}

/// Scriptable in-memory [AttendanceRepository] for cubit tests.
class FakeAttendanceRepository implements AttendanceRepository {
  final List<String> calls = [];

  Future<Result<StudentQrCode>> Function(String studentId)? qrHandler;
  Future<Result<List<StudentAttendanceEntry>>> Function(String studentId)?
  historyHandler;
  Future<Result<List<AttendanceSession>>> Function(String servantId)?
  sessionsHandler;
  Future<Result<SessionDetails>> Function(String sessionId, String servantId)?
  detailsHandler;
  Future<Result<AttendanceSession>> Function(
    String sessionId,
    String servantId,
    bool open,
  )?
  setOpenHandler;
  Future<Result<ScanSuccess>> Function(
    String sessionId,
    String servantId,
    QrPayload payload,
  )?
  recordHandler;
  Future<Result<AttendanceRecord>> Function(
    String sessionId,
    String servantId,
    String studentId,
    AttendanceStatus status,
  )?
  markHandler;
  Future<Result<List<AttendanceStudent>>> Function(
    String servantId,
    String query,
  )?
  studentsHandler;

  @override
  Future<Result<StudentQrCode>> getStudentQr(String studentId) {
    calls.add('getStudentQr:$studentId');
    return qrHandler?.call(studentId) ?? Future.value(unscripted('qr'));
  }

  @override
  Future<Result<List<StudentAttendanceEntry>>> getStudentHistory(
    String studentId,
  ) {
    calls.add('getStudentHistory:$studentId');
    return historyHandler?.call(studentId) ??
        Future.value(unscripted('history'));
  }

  @override
  Future<Result<List<AttendanceSession>>> getSessions(String servantId) {
    calls.add('getSessions:$servantId');
    return sessionsHandler?.call(servantId) ??
        Future.value(unscripted('sessions'));
  }

  @override
  Future<Result<SessionDetails>> getSessionDetails({
    required String sessionId,
    required String servantId,
  }) {
    calls.add('getSessionDetails:$sessionId');
    return detailsHandler?.call(sessionId, servantId) ??
        Future.value(unscripted('details'));
  }

  @override
  Future<Result<AttendanceSession>> setSessionOpen({
    required String sessionId,
    required String servantId,
    required bool open,
  }) {
    calls.add('setSessionOpen:$sessionId:$open');
    return setOpenHandler?.call(sessionId, servantId, open) ??
        Future.value(unscripted('setOpen'));
  }

  @override
  Future<Result<ScanSuccess>> recordByQr({
    required String sessionId,
    required String servantId,
    required QrPayload payload,
  }) {
    calls.add('recordByQr:$sessionId:${payload.token ?? payload.encode()}');
    return recordHandler?.call(sessionId, servantId, payload) ??
        Future.value(unscripted('recordByQr'));
  }

  @override
  Future<Result<AttendanceRecord>> markManually({
    required String sessionId,
    required String servantId,
    required String studentId,
    required AttendanceStatus status,
  }) {
    calls.add('markManually:$sessionId:$studentId:${status.name}');
    return markHandler?.call(sessionId, servantId, studentId, status) ??
        Future.value(unscripted('markManually'));
  }

  @override
  Future<Result<List<AttendanceStudent>>> getAssignedStudents({
    required String servantId,
    String query = '',
  }) {
    calls.add('getAssignedStudents:$servantId:$query');
    return studentsHandler?.call(servantId, query) ??
        Future.value(unscripted('assignedStudents'));
  }
}
