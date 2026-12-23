import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/domain/dashboard_domain.dart';

/// Overview numbers from `GET api/v1/families/{familyId}/dashboard`. The server
/// limits every figure to the caller's scope and permission (`reports.view`).
class RemoteDashboardRepository implements DashboardRepository {
  RemoteDashboardRepository(this._dio);

  final Dio _dio;

  Future<String?> _family(AppUser actor) async {
    if (actor.familyId != null) return actor.familyId;
    final d = (await _dio.get<Map<String, dynamic>>('families', queryParameters: {'pageSize': 1})).data!;
    final items = d['items'] as List;
    return items.isEmpty ? null : '${(items.first as Map)['id']}';
  }

  static DateTime _dt(Object? v) => DateTime.tryParse('$v')?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0);

  static SessionStat _session(Map<String, dynamic> s) => SessionStat(
        id: '${s['id']}',
        title: '${s['title']}',
        className: '${s['groupName']}',
        at: _dt(s['scheduledAt']),
        status: '${s['status']}',
        present: (s['present'] as num).toInt(),
        absent: (s['absent'] as num).toInt(),
      );

  @override
  Future<Result<DashboardSummary>> summary(AppUser actor) async {
    try {
      final fam = await _family(actor);
      if (fam == null) return const Result.err(NotFoundFailure('family'));
      final d = (await _dio.get<Map<String, dynamic>>('families/$fam/dashboard')).data!;
      int? families;
      if (actor.role == UserRole.admin) {
        families = ((await _dio.get<Map<String, dynamic>>('families', queryParameters: {'pageSize': 1})).data!['totalCount'] as num?)?.toInt();
      }
      final sessions = [for (final s in (d['recentSessions'] as List? ?? const [])) _session((s as Map).cast())];
      final rate = sessions.isEmpty && (d['sessions30d'] as num) == 0 ? null : (d['attendanceRate30d'] as num).toDouble() / 100;
      return Result.ok(DashboardSummary(
        students: (d['students'] as num).toInt(),
        servants: (d['servants'] as num).toInt(),
        families: families,
        classes: (d['groups'] as num).toInt(),
        attendanceRate: rate,
        pointsTotal: (d['pointsTotal'] as num?)?.toInt() ?? 0,
        sessions: sessions,
        studentsByGrade: [for (final c in (d['studentsByStage'] as List? ?? const [])) MapEntry('${(c as Map)['name']}', (c['count'] as num).toInt())],
        topStudents: [for (final c in (d['topStudents'] as List? ?? const [])) MapEntry('${(c as Map)['name']}', (c['count'] as num).toInt())],
        recentStudents: [for (final p in (d['recentStudents'] as List? ?? const [])) PersonRow(id: '${(p as Map)['id']}', name: '${p['name']}', role: UserRole.student, subtitle: '${p['subtitle'] ?? ''}', avatar: p['avatar'] as String?)],
        upcoming: [for (final s in (d['upcomingSessions'] as List? ?? const [])) _session((s as Map).cast())],
      ));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<List<PersonRow>>> staff(AppUser actor) async {
    try {
      final out = <PersonRow>[];
      for (final role in const ['secretary', 'assistant_secretary', 'servant']) {
        for (var page = 1; page <= 50; page++) {
          final d = (await _dio.get<Map<String, dynamic>>('accounts', queryParameters: {'role': role, 'page': page, 'pageSize': 100, if (actor.familyId != null) 'familyId': actor.familyId})).data!;
          for (final r in (d['items'] as List)) {
            final m = (r as Map).cast<String, dynamic>();
            out.add(PersonRow(id: '${m['id']}', name: '${m['fullName']}', role: UserRole.fromId(m['role'] as String?), subtitle: [for (final g in (m['groupNames'] as List? ?? const [])) '$g'].join(tr('common.listSeparator'))));
          }
          if (d['hasNext'] != true) break;
        }
      }
      return Result.ok(out);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
