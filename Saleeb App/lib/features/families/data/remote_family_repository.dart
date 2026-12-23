import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/media/media_upload.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';

/// Families and their members against `api/v1/families` and `api/v1/accounts`.
/// Permissions (who may create/edit/assign) are decided by the server.
class RemoteFamilyRepository implements FamilyRepository {
  RemoteFamilyRepository(this._dio);

  final Dio _dio;

  Failure _fail(Object e) => apiFailure(
    e,
    business: (api) => switch (api.code) {
      'family_not_empty' => const ValidationFailure('families.err.notEmpty'),
      _ => null,
    },
  );

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on _Local catch (e) {
      return Result.err(e.failure);
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  Future<List<Map<String, dynamic>>> _pages(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 100; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List? ?? const [])) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  static Family _family(Map<String, dynamic> m) {
    final s = (m['stats'] as Map?)?.cast<String, dynamic>();
    return Family(
      id: '${m['id']}',
      name: '${m['name'] ?? ''}',
      nameEn: '${m['nameEn'] ?? ''}',
      description: '${m['description'] ?? ''}',
      descriptionEn: '${m['descriptionEn'] ?? ''}',
      tagline: '${m['tagline'] ?? ''}',
      taglineEn: '${m['taglineEn'] ?? ''}',
      logo: m['logo'] as String?,
      enabled: m['enabled'] != false,
      stats: s == null
          ? const FamilyStats()
          : FamilyStats(
              secretaries: (s['secretaries'] as num?)?.toInt() ?? 0,
              assistants: (s['assistants'] as num?)?.toInt() ?? 0,
              servants: (s['servants'] as num?)?.toInt() ?? 0,
              students: (s['students'] as num?)?.toInt() ?? 0,
              classes: (s['classes'] as num?)?.toInt() ?? 0,
              points: (s['points'] as num?)?.toInt() ?? 0,
              attendanceRate: (s['attendanceRate'] as num?)?.toDouble(),
            ),
    );
  }

  static FamilyMember _member(Map<String, dynamic> m) {
    final groups = (m['groupNames'] as List?)?.cast<dynamic>() ?? const [];
    return FamilyMember(
      id: '${m['id']}',
      name: '${m['fullName'] ?? ''}',
      role: UserRole.fromId(m['role'] as String?),
      className: groups.isEmpty ? null : '${groups.first}',
      active: m['active'] != false,
    );
  }

  Future<Family> _one(String id) async => _family((await _dio.get<Map<String, dynamic>>('families/$id')).data!);

  Future<Map<String, dynamic>> _write(AppUser actor, FamilyDraft d) async {
    final nameEn = d.nameEn.trim();
    final logo = d.logo == null ? null : await resolveMediaUrl(_dio, d.logo!, familyId: actor.familyId);
    return {
      'name': d.name.trim(),
      'description': d.description,
      'tagline': d.tagline,
      'logo': logo,
      'enabled': d.enabled,
      if (nameEn.isNotEmpty) 'nameEn': nameEn,
      if (d.descriptionEn.trim().isNotEmpty) 'descriptionEn': d.descriptionEn,
      if (d.taglineEn.trim().isNotEmpty) 'taglineEn': d.taglineEn,
    };
  }

  @override
  Future<Result<List<Family>>> families(AppUser actor) => _run(() async {
    final rows = await _pages('families');
    // The list endpoint omits statistics; the single-family endpoint has them.
    final out = [for (final r in rows) await _one('${r['id']}')];
    for (final f in out) {
      familyNameCache[f.id] = f.displayName;
    }
    return out;
  });

  @override
  Future<Result<FamilyDetail>> detail(AppUser actor, String familyId) => _run(() async {
    final family = await _one(familyId);
    final members = await _pages('accounts', query: {'familyId': familyId});
    return FamilyDetail(
      family: family,
      members: [for (final m in members) if (UserRole.fromId(m['role'] as String?) != UserRole.admin) _member(m)],
    );
  });

  @override
  Future<Result<List<OrgFamily>>> structure(AppUser actor) => _run(() async {
    final out = <OrgFamily>[];
    for (final r in await _pages('families')) {
      final id = '${r['id']}';
      final family = await _one(id);
      final staff = [for (final m in await _pages('accounts', query: {'familyId': id})) _member(m)];
      FamilyMember? secretary;
      final assistants = <FamilyMember>[];
      final servants = <FamilyMember>[];
      for (final m in staff) {
        switch (m.role) {
          case UserRole.secretary:
            secretary ??= m;
          case UserRole.assistantSecretary:
            assistants.add(m);
          case UserRole.servant:
            servants.add(m);
          case UserRole.student || UserRole.admin:
            break;
        }
      }
      out.add(OrgFamily(family: family, secretary: secretary, assistants: assistants, servants: servants, studentCount: family.stats.students));
    }
    return out;
  });

  @override
  Future<Result<Family>> create(AppUser actor, FamilyDraft draft) => _run(() async {
    final res = await _dio.post<Map<String, dynamic>>('families', data: await _write(actor, draft));
    return _family(res.data!);
  });

  @override
  Future<Result<Family>> update(AppUser actor, String familyId, FamilyDraft draft) => _run(() async {
    await _dio.put<Map<String, dynamic>>('families/$familyId', data: await _write(actor, draft));
    return _one(familyId);
  });

  @override
  Future<Result<void>> setEnabled(AppUser actor, String familyId, bool enabled) => _run(() async {
    final f = await _one(familyId);
    await _dio.put<Map<String, dynamic>>(
      'families/$familyId',
      data: await _write(actor, FamilyDraft(name: f.name, description: f.description, tagline: f.tagline, logo: f.logo, enabled: enabled, nameEn: f.nameEn, descriptionEn: f.descriptionEn, taglineEn: f.taglineEn)),
    );
  });

  @override
  Future<Result<void>> delete(AppUser actor, String familyId) => _run(() async {
    await _dio.delete<void>('families/$familyId');
  });

  @override
  Future<Result<List<FamilyCandidate>>> candidates(AppUser actor, String familyId) => _run(() async {
    final rows = await _pages('accounts', query: {'active': true});
    return [
      for (final m in rows)
        if ('${m['familyId'] ?? ''}' != familyId && UserRole.fromId(m['role'] as String?) != UserRole.admin)
          FamilyCandidate(
            id: '${m['id']}',
            name: '${m['fullName'] ?? ''}',
            role: UserRole.fromId(m['role'] as String?),
            familyId: m['familyId'] as String?,
            familyName: (m['familyName'] as String?)?.isEmpty == true ? null : m['familyName'] as String?,
          ),
    ];
  });

  @override
  Future<Result<void>> assign(AppUser actor, {required String familyId, required String userId, required UserRole role}) => _run(() async {
    await _dio.post<void>('families/$familyId/members', data: {'userId': userId, 'role': role.id});
  });

  @override
  Future<Result<void>> move(AppUser actor, {required String userId, required String toFamilyId}) => _run(() async {
    final from = (await _dio.get<Map<String, dynamic>>('accounts/$userId')).data!;
    final fromId = (from['row'] as Map)['familyId'] as String?;
    if (fromId == null) throw const _Local(NotFoundFailure('family'));
    await _dio.post<void>('families/$fromId/members/$userId/move', data: {'toFamilyId': toFamilyId});
  });

  @override
  Future<Result<void>> remove(AppUser actor, {required String familyId, required String userId}) => _run(() async {
    await _dio.delete<void>('families/$familyId/members/$userId');
  });
}

class _Local implements Exception {
  const _Local(this.failure);
  final Failure failure;
}
