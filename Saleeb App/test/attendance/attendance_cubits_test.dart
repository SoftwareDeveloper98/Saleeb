import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/entities/qr_payload.dart';
import 'package:saleeb_app/features/attendance/domain/entities/scan_outcome.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/assigned_students_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/scanner_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/session_detail_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/student_history_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/student_qr_cubit.dart';

import '../helpers/fake_repositories.dart';

const _servant = 'serv-1';

final _now = DateTime.utc(2026, 12, 19, 10);

// Exact notices produced by SessionDetailCubit (escaped to keep source ASCII).
const _openNotice =
    '\u062a\u0645 \u0641\u062a\u062d \u0627\u0644\u062c\u0644\u0633\u0629\u060c \u0627\u0628\u062f\u0623 \u0645\u0633\u062d \u0627\u0644\u0637\u0644\u0627\u0628.';
const _closeNotice =
    '\u062a\u0645 \u0625\u063a\u0644\u0627\u0642 \u0627\u0644\u062c\u0644\u0633\u0629.';
const _markedPrefix =
    '\u062a\u0645 \u062a\u0633\u062c\u064a\u0644 \u0627\u0644\u062d\u0627\u0644\u0629: ';

AttendanceSession _session({
  String id = 's-1',
  SessionStatus status = SessionStatus.open,
  DateTime? at,
}) => AttendanceSession(
  id: id,
  classId: 'c-1',
  className: 'Class A',
  title: 'Session $id',
  scheduledAt: at ?? _now,
  status: status,
  openedAt: status == SessionStatus.open ? _now : null,
  totalStudents: 2,
);

const _ali = AttendanceStudent(
  id: 'u-1',
  name: 'Ali Hassan',
  gradeName: 'Grade 1',
  className: 'Class A',
);
const _mona = AttendanceStudent(
  id: 'u-2',
  name: 'Mona Adel',
  gradeName: 'Grade 1',
  className: 'Class B',
);

AttendanceRecord _record({
  String sessionId = 's-1',
  String studentId = 'u-1',
  AttendanceStatus status = AttendanceStatus.present,
  String method = 'manual',
}) => AttendanceRecord(
  id: 'r-$studentId',
  sessionId: sessionId,
  studentId: studentId,
  status: status,
  recordedAt: _now,
  method: method,
);

ScanSuccess _scanSuccess() => ScanSuccess(
  record: _record(method: 'qr'),
  student: _ali,
  session: _session(),
  pointsAwarded: 5,
);

void main() {
  late FakeAttendanceRepository att;

  setUp(() => att = FakeAttendanceRepository());

  // ------------------------------------------------- AssignedStudentsCubit

  group('AssignedStudentsCubit', () {
    AssignedStudentsCubit build() => AssignedStudentsCubit(
      servantId: _servant,
      getStudents: GetAssignedStudents(att),
    );

    test('starts loading with an empty roster', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.status, LoadStatus.loading);
      expect(cubit.state.students, isEmpty);
      expect(cubit.state.query, isEmpty);
    });

    blocTest<AssignedStudentsCubit, AssignedStudentsState>(
      'load publishes the students and the search query',
      build: () {
        att.studentsHandler = (servantId, query) async {
          expect(servantId, _servant);
          expect(query, 'ali');
          return const Ok([_ali]);
        };
        return build();
      },
      act: (c) => c.load(query: 'ali'),
      expect: () => [
        const AssignedStudentsState(
          status: LoadStatus.success,
          students: [_ali],
          query: 'ali',
        ),
      ],
    );

    blocTest<AssignedStudentsCubit, AssignedStudentsState>(
      'load clears the previous list and keeps the query on failure',
      build: () {
        var calls = 0;
        att.studentsHandler = (_, _) async {
          calls++;
          return calls == 1
              ? const Ok([_ali, _mona])
              : const Result<List<AttendanceStudent>>.err(NetworkFailure());
        };
        return build();
      },
      act: (c) async {
        await c.load();
        await c.load(query: 'mona');
      },
      expect: () => [
        const AssignedStudentsState(
          status: LoadStatus.success,
          students: [_ali, _mona],
        ),
        const AssignedStudentsState(
          status: LoadStatus.failure,
          query: 'mona',
        ),
      ],
    );
  });

  // ---------------------------------------------------------- SessionsCubit

  group('SessionsCubit', () {
    SessionsCubit build() =>
        SessionsCubit(servantId: _servant, getSessions: GetSessions(att));

    blocTest<SessionsCubit, SessionsState>(
      'load publishes the servant sessions',
      build: () {
        att.sessionsHandler = (servantId) async {
          expect(servantId, _servant);
          return Ok([_session(), _session(id: 's-2', status: SessionStatus.closed)]);
        };
        return build();
      },
      act: (c) => c.load(),
      expect: () => [
        const SessionsState(),
        SessionsState(
          status: LoadStatus.success,
          sessions: [_session(), _session(id: 's-2', status: SessionStatus.closed)],
        ),
      ],
    );

    blocTest<SessionsCubit, SessionsState>(
      'reload shows loading again and maps a failure',
      build: () {
        var calls = 0;
        att.sessionsHandler = (_) async {
          calls++;
          return calls == 1
              ? Ok([_session()])
              : const Result<List<AttendanceSession>>.err(NetworkFailure());
        };
        return build();
      },
      act: (c) async {
        await c.load();
        await c.load();
      },
      expect: () => [
        const SessionsState(),
        SessionsState(status: LoadStatus.success, sessions: [_session()]),
        const SessionsState(),
        const SessionsState(status: LoadStatus.failure),
      ],
    );
  });

  // ----------------------------------------------------- SessionDetailCubit

  group('SessionDetailCubit', () {
    late SessionDetails details;

    SessionDetailCubit build() => SessionDetailCubit(
      sessionId: 's-1',
      servantId: _servant,
      getDetails: GetSessionDetails(att),
      setSessionOpen: SetSessionOpen(att),
      markManually: MarkAttendanceManually(att),
    );

    setUp(() {
      details = SessionDetails(
        session: _session(),
        rows: [
          SessionRow(student: _ali, record: _record()),
          const SessionRow(student: _mona),
        ],
      );
      att.detailsHandler = (sessionId, servantId) async {
        expect(sessionId, 's-1');
        expect(servantId, _servant);
        return Ok(details);
      };
    });

    test('load maps the details and exposes all rows', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.details, details);
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.visibleRows, details.rows);
    });

    test('setQuery filters visible rows by trimmed student name', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      cubit.setQuery('  mona ');
      expect(cubit.state.query, '  mona ');
      expect(cubit.state.visibleRows.map((r) => r.student.id), ['u-2']);

      cubit.setQuery('nobody');
      expect(cubit.state.visibleRows, isEmpty);

      cubit.setQuery('   ');
      expect(cubit.state.visibleRows, hasLength(2));
    });

    test('visibleRows is empty before details load', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.visibleRows, isEmpty);
    });

    test('load failure surfaces the failure and keeps the query on silent reload', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      cubit.setQuery('mona');

      att.detailsHandler = (_, _) async =>
          const Result<SessionDetails>.err(UnauthorizedServantFailure());
      await cubit.load(silent: true);

      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.failure, const UnauthorizedServantFailure());
      expect(cubit.state.query, 'mona');
    });

    test('isUnauthorized recognises only the unauthorized failure', () {
      expect(
        SessionDetailCubit.isUnauthorized(const UnauthorizedServantFailure()),
        isTrue,
      );
      expect(SessionDetailCubit.isUnauthorized(const NetworkFailure()), isFalse);
      expect(SessionDetailCubit.isUnauthorized(null), isFalse);
    });

    test('toggleOpen is a no-op before details load', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.toggleOpen();
      expect(att.calls, isNot(contains(startsWith('setSessionOpen'))));
    });

    test('toggleOpen opens a closed session, reloads and shows a notice', () async {
      details = SessionDetails(
        session: _session(status: SessionStatus.closed),
        rows: details.rows,
      );
      att.setOpenHandler = (sessionId, servantId, open) async {
        expect(sessionId, 's-1');
        expect(servantId, _servant);
        expect(open, isTrue);
        details = SessionDetails(
          session: _session(status: SessionStatus.open),
          rows: details.rows,
        );
        return Ok(details.session);
      };
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      final seen = <SessionDetailState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      await cubit.toggleOpen();
      await Future<void>.delayed(Duration.zero);

      expect(att.calls, contains('setSessionOpen:s-1:true'));
      expect(cubit.state.details!.session.isOpen, isTrue);
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.notice, _openNotice);
      expect(seen.first.busy, isTrue);
      expect(seen.last.notice, _openNotice);
    });

    test('toggleOpen closes an open session with the closing notice', () async {
      att.setOpenHandler = (sessionId, servantId, open) async {
        expect(open, isFalse);
        details = SessionDetails(
          session: _session(status: SessionStatus.closed),
          rows: details.rows,
        );
        return Ok(details.session);
      };
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.toggleOpen();

      expect(att.calls, contains('setSessionOpen:s-1:false'));
      expect(cubit.state.details!.session.status, SessionStatus.closed);
      expect(cubit.state.notice, _closeNotice);
      expect(cubit.state.busy, isFalse);
    });

    test('toggleOpen failure clears busy, keeps details and does not reload', () async {
      att.setOpenHandler = (_, _, _) async =>
          const Result<AttendanceSession>.err(SessionNotOpenFailure());
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.toggleOpen();

      expect(cubit.state.busy, isFalse);
      expect(cubit.state.failure, const SessionNotOpenFailure());
      expect(cubit.state.notice, isNull);
      expect(cubit.state.details, details);
      expect(
        att.calls.where((c) => c.startsWith('getSessionDetails')),
        hasLength(1),
      );
    });

    test('markManually records the status, reloads and shows a notice', () async {
      att.markHandler = (sessionId, servantId, studentId, status) async {
        expect(sessionId, 's-1');
        expect(servantId, _servant);
        expect(studentId, 'u-2');
        expect(status, AttendanceStatus.late);
        final record = _record(
          studentId: studentId,
          status: status,
        );
        details = SessionDetails(
          session: details.session,
          rows: [
            details.rows.first,
            SessionRow(student: _mona, record: record),
          ],
        );
        return Ok(record);
      };
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.markManually('u-2', AttendanceStatus.late);

      expect(att.calls, contains('markManually:s-1:u-2:late'));
      expect(cubit.state.details!.rows.last.status, AttendanceStatus.late);
      expect(cubit.state.busy, isFalse);
      expect(
        cubit.state.notice,
        '$_markedPrefix${AttendanceStatus.late.label}',
      );
    });

    test('markManually failure clears busy and keeps the failure', () async {
      att.markHandler = (_, _, _, _) async =>
          const Result<AttendanceRecord>.err(StudentNotInClassFailure());
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.markManually('u-2', AttendanceStatus.present);

      expect(cubit.state.busy, isFalse);
      expect(cubit.state.failure, const StudentNotInClassFailure());
      expect(cubit.state.notice, isNull);
    });

    test('actions while busy are ignored', () async {
      final gate = Completer<Result<AttendanceSession>>();
      att.setOpenHandler = (_, _, _) => gate.future;
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final opening = cubit.toggleOpen();
      expect(cubit.state.busy, isTrue);
      await cubit.toggleOpen();
      await cubit.markManually('u-2', AttendanceStatus.present);
      gate.complete(Ok(details.session));
      await opening;

      expect(
        att.calls.where((c) => c.startsWith('setSessionOpen')),
        hasLength(1),
      );
      expect(att.calls, isNot(contains(startsWith('markManually'))));
      expect(cubit.state.busy, isFalse);
    });
  });

  // ---------------------------------------------------- StudentHistoryCubit

  group('StudentHistoryCubit', () {
    StudentHistoryCubit build() => StudentHistoryCubit(
      studentId: 'u-1',
      getHistory: GetStudentHistory(att),
    );

    blocTest<StudentHistoryCubit, StudentHistoryState>(
      'load maps entries and counts attended statuses (present + late)',
      build: () {
        att.historyHandler = (studentId) async {
          expect(studentId, 'u-1');
          return Ok([
            StudentAttendanceEntry(session: _session(), status: AttendanceStatus.present),
            StudentAttendanceEntry(session: _session(id: 's-2'), status: AttendanceStatus.late),
            StudentAttendanceEntry(session: _session(id: 's-3'), status: AttendanceStatus.absent),
            StudentAttendanceEntry(session: _session(id: 's-4'), status: AttendanceStatus.excused),
          ]);
        };
        return build();
      },
      act: (c) => c.load(),
      expect: () => [
        const StudentHistoryState(),
        StudentHistoryState(
          status: LoadStatus.success,
          entries: [
            StudentAttendanceEntry(session: _session(), status: AttendanceStatus.present),
            StudentAttendanceEntry(session: _session(id: 's-2'), status: AttendanceStatus.late),
            StudentAttendanceEntry(session: _session(id: 's-3'), status: AttendanceStatus.absent),
            StudentAttendanceEntry(session: _session(id: 's-4'), status: AttendanceStatus.excused),
          ],
        ),
      ],
      verify: (c) {
        expect(c.state.attended, 2);
        expect(c.state.rate, 0.5);
      },
    );

    test('empty history has a zero rate', () {
      const state = StudentHistoryState(status: LoadStatus.success);
      expect(state.attended, 0);
      expect(state.rate, 0);
    });

    blocTest<StudentHistoryCubit, StudentHistoryState>(
      'load failure reports the failure and no entries',
      build: () {
        att.historyHandler = (_) async =>
            const Result<List<StudentAttendanceEntry>>.err(NetworkFailure());
        return build();
      },
      act: (c) => c.load(),
      expect: () => [
        const StudentHistoryState(),
        const StudentHistoryState(status: LoadStatus.failure),
      ],
    );
  });

  // -------------------------------------------------------- StudentQrCubit

  group('StudentQrCubit', () {
    StudentQrCubit build() =>
        StudentQrCubit(studentId: 'u-1', getStudentQr: GetStudentQr(att));

    StudentQrCode qr(Duration validFor) => StudentQrCode(
      studentId: 'u-1',
      payload: 'payload',
      issuedAt: DateTime.now(),
      expiresAt: DateTime.now().add(validFor),
    );

    test('load publishes the QR with the remaining seconds', () async {
      final code = qr(const Duration(seconds: 30));
      att.qrHandler = (_) async => Ok(code);
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, StudentQrStatus.ready);
      expect(cubit.state.qr, code);
      expect(cubit.state.secondsLeft, inInclusiveRange(28, 30));
    });

    test('an already-expired QR clamps the countdown to zero', () async {
      final code = qr(const Duration(seconds: -5));
      att.qrHandler = (_) async => Ok(code);
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, StudentQrStatus.ready);
      expect(cubit.state.secondsLeft, 0);
    });

    test('load failure exposes the failure state without a timer', () async {
      att.qrHandler = (_) async =>
          const Result<StudentQrCode>.err(NotFoundFailure('student'));
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, StudentQrStatus.failure);
      expect(cubit.state.qr, isNull);
      expect(cubit.state.secondsLeft, 0);
    });

    test('countdown ticks down every second', () async {
      att.qrHandler = (_) async => Ok(qr(const Duration(seconds: 20)));
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      final initial = cubit.state.secondsLeft;

      await Future<void>.delayed(const Duration(milliseconds: 1150));

      expect(cubit.state.status, StudentQrStatus.ready);
      expect(cubit.state.secondsLeft, lessThan(initial));
      expect(cubit.state.secondsLeft, inInclusiveRange(16, 19));
    });

    test('refreshes the QR automatically when it expires', () async {
      var calls = 0;
      final first = qr(const Duration(milliseconds: 200));
      final second = qr(const Duration(seconds: 30));
      att.qrHandler = (_) async {
        calls++;
        return Ok(calls == 1 ? first : second);
      };
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.qr, first);

      await Future<void>.delayed(const Duration(milliseconds: 1250));

      expect(calls, 2);
      expect(cubit.state.status, StudentQrStatus.ready);
      expect(cubit.state.qr, second);
      expect(cubit.state.secondsLeft, inInclusiveRange(26, 30));
    });

    test('closing cancels the refresh timer', () async {
      att.qrHandler = (_) async => Ok(qr(const Duration(milliseconds: 150)));
      final cubit = build();
      await cubit.load();

      await cubit.close();
      await Future<void>.delayed(const Duration(milliseconds: 350));

      expect(att.calls.where((c) => c.startsWith('getStudentQr')), hasLength(1));
    });
  });

  // ---------------------------------------------------------- ScannerCubit

  group('ScannerCubit', () {
    ScannerCubit build() => ScannerCubit(
      sessionId: 's-1',
      servantId: _servant,
      scanAttendance: ScanAttendance(att),
    );

    final validRaw = QrPayload(
      studentId: 'u-1',
      issuedAt: DateTime.utc(2026, 12, 19, 10),
      nonce: 'n-1',
    ).encode();

    test('starts scanning with no result', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.phase, ScannerPhase.scanning);
      expect(cubit.state.outcome, isNull);
      expect(cubit.state.scanned, 0);
    });

    test('a valid QR is recorded and increments the scanned count', () async {
      final success = _scanSuccess();
      att.recordHandler = (sessionId, servantId, payload) async {
        expect(sessionId, 's-1');
        expect(servantId, _servant);
        expect(payload.studentId, 'u-1');
        expect(payload.nonce, 'n-1');
        return Ok(success);
      };
      final cubit = build();
      addTearDown(cubit.close);
      final seen = <ScannerState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      await cubit.onDetected(validRaw);
      await Future<void>.delayed(Duration.zero);

      expect(seen.first.phase, ScannerPhase.validating);
      expect(cubit.state.phase, ScannerPhase.done);
      expect(cubit.state.outcome, ScanOutcome.success(success));
      expect(cubit.state.scanned, 1);
      expect(att.calls.where((c) => c.startsWith('recordByQr')), hasLength(1));
    });

    test('malformed QR text fails locally without calling the repository', () async {
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.onDetected('not-a-saleeb-code');

      expect(cubit.state.phase, ScannerPhase.done);
      expect(cubit.state.outcome?.failure, const InvalidQrFailure());
      expect(cubit.state.scanned, 0);
      expect(att.calls, isEmpty);
    });

    test('a server attendance failure is shown and does not increment', () async {
      att.recordHandler = (_, _, _) async =>
          const Result<ScanSuccess>.err(ExpiredQrFailure());
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.onDetected(validRaw);

      expect(cubit.state.phase, ScannerPhase.done);
      expect(cubit.state.outcome?.failure, const ExpiredQrFailure());
      expect(cubit.state.outcome?.isSuccess, isFalse);
      expect(cubit.state.scanned, 0);
    });

    test('a non-attendance failure is wrapped as an invalid QR', () async {
      att.recordHandler = (_, _, _) async =>
          const Result<ScanSuccess>.err(NetworkFailure());
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.onDetected(validRaw);

      expect(cubit.state.outcome?.failure, const InvalidQrFailure());
      expect(cubit.state.scanned, 0);
    });

    test('detections are ignored while validating', () async {
      final gate = Completer<Result<ScanSuccess>>();
      att.recordHandler = (_, _, _) => gate.future;
      final cubit = build();
      addTearDown(cubit.close);

      final first = cubit.onDetected(validRaw);
      expect(cubit.state.phase, ScannerPhase.validating);
      await cubit.onDetected(validRaw);
      gate.complete(Ok(_scanSuccess()));
      await first;

      expect(att.calls.where((c) => c.startsWith('recordByQr')), hasLength(1));
      expect(cubit.state.scanned, 1);
    });

    test('resume returns to scanning and keeps the scanned count', () async {
      att.recordHandler = (_, _, _) async => Ok(_scanSuccess());
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.onDetected(validRaw);
      expect(cubit.state.scanned, 1);

      cubit.resume();

      expect(cubit.state.phase, ScannerPhase.scanning);
      expect(cubit.state.outcome, isNull);
      expect(cubit.state.scanned, 1);
    });
  });
}
