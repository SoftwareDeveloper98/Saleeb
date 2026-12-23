import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/staff/domain/staff_domain.dart';

/// Staff views of students/classes/families against `api/v1/students` and
/// `api/v1/families/*`. The server scopes every list to what the caller may
/// see (own group for a servant, own family for a secretary).
///
/// Not stored by the API: guardian name/phone and talents (returned empty),
/// never invented.
class RemoteStaffRepository implements StaffRepository {
  RemoteStaffRepository(this._dio, this._familyId);

  final Dio _dio;
  final String? Function() _familyId;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on _NoFamily {
      return const Result.err(NotFoundFailure('family'));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  String get _fam => _familyId() ?? (throw _NoFamily());

  Future<List<Map<String, dynamic>>> _pages(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 100; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List? ?? const [])) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  static StudentRow _row(Map<String, dynamic> m) => StudentRow(
    id: '${m['id']}',
    name: '${m['name'] ?? ''}',
    gradeName: '${m['gradeName'] ?? ''}',
    className: '${m['className'] ?? ''}',
    gradeNameEn: '${m['gradeNameEn'] ?? m['stageNameEn'] ?? ''}',
    classNameEn: '${m['classNameEn'] ?? m['groupNameEn'] ?? ''}',
    balance: (m['balance'] as num?)?.toInt() ?? 0,
    avatar: m['avatar'] as String?,
  );

  @override
  Future<Result<List<StudentRow>>> students(String actorId) => _run(() async => [for (final m in await _pages('students')) _row(m)]);

  @override
  Future<Result<StudentDetail>> student(String actorId, String studentId) => _run(() async {
    final d = (await _dio.get<Map<String, dynamic>>('students/$studentId')).data!;
    final birth = DateTime.tryParse('${d['birthDate'] ?? ''}');
    return StudentDetail(
      row: _row((d['row'] as Map).cast<String, dynamic>()),
      familyName: '${d['familyName'] ?? ''}',
      familyNameEn: '${d['familyNameEn'] ?? ''}',
      guardianName: '',
      guardianPhone: '',
      birthDate: birth == null ? '' : '${birth.year}-${birth.month.toString().padLeft(2, '0')}-${birth.day.toString().padLeft(2, '0')}',
      present: (d['present'] as num?)?.toInt() ?? 0,
      absent: (d['absent'] as num?)?.toInt() ?? 0,
      talents: const [],
      canAwardPoints: d['canAwardPoints'] == true,
    );
  });

  @override
  Future<Result<void>> awardPoints({required String actorId, required String studentId, required int amount, required String reason}) => _run(() async {
    await _dio.post<Map<String, dynamic>>('families/$_fam/gamification/points', data: {'studentId': studentId, 'amount': amount, 'reason': reason});
  });

  @override
  Future<Result<List<GroupRow>>> families(String actorId) => _run(() async {
    final out = <GroupRow>[];
    for (final f in await _pages('families')) {
      final d = (await _dio.get<Map<String, dynamic>>('families/${f['id']}')).data!;
      final students = ((d['stats'] as Map?)?['students'] as num?)?.toInt() ?? 0;
      out.add(GroupRow(
        id: '${f['id']}',
        title: '${f['name']}',
        titleEn: '${f['nameEn'] ?? ''}',
        subtitle: '${f['tagline'] ?? ''}',
        subtitleEn: '${f['taglineEn'] ?? ''}',
        count: students,
      ));
    }
    return out;
  });

  @override
  Future<Result<GroupDetail>> family(String actorId, String id) => _run(() async {
    final f = (await _dio.get<Map<String, dynamic>>('families/$id')).data!;
    final students = [for (final m in await _pages('students', query: {'familyId': id})) _row(m)];
    final servants = [for (final m in await _pages('accounts', query: {'familyId': id, 'role': 'servant'})) '${m['fullName']}'];
    return GroupDetail(
      group: GroupRow(
        id: id,
        title: '${f['name']}',
        titleEn: '${f['nameEn'] ?? ''}',
        subtitle: '${f['tagline'] ?? ''}',
        subtitleEn: '${f['taglineEn'] ?? ''}',
        count: students.length,
      ),
      students: students,
      servants: servants,
    );
  });

  @override
  Future<Result<List<GroupRow>>> classes(String actorId) => _run(() async {
    final stages = {for (final s in ((await _dio.get<List<dynamic>>('families/$_fam/stages')).data!)) '${(s as Map)['id']}': ('${s['name']}', '${s['nameEn'] ?? ''}')};
    return [
      for (final g in await _pages('families/$_fam/groups'))
        () {
          final st = stages['${g['stageId']}'];
          return GroupRow(
            id: '${g['id']}',
            title: '${g['name']}',
            titleEn: '${g['nameEn'] ?? ''}',
            subtitle: st?.$1 ?? '',
            subtitleEn: st?.$2 ?? '',
            count: (g['studentCount'] as num?)?.toInt() ?? 0,
          );
        }(),
    ];
  });

  @override
  Future<Result<GroupDetail>> classDetail(String actorId, String id) => _run(() async {
    final groups = await _pages('families/$_fam/groups');
    final g = groups.firstWhere((x) => '${x['id']}' == id, orElse: () => throw _NoFamily());
    final students = [for (final m in await _pages('students', query: {'groupId': id})) _row(m)];
    final servants = [for (final m in await _pages('families/$_fam/groups/$id/members', query: {'role': 'servant'})) '${m['name']}'];
    return GroupDetail(
      group: GroupRow(id: id, title: '${g['name']}', titleEn: '${g['nameEn'] ?? ''}', subtitle: '', count: students.length),
      students: students,
      servants: servants,
    );
  });
}

class _NoFamily implements Exception {}
