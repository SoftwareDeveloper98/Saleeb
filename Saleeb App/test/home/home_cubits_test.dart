import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/home/domain/repositories/home_repository.dart';
import 'package:saleeb_app/features/home/domain/usecases/get_student_home.dart';
import 'package:saleeb_app/features/home/presentation/cubit/servant_home_cubit.dart';
import 'package:saleeb_app/features/home/presentation/cubit/student_home_cubit.dart';

import '../helpers/fake_repositories.dart';

class _MockHomeRepository extends Mock implements HomeRepository {}

final _now = DateTime.utc(2026, 12, 19, 10);

AttendanceSession _session(
  String id, {
  SessionStatus status = SessionStatus.scheduled,
  int dayOffset = 0,
}) => AttendanceSession(
  id: id,
  classId: 'c-1',
  className: 'Class A',
  title: 'Session $id',
  scheduledAt: _now.add(Duration(days: dayOffset)),
  status: status,
);

const _ali = AttendanceStudent(
  id: 'u-1',
  name: 'Ali',
  gradeName: 'Grade 1',
  className: 'Class A',
);
const _mona = AttendanceStudent(
  id: 'u-2',
  name: 'Mona',
  gradeName: 'Grade 1',
  className: 'Class A',
);

StudentHomeData _home() => const StudentHomeData(
  displayName: 'Ali',
  verseReference: 'John 3:16',
  verseText: 'For God so loved the world',
  nextMeeting: null,
  announcementTitle: 'Announcement',
);

void main() {
  // -------------------------------------------------------- StudentHomeCubit

  group('StudentHomeCubit', () {
    late _MockHomeRepository repo;

    setUp(() => repo = _MockHomeRepository());

    StudentHomeCubit build() =>
        StudentHomeCubit(studentId: 'u-1', getHome: GetStudentHome(repo));

    test('starts loading without data', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.status, LoadStatus.loading);
      expect(cubit.state.data, isNull);
    });

    test('load publishes the student home data', () async {
      final data = _home();
      when(() => repo.getStudentHome('u-1')).thenAnswer((_) async => Ok(data));
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data, data);
    });

    test('load failure reports failure without data', () async {
      when(() => repo.getStudentHome('u-1')).thenAnswer(
        (_) async => const Result<StudentHomeData>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.data, isNull);
    });

    test('a silent reload keeps showing the previous data while waiting', () async {
      final first = _home();
      final gate = Completer<Result<StudentHomeData>>();
      var calls = 0;
      when(() => repo.getStudentHome('u-1')).thenAnswer(
        (_) => calls++ == 0 ? Future.value(Ok(first)) : gate.future,
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final reloading = cubit.load(silent: true);
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data, first);

      gate.complete(const Result<StudentHomeData>.err(NetworkFailure()));
      await reloading;
      expect(cubit.state.status, LoadStatus.failure);
    });

    test('closing while loading emits nothing', () async {
      final gate = Completer<Result<StudentHomeData>>();
      when(() => repo.getStudentHome('u-1')).thenAnswer((_) => gate.future);
      final cubit = build();
      final seen = <StudentHomeState>[];
      final sub = cubit.stream.listen(seen.add);

      final loading = cubit.load();
      await cubit.close();
      gate.complete(Ok(_home()));
      await loading;
      await sub.cancel();

      expect(seen, [const StudentHomeState()]);
    });
  });

  // -------------------------------------------------------- ServantHomeCubit

  group('ServantHomeCubit', () {
    late FakeAttendanceRepository att;

    setUp(() => att = FakeAttendanceRepository());

    ServantHomeCubit build() => ServantHomeCubit(
      servantId: 'serv-1',
      getSessions: GetSessions(att),
      getStudents: GetAssignedStudents(att),
    );

    group('derived getters', () {
      late ServantHomeCubit cubit;

      setUp(() {
        att.sessionsHandler = (_) async => const Ok([]);
        att.studentsHandler = (_, _) async => const Ok([]);
        cubit = build();
      });

      tearDown(() => cubit.close());

      test('activeSession prefers an open session over scheduled ones', () {
        final state = ServantHomeState(
          status: LoadStatus.success,
          sessions: [
            _session('scheduled-near', dayOffset: 1),
            _session('open', status: SessionStatus.open, dayOffset: 5),
            _session('scheduled-far', dayOffset: 3),
          ],
        );
        expect(state.activeSession?.id, 'open');
      });

      test('activeSession falls back to the nearest upcoming scheduled session', () {
        final state = ServantHomeState(
          status: LoadStatus.success,
          sessions: [
            _session('far', dayOffset: 4),
            _session('closed', status: SessionStatus.closed, dayOffset: -1),
            _session('near', dayOffset: 1),
            _session('mid', dayOffset: 2),
          ],
        );
        expect(state.activeSession?.id, 'near');
      });

      test('activeSession is null when only closed sessions exist', () {
        final state = ServantHomeState(
          status: LoadStatus.success,
          sessions: [_session('closed', status: SessionStatus.closed)],
        );
        expect(state.activeSession, isNull);
      });

      test('lastClosed returns the first closed session or null', () {
        final none = const ServantHomeState(status: LoadStatus.success);
        expect(none.lastClosed, isNull);

        final state = ServantHomeState(
          status: LoadStatus.success,
          sessions: [
            _session('open', status: SessionStatus.open),
            _session('closed-1', status: SessionStatus.closed),
            _session('closed-2', status: SessionStatus.closed),
          ],
        );
        expect(state.lastClosed?.id, 'closed-1');
      });
    });

    test('load combines sessions and the assigned student count', () async {
      att.sessionsHandler = (servantId) async {
        expect(servantId, 'serv-1');
        return Ok([
          _session('open', status: SessionStatus.open),
          _session('next', dayOffset: 1),
        ]);
      };
      att.studentsHandler = (servantId, query) async {
        expect(servantId, 'serv-1');
        expect(query, isEmpty);
        return const Ok([_ali, _mona]);
      };
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.studentCount, 2);
      expect(cubit.state.sessions.map((s) => s.id), ['open', 'next']);
      expect(cubit.state.activeSession?.id, 'open');
    });

    test('sessions failure alone still succeeds with the student count', () async {
      att.sessionsHandler = (_) async =>
          const Result<List<AttendanceSession>>.err(NetworkFailure());
      att.studentsHandler = (_, _) async => const Ok([_ali]);
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.studentCount, 1);
      expect(cubit.state.sessions, isEmpty);
    });

    test('students failure alone still succeeds with the sessions', () async {
      final sessions = [_session('open', status: SessionStatus.open)];
      att.sessionsHandler = (_) async => Ok(sessions);
      att.studentsHandler = (_, _) async =>
          const Result<List<AttendanceStudent>>.err(NetworkFailure());
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.studentCount, 0);
      expect(cubit.state.sessions, sessions);
    });

    test('both failures report failure', () async {
      att.sessionsHandler = (_) async =>
          const Result<List<AttendanceSession>>.err(NetworkFailure());
      att.studentsHandler = (_, _) async =>
          const Result<List<AttendanceStudent>>.err(NetworkFailure());
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state, const ServantHomeState(status: LoadStatus.failure));
    });

    test('closing while loading emits nothing', () async {
      final gate = Completer<Result<List<AttendanceSession>>>();
      att.sessionsHandler = (_) => gate.future;
      att.studentsHandler = (_, _) async => const Ok([_ali]);
      final cubit = build();
      final seen = <ServantHomeState>[];
      final sub = cubit.stream.listen(seen.add);

      final loading = cubit.load();
      await cubit.close();
      gate.complete(const Ok([]));
      await loading;
      await sub.cancel();

      expect(seen, isEmpty);
    });
  });
}
