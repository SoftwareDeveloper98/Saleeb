import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/entities/qr_payload.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';
import 'package:saleeb_app/features/attendance/domain/repositories/attendance_repository.dart';

/// Attendance against `api/v1/.../attendance/*`. The server verifies the QR
/// signature and age, the group scope, duplicates and points; the client only
/// forwards what was scanned.
class RemoteAttendanceRepository implements AttendanceRepository {
  RemoteAttendanceRepository(this._dio, this._familyId);

  final Dio _dio;

  /// Family of the signed-in staff member (from the session, never from the UI).
  final String? Function() _familyId;

  String? get _fam {
    final f = _familyId();
    return (f == null || f.isEmpty) ? null : f;
  }

  static DateTime _dt(Object? v) => DateTime.tryParse('$v')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  static AttendanceSession sessionFrom(Map<String, dynamic> j) => AttendanceSession(
    id: '${j['id']}',
    classId: '${j['groupId']}',
    className: '${j['className'] ?? ''}',
    title: '${j['title'] ?? ''}',
    scheduledAt: _dt(j['scheduledAt']),
    status: SessionStatus.parse(j['status'] as String?),
    presentCount: (j['presentCount'] as num?)?.toInt() ?? 0,
    lateCount: (j['lateCount'] as num?)?.toInt() ?? 0,
    excusedCount: (j['excusedCount'] as num?)?.toInt() ?? 0,
    totalStudents: (j['totalStudents'] as num?)?.toInt() ?? 0,
    titleEn: '${j['titleEn'] ?? ''}',
    classNameEn: '${j['classNameEn'] ?? ''}',
  );

  Failure _fail(Object e) => apiFailure(
    e,
    business: (api) => switch (api.code) {
      'qr_expired' => const ExpiredQrFailure(),
      'session_closed' => const SessionNotOpenFailure(),
      'duplicate_attendance' => null, // handled by the caller (needs the roster)
      'forbidden' => const UnauthorizedServantFailure(),
      _ when api.status == 404 && api.message.contains('Session') => const SessionNotFoundFailure(),
      _ when api.status == 404 && api.message.contains('Student') => const StudentNotFoundFailure(),
      _ when api.status == 400 && api.hasField('token') => api.message.contains('another group') ? const StudentNotInClassFailure() : const InvalidQrFailure(),
      _ when api.status == 400 && api.hasField('studentId') => const StudentNotInClassFailure(),
      _ => null,
    },
  );

  Future<List<Map<String, dynamic>>> _all(String path) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 50; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List)) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  // ----------------------------------------------------------------- student
  @override
  Future<Result<StudentQrCode>> getStudentQr(String studentId) async {
    try {
      final j = (await _dio.get<Map<String, dynamic>>('attendance/my-qr')).data!;
      return Result.ok(StudentQrCode(studentId: '${j['studentId']}', payload: '${j['payload']}', issuedAt: _dt(j['issuedAt']), expiresAt: _dt(j['expiresAt'])));
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  @override
  Future<Result<List<StudentAttendanceEntry>>> getStudentHistory(String studentId) async {
    try {
      final rows = await _all('attendance/my-history');
      return Result.ok([
        for (final r in rows)
          StudentAttendanceEntry(
            session: AttendanceSession(id: '${r['sessionId']}', classId: '', className: '', title: '${r['title']}', scheduledAt: _dt(r['scheduledAt']), status: SessionStatus.closed, titleEn: '${r['titleEn'] ?? ''}'),
            status: AttendanceStatus.parse(r['status'] as String?),
          ),
      ]);
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  // ------------------------------------------------------------------- staff
  @override
  Future<Result<List<AttendanceSession>>> getSessions(String servantId) async {
    final fam = _fam;
    if (fam == null) return const Result.err(NotFoundFailure('family'));
    try {
      return Result.ok([for (final s in await _all('families/$fam/attendance/sessions')) sessionFrom(s)]);
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  Future<SessionDetails> _details(String fam, String sessionId) async {
    final j = (await _dio.get<Map<String, dynamic>>('families/$fam/attendance/sessions/$sessionId')).data!;
    final session = sessionFrom((j['session'] as Map).cast());
    final rows = <SessionRow>[];
    for (final r in (j['roster'] as List)) {
      final m = (r as Map).cast<String, dynamic>();
      final student = AttendanceStudent(id: '${m['studentId']}', name: '${m['name']}', gradeName: '', className: session.className, classNameEn: session.classNameEn, avatar: m['avatar'] as String?);
      final status = m['status'] as String?;
      rows.add(
        SessionRow(
          student: student,
          record: status == null
              ? null
              : AttendanceRecord(id: '${session.id}:${student.id}', sessionId: session.id, studentId: student.id, status: AttendanceStatus.parse(status), recordedAt: _dt(m['recordedAt']), method: '${m['method'] ?? 'manual'}'),
        ),
      );
    }
    return SessionDetails(session: session, rows: rows);
  }

  @override
  Future<Result<SessionDetails>> getSessionDetails({required String sessionId, required String servantId}) async {
    final fam = _fam;
    if (fam == null) return const Result.err(NotFoundFailure('family'));
    try {
      return Result.ok(await _details(fam, sessionId));
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  @override
  Future<Result<AttendanceSession>> setSessionOpen({required String sessionId, required String servantId, required bool open}) async {
    final fam = _fam;
    if (fam == null) return const Result.err(NotFoundFailure('family'));
    try {
      if (!open) {
        await _dio.post<void>('families/$fam/attendance/sessions/$sessionId/close');
      } else {
        await _dio.post<void>('families/$fam/attendance/sessions/$sessionId/reopen');
      }
      return Result.ok((await _details(fam, sessionId)).session);
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  @override
  Future<Result<ScanSuccess>> recordByQr({required String sessionId, required String servantId, required QrPayload payload}) async {
    final fam = _fam;
    if (fam == null) return const Result.err(NotFoundFailure('family'));
    final token = payload.token;
    if (token == null) return const Result.err(InvalidQrFailure()); // only server-signed codes are accepted
    try {
      final r = (await _dio.post<Map<String, dynamic>>('attendance/scan', data: {'sessionId': sessionId, 'token': token})).data!;
      final d = await _details(fam, sessionId);
      final row = d.rows.where((x) => x.student.id == '${r['studentId']}').firstOrNull;
      final student = row?.student ?? AttendanceStudent(id: '${r['studentId']}', name: '${r['studentName']}', gradeName: '', className: d.session.className, classNameEn: d.session.classNameEn);
      return Result.ok(
        ScanSuccess(
          record: AttendanceRecord(id: '${r['recordId']}', sessionId: sessionId, studentId: student.id, status: AttendanceStatus.parse(r['status'] as String?), recordedAt: DateTime.now().toUtc(), method: 'qr'),
          student: student,
          session: d.session,
          pointsAwarded: (r['pointsAwarded'] as num?)?.toInt() ?? 0,
        ),
      );
    } on DioException catch (e) {
      if (ApiError.from(e)?.code == 'duplicate_attendance') {
        try {
          final d = await _details(fam, sessionId);
          final row = d.rows.where((x) => x.student.id == payload.studentId).firstOrNull;
          if (row?.record != null) return Result.err(DuplicateAttendanceFailure(student: row!.student, record: row.record!));
        } on Object {
          // fall through to the generic failure below
        }
        return const Result.err(UnexpectedFailure('duplicate_attendance'));
      }
      return Result.err(_fail(e));
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  @override
  Future<Result<AttendanceRecord>> markManually({required String sessionId, required String servantId, required String studentId, required AttendanceStatus status}) async {
    final fam = _fam;
    if (fam == null) return const Result.err(NotFoundFailure('family'));
    try {
      final r = (await _dio.put<Map<String, dynamic>>('families/$fam/attendance/sessions/$sessionId/records/$studentId', data: {'status': status.name})).data!;
      return Result.ok(AttendanceRecord(id: '${r['recordId']}', sessionId: sessionId, studentId: studentId, status: AttendanceStatus.parse(r['status'] as String?), recordedAt: DateTime.now().toUtc(), method: 'manual'));
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  @override
  Future<Result<List<AttendanceStudent>>> getAssignedStudents({required String servantId, String query = ''}) async {
    try {
      final d = (await _dio.get<Map<String, dynamic>>('students', queryParameters: {'page': 1, 'pageSize': 100, if (query.trim().isNotEmpty) 'q': query.trim()})).data!;
      return Result.ok([
        for (final r in (d['items'] as List))
          AttendanceStudent(id: '${(r as Map)['id']}', name: '${r['name']}', gradeName: '${r['gradeName'] ?? ''}', className: '${r['className'] ?? ''}', avatar: r['avatar'] as String?, gradeNameEn: '${r['stageNameEn'] ?? ''}', classNameEn: '${r['groupNameEn'] ?? ''}'),
      ]);
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }
}
