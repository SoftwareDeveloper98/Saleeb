import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/attendance/data/remote_attendance_repository.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/entities/qr_payload.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';

import '../helpers/test_harness.dart';

const _studentId = '11111111-1111-4111-8111-111111111111';
const _hexId = '11111111111141118111111111111111';
final _signedToken = '$_hexId.1766000000.n1.signature';
final _signedPayload = QrPayload.parse(_signedToken)!;
final _unsignedPayload = QrPayload(studentId: _studentId, issuedAt: DateTime.utc(2026, 12, 19), nonce: 'n1');

Map<String, Object?> _sessionJson({String status = 'open', int present = 4, int late = 1, int excused = 0, int total = 8}) => {
  'id': 'sess-1',
  'groupId': 'grp-1',
  'className': 'Grade 7',
  'title': 'Friday meeting',
  'scheduledAt': '2026-12-19T17:00:00Z',
  'status': status,
  'presentCount': present,
  'lateCount': late,
  'excusedCount': excused,
  'totalStudents': total,
};

Map<String, Object?> _detailsJson({String? studentStatus = 'present', String status = 'open'}) => {
  'session': _sessionJson(status: status),
  'roster': [
    {
      'studentId': _studentId,
      'name': 'Student One',
      'avatar': '/a.png',
      'status': studentStatus,
      'recordedAt': studentStatus == null ? null : '2026-12-19T17:05:00Z',
      'method': 'qr',
    },
    {'studentId': 'stu-2', 'name': 'Student Two', 'avatar': null, 'status': null, 'recordedAt': null, 'method': null},
  ],
};

Map<String, Object?> _page(List<Map<String, Object?>> items, {bool hasNext = false}) => {
  'items': items,
  'hasNext': hasNext,
};

void main() {
  late FakeApi fake;
  late RemoteAttendanceRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteAttendanceRepository(testDio(fake), () => 'fam-1');
  });

  group('student attendance', () {
    test('getStudentQr maps the issued signed code', () async {
      fake.json('GET', 'attendance/my-qr', {
        'studentId': _studentId,
        'payload': _signedToken,
        'issuedAt': '2026-12-19T10:00:00Z',
        'expiresAt': '2026-12-19T10:02:00Z',
      });

      final qr = (await repo.getStudentQr(_studentId)).valueOrNull!;

      expect(qr.studentId, _studentId);
      expect(qr.payload, _signedToken);
      expect(qr.issuedAt, DateTime.utc(2026, 12, 19, 10));
      expect(qr.expiresAt, DateTime.utc(2026, 12, 19, 10, 2));
    });

    test('getStudentHistory walks every page and maps the attendance status', () async {
      fake.json('GET', 'attendance/my-history', _page([
        {'sessionId': 's1', 'title': 'Week 1', 'scheduledAt': '2026-12-12T17:00:00Z', 'status': 'present'},
        {'sessionId': 's2', 'title': 'Week 2', 'scheduledAt': '2026-12-19T17:00:00Z', 'status': 'late'},
      ], hasNext: true));
      fake.json('GET', 'attendance/my-history', _page([
        {'sessionId': 's3', 'title': 'Week 3', 'scheduledAt': '2026-12-26T17:00:00Z', 'status': 'excused'},
      ]));

      final history = (await repo.getStudentHistory(_studentId)).valueOrNull!;

      expect(history.map((h) => h.session.id), ['s1', 's2', 's3']);
      expect(history.map((h) => h.status), [AttendanceStatus.present, AttendanceStatus.late, AttendanceStatus.excused]);
      expect(history.first.session.title, 'Week 1');
      expect(fake.sent('GET', 'attendance/my-history').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('getStudentQr and history map network problems into failures', () async {
      fake.problem('GET', 'attendance/my-qr', 404, 'not_found', detail: 'No active student');
      expect((await repo.getStudentQr(_studentId)).failureOrNull, isA<NotFoundFailure>());

      fake.problem('GET', 'attendance/my-history', 500, 'server_error');
      expect((await repo.getStudentHistory(_studentId)).failureOrNull, isA<UnexpectedFailure>());
    });
  });

  group('staff sessions', () {
    test('getSessions lists the family sessions with counters', () async {
      fake.json('GET', 'families/fam-1/attendance/sessions', _page([_sessionJson()]));

      final sessions = (await repo.getSessions('sv-1')).valueOrNull!;

      final s = sessions.single;
      expect(s.id, 'sess-1');
      expect(s.classId, 'grp-1');
      expect(s.className, 'Grade 7');
      expect(s.title, 'Friday meeting');
      expect(s.status, SessionStatus.open);
      expect(s.presentCount, 4);
      expect(s.lateCount, 1);
      expect(s.totalStudents, 8);
      expect(s.attendedCount, 5);
      expect(fake.last('GET', 'families/fam-1/attendance/sessions').queryParameters, {'page': 1, 'pageSize': 100});
    });

    test('session endpoints report NotFound without a resolved family', () async {
      final noFamily = RemoteAttendanceRepository(testDio(fake), () => null);
      final blankFamily = RemoteAttendanceRepository(testDio(fake), () => '');
      for (final r in [noFamily, blankFamily]) {
        expect((await r.getSessions('sv-1')).failureOrNull, isA<NotFoundFailure>());
        expect((await r.getSessionDetails(sessionId: 'sess-1', servantId: 'sv-1')).failureOrNull, isA<NotFoundFailure>());
        expect((await r.setSessionOpen(sessionId: 'sess-1', servantId: 'sv-1', open: true)).failureOrNull, isA<NotFoundFailure>());
        expect((await r.recordByQr(sessionId: 'sess-1', servantId: 'sv-1', payload: _signedPayload)).failureOrNull, isA<NotFoundFailure>());
        expect((await r.markManually(sessionId: 'sess-1', servantId: 'sv-1', studentId: _studentId, status: AttendanceStatus.present)).failureOrNull, isA<NotFoundFailure>());
      }
      expect(fake.requests, isEmpty);
    });

    test('getSessionDetails maps the roster with recorded and missing entries', () async {
      fake.json('GET', 'families/fam-1/attendance/sessions/sess-1', _detailsJson());

      final details = (await repo.getSessionDetails(sessionId: 'sess-1', servantId: 'sv-1')).valueOrNull!;

      expect(details.session.id, 'sess-1');
      expect(details.rows, hasLength(2));
      final recorded = details.rows.first;
      expect(recorded.student.id, _studentId);
      expect(recorded.student.avatar, '/a.png');
      expect(recorded.student.gradeName, '');
      expect(recorded.student.className, 'Grade 7');
      expect(recorded.record!.status, AttendanceStatus.present);
      expect(recorded.record!.method, 'qr');
      expect(recorded.record!.recordedAt, DateTime.utc(2026, 12, 19, 17, 5));
      final absent = details.rows.last;
      expect(absent.record, isNull);
      expect(absent.status, AttendanceStatus.absent);
    });

    test('setSessionOpen posts close, then reopen when opening, and returns the refreshed session', () async {
      fake.noContent('POST', 'families/fam-1/attendance/sessions/sess-1/close');
      fake.json('GET', 'families/fam-1/attendance/sessions/sess-1', _detailsJson(status: 'closed'));

      final closed = (await repo.setSessionOpen(sessionId: 'sess-1', servantId: 'sv-1', open: false)).valueOrNull!;
      expect(closed.status, SessionStatus.closed);

      fake.routes.clear();
      fake.noContent('POST', 'families/fam-1/attendance/sessions/sess-1/reopen');
      fake.json('GET', 'families/fam-1/attendance/sessions/sess-1', _detailsJson(status: 'open'));

      final reopened = (await repo.setSessionOpen(sessionId: 'sess-1', servantId: 'sv-1', open: true)).valueOrNull!;
      expect(reopened.status, SessionStatus.open);
      expect(fake.sent('POST', 'families/fam-1/attendance/sessions/sess-1/close'), hasLength(1));
      expect(fake.sent('POST', 'families/fam-1/attendance/sessions/sess-1/reopen'), hasLength(1));
    });

    test('markManually puts the status and maps the saved record', () async {
      fake.json('PUT', 'families/fam-1/attendance/sessions/sess-1/records/$_studentId', {
        'recordId': 'rec-55',
        'status': 'late',
      });

      final record = (await repo.markManually(sessionId: 'sess-1', servantId: 'sv-1', studentId: _studentId, status: AttendanceStatus.late)).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/attendance/sessions/sess-1/records/$_studentId')), {'status': 'late'});
      expect(record.id, 'rec-55');
      expect(record.sessionId, 'sess-1');
      expect(record.studentId, _studentId);
      expect(record.status, AttendanceStatus.late);
      expect(record.method, 'manual');
    });

    test('getAssignedStudents reads the first page and forwards a trimmed query only when present', () async {
      fake.json('GET', 'students', _page([
        {'id': 'st-1', 'name': 'Mina', 'gradeName': 'Grade 7', 'className': 'A', 'avatar': '/a.png'},
        {'id': 'st-2', 'name': 'John'},
      ]));

      final students = (await repo.getAssignedStudents(servantId: 'sv-1', query: '  mi ')).valueOrNull!;

      expect(students.map((s) => s.id), ['st-1', 'st-2']);
      expect(students.first.gradeName, 'Grade 7');
      expect(students.first.className, 'A');
      expect(students.last.gradeName, '');
      expect(fake.last('GET', 'students').queryParameters, {'page': 1, 'pageSize': 100, 'q': 'mi'});

      fake.routes.clear();
      fake.json('GET', 'students', _page([]));
      await repo.getAssignedStudents(servantId: 'sv-1', query: '   ');
      expect(fake.last('GET', 'students').queryParameters, {'page': 1, 'pageSize': 100});
    });
  });

  group('QR scan', () {
    test('rejects unsigned QR payloads locally without any request', () async {
      final result = await repo.recordByQr(sessionId: 'sess-1', servantId: 'sv-1', payload: _unsignedPayload);
      expect(result.failureOrNull, const InvalidQrFailure());
      expect(fake.requests, isEmpty);
    });

    test('posts the signed token, refreshes the roster and matches the student', () async {
      fake.json('POST', 'attendance/scan', {
        'recordId': 'rec-1',
        'studentId': _studentId,
        'studentName': 'Student One',
        'status': 'present',
        'pointsAwarded': 5,
      });
      fake.json('GET', 'families/fam-1/attendance/sessions/sess-1', _detailsJson());

      final success = (await repo.recordByQr(sessionId: 'sess-1', servantId: 'sv-1', payload: _signedPayload)).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'attendance/scan')), {'sessionId': 'sess-1', 'token': _signedToken});
      expect(success.record.id, 'rec-1');
      expect(success.record.status, AttendanceStatus.present);
      expect(success.record.method, 'qr');
      expect(success.student.name, 'Student One');
      expect(success.student.id, _studentId);
      expect(success.pointsAwarded, 5);
      expect(success.session.id, 'sess-1');
    });

    test('falls back to the scan response when the student is not in the roster', () async {
      fake.json('POST', 'attendance/scan', {
        'recordId': 'rec-2',
        'studentId': _studentId,
        'studentName': 'Scanned Student',
        'status': 'late',
      });
      fake.json('GET', 'families/fam-1/attendance/sessions/sess-1', {
        'session': _sessionJson(),
        'roster': [],
      });

      final success = (await repo.recordByQr(sessionId: 'sess-1', servantId: 'sv-1', payload: _signedPayload)).valueOrNull!;

      expect(success.student.name, 'Scanned Student');
      expect(success.student.id, _studentId);
      expect(success.student.className, 'Grade 7');
      expect(success.record.status, AttendanceStatus.late);
      expect(success.pointsAwarded, 0);
    });

    test('duplicate_attendance resolves the existing student and record from the roster', () async {
      fake.problem('POST', 'attendance/scan', 409, 'duplicate_attendance');
      fake.json('GET', 'families/fam-1/attendance/sessions/sess-1', _detailsJson(studentStatus: 'present'));

      final result = await repo.recordByQr(sessionId: 'sess-1', servantId: 'sv-1', payload: _signedPayload);

      final failure = result.failureOrNull;
      expect(failure, isA<DuplicateAttendanceFailure>());
      final dup = failure! as DuplicateAttendanceFailure;
      expect(dup.student.id, _studentId);
      expect(dup.student.name, 'Student One');
      expect(dup.record.status, AttendanceStatus.present);
      expect(dup.record.sessionId, 'sess-1');
    });

    test('duplicate_attendance without a matching roster record becomes an unexpected failure', () async {
      fake.problem('POST', 'attendance/scan', 409, 'duplicate_attendance');
      fake.json('GET', 'families/fam-1/attendance/sessions/sess-1', {
        'session': _sessionJson(),
        'roster': [],
      });

      final result = await repo.recordByQr(sessionId: 'sess-1', servantId: 'sv-1', payload: _signedPayload);

      expect(result.failureOrNull, isA<UnexpectedFailure>());
    });

    test('maps every documented backend error code to an attendance failure', () async {
      Future<Failure?> scanError(int status, String code, {String title = 'Request failed', Map<String, List<String>>? errors, String? detail}) async {
        fake.routes.clear();
        fake.on('POST', 'attendance/scan', (_) => FakeApi.problemBody(status, code, title: title, errors: errors, detail: detail));
        return (await repo.recordByQr(sessionId: 'sess-1', servantId: 'sv-1', payload: _signedPayload)).failureOrNull;
      }

      expect(await scanError(400, 'qr_expired'), const ExpiredQrFailure());
      expect(await scanError(409, 'session_closed'), const SessionNotOpenFailure());
      expect(await scanError(403, 'forbidden'), const UnauthorizedServantFailure());
      expect(await scanError(404, 'not_found', title: 'Session not found'), const SessionNotFoundFailure());
      expect(await scanError(404, 'not_found', title: 'Student not found'), const StudentNotFoundFailure());
      expect(
        await scanError(400, 'validation_failed', title: 'Student belongs to another group', errors: {'token': ['bad']}),
        const StudentNotInClassFailure(),
      );
      expect(
        await scanError(400, 'validation_failed', title: 'Invalid token', errors: {'token': ['bad']}),
        const InvalidQrFailure(),
      );
      expect(
        await scanError(400, 'validation_failed', title: 'Not in class', errors: {'studentId': ['x']}),
        const StudentNotInClassFailure(),
      );
    });
  });
}
