import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';
import 'package:saleeb_app/features/org/domain/org_repository.dart';

/// Families, stages, groups and memberships against `api/v1/families/*` and `api/v1/org/*`.
/// Every rule (who may assign whom, same family, one active student group, status checks,
/// who may announce to which audience) is enforced by the server.
class RemoteOrgRepository implements OrgRepository {
  RemoteOrgRepository(this._dio);

  final Dio _dio;
  final ValueNotifier<int> _changes = ValueNotifier(0);

  /// Learned from [tree]; the interface gives ids without the family.
  final Map<String, String> _stageFamily = {};
  final Map<String, String> _groupFamily = {};
  final Map<String, String> _studentGroup = {};

  @override
  Listenable get changes => _changes;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on _Fail catch (e) {
      return Result.err(e.failure);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  Future<List<Map<String, dynamic>>> _pages(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 100; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List)) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  static OrgPerson _person(Map<String, dynamic> m, {String? family}) => OrgPerson(
        id: '${m['userId'] ?? m['id']}',
        name: '${m['name'] ?? m['fullName']}',
        role: UserRole.fromId((m['role'] ?? 'student') as String),
        familyId: family ?? m['familyId'] as String?,
        active: m['active'] != false,
        avatar: m['avatar'] as String?,
      );

  String _famOfStage(String stageId) => _stageFamily[stageId] ?? (throw const _Fail(NotFoundFailure('stage')));
  String _famOfGroup(String groupId) => _groupFamily[groupId] ?? (throw const _Fail(NotFoundFailure('group')));

  @override
  Future<Result<List<FamilyNode>>> tree(AppUser actor, {String? familyId}) => _run(() async {
        final fams = await _pages('families');
        final out = <FamilyNode>[];
        for (final f in fams) {
          final fid = '${f['id']}';
          if (familyId != null && fid != familyId) continue;
          final tree = (await _dio.get<List<dynamic>>('families/$fid/org/tree')).data!;
          final stageRows = {for (final s in ((await _dio.get<List<dynamic>>('families/$fid/stages')).data!)) '${(s as Map)['id']}': s.cast<String, dynamic>()};
          final groupRows = {for (final g in await _pages('families/$fid/groups')) '${g['id']}': g};
          final placed = <String>{};
          final stages = <StageNode>[];
          for (final st in tree) {
            final sid = '${(st as Map)['id']}';
            _stageFamily[sid] = fid;
            final groups = <GroupNode>[];
            for (final g in (st['groups'] as List)) {
              final gid = '${(g as Map)['id']}';
              _groupFamily[gid] = fid;
              final members = await _pages('families/$fid/groups/$gid/members');
              final people = [for (final m in members) _person(m, family: fid)];
              final students = [for (final p in people) if (p.role == UserRole.student) p];
              final servantOf = {for (final m in members) if (m['role'] == 'student' && m['servantId'] != null) '${m['userId'] ?? m['id']}': '${m['servantId']}'};
              final servantIds = {for (final p in people) if (p.role == UserRole.servant) p.id};
              for (final s in students) {
                placed.add(s.id);
                _studentGroup[s.id] = gid;
              }
              groups.add(GroupNode(
                group: OrgGroup(id: gid, familyId: fid, stageId: sid, name: '${g['name']}', nameEn: '${g['nameEn'] ?? groupRows[gid]?['nameEn'] ?? ''}', order: (groupRows[gid]?['order'] as num?)?.toInt() ?? 0, status: OrgStatus.parse(groupRows[gid]?['status'])),
                assistants: [for (final p in people) if (p.role == UserRole.assistantSecretary) p],
                servants: [for (final p in people) if (p.role == UserRole.servant) ServantNode(person: p, students: [for (final st in students) if (servantOf[st.id] == p.id) st])],
                unassigned: [for (final st in students) if (!servantIds.contains(servantOf[st.id])) st],
              ));
            }
            stages.add(StageNode(stage: Stage(id: sid, familyId: fid, name: '${st['name']}', nameEn: '${st['nameEn'] ?? stageRows[sid]?['nameEn'] ?? ''}', order: (stageRows[sid]?['order'] as num?)?.toInt() ?? 0, status: OrgStatus.parse(stageRows[sid]?['status'])), groups: groups));
          }
          final secretaries = await _pages('accounts', query: {'role': 'secretary', 'familyId': fid});
          final allStudents = await _pages('accounts', query: {'role': 'student', 'familyId': fid});
          final stats = f['stats'] as Map?;
          out.add(FamilyNode(
            familyId: fid,
            name: '${f['name']}',
            nameEn: '${f['nameEn'] ?? ''}',
            description: '${f['description'] ?? ''}',
            descriptionEn: '${f['descriptionEn'] ?? ''}',
            logo: f['logo'] as String?,
            enabled: f['enabled'] != false,
            secretary: secretaries.isEmpty ? null : _person(secretaries.first, family: fid),
            stages: stages,
            unplaced: [for (final s in allStudents) if (!placed.contains('${s['id']}')) _person(s, family: fid)],
            stats: OrgStats(
              stages: stages.length,
              groups: stages.fold(0, (n, s) => n + s.groups.length),
              assistants: (stats?['assistants'] as num?)?.toInt() ?? 0,
              servants: (stats?['servants'] as num?)?.toInt() ?? 0,
              students: (stats?['students'] as num?)?.toInt() ?? 0,
              points: (stats?['points'] as num?)?.toInt() ?? 0,
              attendanceRate: ((stats?['attendanceRate'] as num?)?.toDouble() ?? -1) < 0 ? null : (stats!['attendanceRate'] as num).toDouble() / 100,
            ),
          ));
        }
        return out;
      });

  @override
  Future<Result<List<OrgCandidate>>> candidates(AppUser actor, {required String familyId, required OrgCandidateKind kind, String? groupId}) => _run(() async {
        final role = switch (kind) {
          OrgCandidateKind.secretary => 'secretary',
          OrgCandidateKind.assistant => 'assistant_secretary',
          OrgCandidateKind.servant => 'servant',
          OrgCandidateKind.student => 'student',
        };
        return [for (final r in await _pages('accounts', query: {'role': role, 'familyId': familyId, 'active': true})) OrgCandidate(person: _person(r, family: familyId))];
      });

  @override
  Future<Result<List<OrgAuditEntry>>> audit(AppUser actor, {String? familyId}) => _run(() async {
        final rows = (await _dio.get<List<dynamic>>('org/audit', queryParameters: {'familyId': ?familyId})).data!;
        return [
          for (final e in rows)
            OrgAuditEntry(
              id: '${(e as Map)['id']}',
              at: DateTime.tryParse('${e['at']}')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
              actorId: '${e['actorId'] ?? ''}',
              action: '${e['action']}',
              familyId: e['familyId'] as String?,
              targetId: e['targetId'] as String?,
              detail: '${e['detail'] ?? ''}',
            ),
        ];
      });

  @override
  Future<Result<OrgMine>> mine(AppUser actor) => _run(() async {
        final fam = actor.familyId;
        if (fam == null) return const OrgMine(groups: [], students: []);
        final nodes = (await tree(actor, familyId: fam)).valueOrNull ?? const [];
        final groups = <GroupNode>[
          for (final f in nodes)
            for (final s in f.stages)
              for (final g in s.groups)
                if (g.assistants.any((p) => p.id == actor.id) || g.servants.any((s) => s.person.id == actor.id)) g,
        ];
        return OrgMine(groups: groups, students: [for (final g in groups) ...g.unassigned]);
      });

  @override
  Future<Result<OrgPlacement?>> placement(AppUser actor) => _run(() async {
        final r = await _dio.get<Map<String, dynamic>>('org/me/placement');
        final d = r.data;
        if (r.statusCode == 204 || d == null || d.isEmpty) return null;
        return OrgPlacement(
          family: '${d['family']}',
          stage: '${d['stage']}',
          group: '${d['group']}',
          secretary: d['secretary'] as String?,
          servant: d['servant'] as String?,
          assistants: [for (final a in (d['assistants'] as List? ?? const [])) '$a'],
          familyEn: '${d['familyEn'] ?? ''}',
          stageEn: '${d['stageEn'] ?? ''}',
          groupEn: '${d['groupEn'] ?? ''}',
        );
      });

  // ---- structure
  @override
  Future<Result<String?>> createStage(AppUser actor, String familyId, String name, {String description = ''}) => _run(() async {
        final r = (await _dio.post<Map<String, dynamic>>('families/$familyId/stages', data: {'name': name})).data!;
        _stageFamily['${r['id']}'] = familyId;
        _changes.value++;
        return '${r['id']}';
      });

  @override
  Future<Result<String?>> updateStage(AppUser actor, String stageId, String name, {String description = ''}) => _run(() async {
        final fam = _famOfStage(stageId);
        await _dio.put<void>('families/$fam/stages/$stageId', data: {'name': name});
        _changes.value++;
        return stageId;
      });

  @override
  Future<Result<String?>> setStageStatus(AppUser actor, String stageId, OrgStatus status) => _run(() async {
        await _dio.post<void>('families/${_famOfStage(stageId)}/stages/$stageId/status', data: {'status': status.name});
        _changes.value++;
        return stageId;
      });

  @override
  Future<Result<String?>> createGroup(AppUser actor, String stageId, String name, {String description = ''}) => _run(() async {
        final fam = _famOfStage(stageId);
        final r = (await _dio.post<Map<String, dynamic>>('families/$fam/groups', data: {'stageId': stageId, 'name': name})).data!;
        _groupFamily['${r['id']}'] = fam;
        _changes.value++;
        return '${r['id']}';
      });

  @override
  Future<Result<String?>> updateGroup(AppUser actor, String groupId, String name, {String description = ''}) => _run(() async {
        final fam = _famOfGroup(groupId);
        final cur = (await _pages('families/$fam/groups')).firstWhere((g) => '${g['id']}' == groupId, orElse: () => throw const _Fail(NotFoundFailure('group')));
        await _dio.put<void>('families/$fam/groups/$groupId', data: {'stageId': cur['stageId'], 'name': name, 'order': cur['order'] ?? 0});
        _changes.value++;
        return groupId;
      });

  @override
  Future<Result<String?>> setGroupStatus(AppUser actor, String groupId, OrgStatus status) => _run(() async {
        await _dio.post<void>('families/${_famOfGroup(groupId)}/groups/$groupId/status', data: {'status': status.name});
        _changes.value++;
        return groupId;
      });

  // ---- people
  Future<String?> _member(String groupId, String userId, String role, {String? servantId}) async {
    await _dio.post<void>('families/${_famOfGroup(groupId)}/groups/$groupId/members', data: {'userId': userId, 'role': role, 'servantId': ?servantId});
    _changes.value++;
    return userId;
  }

  Future<String?> _unmember(String groupId, String userId) async {
    await _dio.delete<void>('families/${_famOfGroup(groupId)}/groups/$groupId/members/$userId');
    _changes.value++;
    return userId;
  }

  @override
  Future<Result<String?>> assignAssistant(AppUser actor, String groupId, String userId) => _run(() => _member(groupId, userId, 'assistant_secretary'));
  @override
  Future<Result<String?>> unassignAssistant(AppUser actor, String groupId, String userId) => _run(() => _unmember(groupId, userId));
  @override
  Future<Result<String?>> assignServant(AppUser actor, String groupId, String userId) => _run(() => _member(groupId, userId, 'servant'));

  @override
  Future<Result<String?>> unassignServant(AppUser actor, String groupId, String userId, {String? moveStudentsTo}) => _run(() async {
        await _dio.delete<void>('families/${_famOfGroup(groupId)}/groups/$groupId/members/$userId', queryParameters: {'moveStudentsTo': ?moveStudentsTo});
        _changes.value++;
        return userId;
      });

  @override
  Future<Result<String?>> moveServant(AppUser actor, String userId, String fromGroupId, String toGroupId, {bool withStudents = true}) => _run(() async {
        await _dio.post<void>('families/${_famOfGroup(fromGroupId)}/groups/$fromGroupId/members/$userId/move', data: {'toGroupId': toGroupId, 'withStudents': withStudents});
        _changes.value++;
        return userId;
      });

  @override
  Future<Result<String?>> placeStudent(AppUser actor, String studentId, String groupId, {String? servantId}) => _run(() async {
        final r = await _member(groupId, studentId, 'student', servantId: servantId);
        _studentGroup[studentId] = groupId;
        return r;
      });

  @override
  Future<Result<String?>> unplaceStudent(AppUser actor, String studentId) => _run(() async {
        final g = _studentGroup[studentId] ?? (throw const _Fail(NotFoundFailure('placement')));
        final r = await _unmember(g, studentId);
        _studentGroup.remove(studentId);
        return r;
      });

  @override
  Future<Result<int>> notify(AppUser actor, {required String audience, required String title, required String body}) => _run(() async {
        final r = (await _dio.post<Map<String, dynamic>>('org/announce', data: {'audience': audience, 'title': title, 'body': body})).data!;
        return (r['reached'] as num?)?.toInt() ?? 0;
      });

  @override
  Future<Result<String?>> changeSecretary(AppUser actor, String familyId, String? userId) => _run(() async {
        await _dio.put<void>('families/$familyId/secretary', data: {'userId': userId});
        _changes.value++;
        return userId;
      });
}

class _Fail implements Exception {
  const _Fail(this.failure);
  final Failure failure;
}
