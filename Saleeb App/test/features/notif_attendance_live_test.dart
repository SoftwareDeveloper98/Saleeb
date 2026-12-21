@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/attendance/data/remote_attendance_repository.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/entities/qr_payload.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/notifications/data/remote_notifications_repository.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

Future<(dynamic, dynamic)> _login(String id) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: _pw)).valueOrNull!;
  return (dio, user);
}

void main() {
  test('live notifications', skip: _student.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (dio, u) = await _login(_student);
    final repo = RemoteNotificationsRepository(dio);
    final list = (await repo.getNotifications(userId: u.id, isStudent: true)).valueOrNull!;
    expect(list, isNotEmpty);
    final unread = list.where((n) => !n.isRead).toList();
    // ignore: avoid_print
    print('notifications: ${list.length}, unread: ${unread.length}');
    if (unread.isNotEmpty) {
      expect((await repo.markRead(userId: u.id, id: unread.first.id)).isOk, isTrue);
      final after = (await repo.getNotifications(userId: u.id, isStudent: true)).valueOrNull!;
      expect(after.firstWhere((n) => n.id == unread.first.id).isRead, isTrue);
    }
    expect((await repo.markAllRead(userId: u.id, isStudent: true)).isOk, isTrue);
    expect((await repo.getNotifications(userId: u.id, isStudent: true)).valueOrNull!.every((n) => n.isRead), isTrue);
  });

  test('live attendance: QR issue -> scan -> duplicate -> manual -> history', skip: _student.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (sdio, su) = await _login(_student);
    final (tdio, tu) = await _login(_staff);
    final stuRepo = RemoteAttendanceRepository(sdio, () => su.familyId as String?);
    final staff = RemoteAttendanceRepository(tdio, () => tu.familyId as String?);

    // A fresh open session for the student's own group (the Flutter app has no "create session" screen yet).
    final created = await tdio.post<Map<String, dynamic>>('families/${tu.familyId}/attendance/sessions', data: {'groupId': su.classId, 'title': 'live ${DateTime.now().microsecondsSinceEpoch}', 'scheduledAt': DateTime.now().toUtc().toIso8601String()});
    final sessions = (await staff.getSessions(tu.id)).valueOrNull!;
    final open = sessions.firstWhere((s) => s.id == '${created.data!['id']}');
    final details = (await staff.getSessionDetails(sessionId: open.id, servantId: tu.id)).valueOrNull!;
    // ignore: avoid_print
    print('sessions=${sessions.length} new="${open.title}" status=${open.status.name} roster=${details.rows.length}');
    final fresh = details.rows.where((r) => r.record == null && r.student.id != su.id).toList();
    // The student's own QR must belong to a roster of this session for a clean scan; pick a student of that group.
    final qr = (await stuRepo.getStudentQr(su.id)).valueOrNull!;
    final payload = QrPayload.parse(qr.payload)!;
    expect(payload.studentId, su.id);
    expect(payload.token, qr.payload);

    final scan = await staff.recordByQr(sessionId: open.id, servantId: tu.id, payload: payload);
    expect(scan.failureOrNull, isNull);
    expect(scan.valueOrNull!.student.id, su.id);
    // ignore: avoid_print
    print('scan ok: ${scan.valueOrNull!.record.status.name}, points=${scan.valueOrNull!.pointsAwarded}');
    final again = await staff.recordByQr(sessionId: open.id, servantId: tu.id, payload: payload);
    expect(again.failureOrNull, isA<DuplicateAttendanceFailure>());

    // tampered token is rejected by the server
    final bad = QrPayload.parse('${qr.payload.substring(0, qr.payload.length - 2)}00')!;
    expect((await staff.recordByQr(sessionId: open.id, servantId: tu.id, payload: bad)).failureOrNull, isA<InvalidQrFailure>());

    if (fresh.isNotEmpty) {
      final m = await staff.markManually(sessionId: open.id, servantId: tu.id, studentId: fresh.last.student.id, status: AttendanceStatus.late);
      expect(m.failureOrNull, isNull);
      final after = (await staff.getSessionDetails(sessionId: open.id, servantId: tu.id)).valueOrNull!;
      expect(after.rows.firstWhere((r) => r.student.id == fresh.last.student.id).status, AttendanceStatus.late);
    }

    final hist = (await stuRepo.getStudentHistory(su.id)).valueOrNull!;
    // ignore: avoid_print
    print('student history entries: ${hist.length}');
    expect((await staff.setSessionOpen(sessionId: open.id, servantId: tu.id, open: false)).valueOrNull!.status, SessionStatus.closed);
    expect((await staff.recordByQr(sessionId: open.id, servantId: tu.id, payload: payload)).failureOrNull, isA<SessionNotOpenFailure>());
  });
}
