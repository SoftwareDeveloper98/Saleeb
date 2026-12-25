import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_upload.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_repository.dart';

/// "My Account" against `GET/PUT api/v1/me/profile` and the per-family layout
/// `api/v1/families/{id}/profile-layout[/draft|/publish]`. Staff edit their
/// protected account fields through `PUT me/profile`; students manage bio and
/// hobbies through the dedicated student profile route. The published family
/// layout controls which fields and sections the app shows.
///
/// A family with no published layout gets the app's built-in default layout.
/// `restoreDefault` is a draft saved with that default.
class RemoteMyAccountRepository implements MyAccountRepository {
  RemoteMyAccountRepository(this._dio);

  final Dio _dio;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  ProfileLayout _layout(String familyId, Map<String, dynamic> dto, LayoutStatus status) {
    final j = (dto['layout'] as Map?)?.cast<String, dynamic>() ?? const {};
    if (j.isEmpty) return ProfileLayout.defaults(familyId).copyWith(status: status);
    return ProfileLayout.fromJson(
      {...j, 'familyId': familyId, 'status': status.name},
      mergeCatalog: false,
    );
  }

  Future<ProfileLayout> _published(String familyId) async => _layout(familyId, (await _dio.get<Map<String, dynamic>>('families/$familyId/profile-layout')).data!, LayoutStatus.published);

  @override
  Future<Result<MyAccountView>> myAccount(AppUser viewer) => _run(() async {
        final d = (await _dio.get<Map<String, dynamic>>('me/profile')).data!;
        final fam = d['familyId'] as String? ?? viewer.familyId ?? '';
        return MyAccountView(
          studentId: '${d['id']}',
          familyId: fam,
          fullName: '${d['fullName']}',
          displayName: '${d['displayName'] ?? ''}',
          avatar: d['avatar'] as String?,
          bio: '${d['bio'] ?? ''}',
          birthDate: DateTime.tryParse('${d['birthDate'] ?? ''}'),
          familyName: '${d['familyName'] ?? ''}',
          stageName: '${d['stageName'] ?? ''}',
          groupName: '${d['groupName'] ?? ''}',
          confessionFather: '${d['confessionFather'] ?? ''}',
          confessionChurch: '${d['confessionChurch'] ?? ''}',
          bioEn: '${d['bioEn'] ?? ''}',
          familyNameEn: '${d['familyNameEn'] ?? ''}',
          stageNameEn: '${d['stageNameEn'] ?? ''}',
          groupNameEn: '${d['groupNameEn'] ?? ''}',
          confessionFatherEn: '${d['confessionFatherEn'] ?? ''}',
          confessionChurchEn: '${d['confessionChurchEn'] ?? ''}',
          talents: [for (final t in (d['talents'] as List? ?? const [])) '$t'],
          friendCount: (d['friendCount'] as num).toInt(),
          layout: await _published(fam),
        );
      });

  @override
  Future<Result<MyAccountView>> updateProfile(AppUser viewer, Map<String, Object?> changes) async {
    if (changes.isEmpty) return const Result.err(ValidationFailure('acct.err.nothing'));
    for (final k in changes.keys) {
      if (AccountField.protectedKeys.contains(k) || !AccountField.all.contains(k)) return const Result.err(ValidationFailure('acct.err.protected'));
    }
    final body = <String, Object?>{
      if (changes.containsKey(AccountField.fullName)) 'fullName': changes[AccountField.fullName],
      if (changes.containsKey(AccountField.bio)) 'bio': changes[AccountField.bio],
      if (changes.containsKey(AccountField.birthDate)) 'birthDate': changes[AccountField.birthDate] is DateTime ? (changes[AccountField.birthDate] as DateTime).toIso8601String() : changes[AccountField.birthDate],
      if (changes.containsKey(AccountField.confessionFather)) 'confessionFather': changes[AccountField.confessionFather],
      if (changes.containsKey(AccountField.confessionChurch)) 'confessionChurch': changes[AccountField.confessionChurch],
      if (changes.containsKey(AccountField.bioEn)) 'bioEn': changes[AccountField.bioEn],
      if (changes.containsKey(AccountField.confessionFatherEn)) 'confessionFatherEn': changes[AccountField.confessionFatherEn],
      if (changes.containsKey(AccountField.confessionChurchEn)) 'confessionChurchEn': changes[AccountField.confessionChurchEn],
      if (changes.containsKey(AccountField.talents)) 'talents': changes[AccountField.talents],
      if (changes.containsKey(AccountField.picture)) 'avatar': await resolveMediaUrl(_dio, (changes[AccountField.picture] as String?) ?? '', familyId: viewer.familyId),
    };
    final r = await _run(() async {
      await _dio.put<void>('me/profile', data: body);
    });
    if (r.isErr) return Result.err(r.failureOrNull!);
    return myAccount(viewer);
  }

  @override
  Future<List<({String id, String name})>> managedFamilies(AppUser actor) async {
    try {
      final d = (await _dio.get<Map<String, dynamic>>('families', queryParameters: {'pageSize': 100})).data!;
      return [for (final f in (d['items'] as List)) (id: '${(f as Map)['id']}', name: localizedText('${f['name']}', '${f['nameEn'] ?? ''}'))];
    } on Object {
      return const [];
    }
  }

  @override
  Future<Result<LayoutPair>> layouts(AppUser actor, String familyId) => _run(() async {
        final pub = await _published(familyId);
        final d = (await _dio.get<Map<String, dynamic>>('families/$familyId/profile-layout/draft')).data!;
        final draft = _layout(familyId, d, LayoutStatus.draft);
        return LayoutPair(published: pub, draft: draft.toJson().toString() == pub.copyWith(status: LayoutStatus.draft).toJson().toString() ? null : draft);
      });

  @override
  Future<Result<void>> saveDraft(AppUser actor, ProfileLayout draft) => _run(() async {
        await _dio.put<void>('families/${draft.familyId}/profile-layout/draft', data: {'layout': draft.toJson()});
      });

  @override
  Future<Result<void>> publish(AppUser actor, String familyId) => _run(() async {
        await _dio.post<void>('families/$familyId/profile-layout/publish');
      });

  @override
  Future<Result<void>> restoreDefault(AppUser actor, String familyId) => saveDraft(actor, ProfileLayout.defaults(familyId).copyWith(status: LayoutStatus.draft));

  @override
  Future<Result<void>> discardDraft(AppUser actor, String familyId) => _run(() async {
        await _dio.delete<void>('families/$familyId/profile-layout/draft');
      });
}
