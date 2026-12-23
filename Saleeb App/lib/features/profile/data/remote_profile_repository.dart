import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/profile/domain/entities/student_profile.dart';
import 'package:saleeb_app/features/profile/domain/repositories/profile_repository.dart';

/// The signed-in student's profile from `GET/PUT api/v1/me/profile`, plus the
/// points total and earned achievements from the gamification module.
///
/// The API serves the *signed-in* person only: another student's id is a
/// not-found here, never somebody else's data. Not stored by the API: church
/// name and guardian details (empty / null, not invented).
class RemoteProfileRepository implements ProfileRepository {
  RemoteProfileRepository(this._dio, this._myId);

  final Dio _dio;
  final String? Function() _myId;

  Future<StudentProfile> _load() async {
    final d = (await _dio.get<Map<String, dynamic>>('me/profile')).data!;
    final fam = d['familyId'] as String?;
    var points = 0;
    var achievements = <Achievement>[];
    if (fam != null) {
      final o = (await _dio.get<Map<String, dynamic>>('families/$fam/gamification/me/overview')).data!;
      points = (o['totalPoints'] as num?)?.toInt() ?? 0;
      final a = (await _dio.get<List<dynamic>>('families/$fam/gamification/achievements')).data!;
      achievements = [
        for (final x in a)
          Achievement(id: '${(x as Map)['id']}', title: '${x['titleAr']}', description: '${x['titleEn'] ?? ''}', icon: 'trophy', unlocked: x['earned'] == true),
      ];
    }
    return StudentProfile(
      id: '${d['id']}',
      fullName: '${d['fullName']}',
      displayName: '${d['displayName']}',
      phone: '${d['phone'] ?? ''}',
      gradeName: '${d['stageName']}',
      className: '${d['groupName']}',
      familyName: '${d['familyName']}',
      churchName: '',
      points: points,
      achievements: achievements,
      avatar: d['avatar'] as String?,
      birthDate: DateTime.tryParse('${d['birthDate'] ?? ''}'),
      confessionFather: (d['confessionFather'] as String?)?.isEmpty ?? true ? null : d['confessionFather'] as String,
      talents: [for (final t in (d['talents'] as List? ?? const [])) '$t'],
      bio: '${d['bio'] ?? ''}',
      bioEn: '${d['bioEn'] ?? ''}',
      gradeNameEn: '${d['stageNameEn'] ?? ''}',
      classNameEn: '${d['groupNameEn'] ?? ''}',
      familyNameEn: '${d['familyNameEn'] ?? ''}',
      confessionFatherEn: '${d['confessionFatherEn'] ?? ''}',
    );
  }

  @override
  Future<Result<StudentProfile>> getProfile(String studentId) async {
    if (studentId != _myId()) return const Result.err(NotFoundFailure('profile'));
    try {
      return Result.ok(await _load());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<StudentProfile>> updateProfile(String studentId, ProfileUpdate update) async {
    if (studentId != _myId()) return const Result.err(NotFoundFailure('profile'));
    try {
      await _dio.put<void>('me/profile', data: {
        'fullName': update.fullName,
        if (update.birthDate != null) 'birthDate': update.birthDate!.toIso8601String(),
        if (update.confessionFather != null) 'confessionFather': update.confessionFather,
        if (update.confessionFatherEn != null) 'confessionFatherEn': update.confessionFatherEn,
        if (update.bio != null) 'bio': update.bio,
        if (update.bioEn != null) 'bioEn': update.bioEn,
        if (update.talents.isNotEmpty) 'talents': update.talents,
      });
      return Result.ok(await _load());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
