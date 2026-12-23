import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/media/media_upload.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/data/remote_feed_repository.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart' show FriendRelation, ProfileLayout, Talent, defaultTalents;
import 'package:saleeb_app/features/profile/domain/talent_catalog.dart' show studentHobbyEmojis;
import 'package:saleeb_app/features/social/domain/social_domain.dart';

/// Public profiles and friendships against `api/v1/users/{id}/profile`,
/// `api/v1/social/*`. Same-family visibility, "students only", the chat flag
/// and the request state machine are enforced by the server.
class RemoteSocialRepository implements SocialRepository {
  RemoteSocialRepository(this._dio);

  final Dio _dio;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e, business: (api) => switch (api.code) {
            'already_friends' => const ValidationFailure('social.err.alreadyFriends'),
            'request_exists' => const ValidationFailure('social.err.requestExists'),
            _ => null,
          }));
    }
  }

  static PersonInfo _person(Map<String, dynamic> j, {String? familyId}) => PersonInfo(
        id: '${j['id']}',
        name: '${j['name']}',
        displayName: '${j['name']}',
        role: UserRole.fromId(j['role'] as String?),
        avatar: j['avatar'] as String?,
        familyId: familyId,
      );

  static FriendStatus _status(String r) => switch (r) {
        'self' => FriendStatus.self,
        'friends' => FriendStatus.friends,
        'requestSent' => FriendStatus.requestSent,
        'requestReceived' => FriendStatus.requestReceived,
        _ => FriendStatus.none,
      };

  static FriendRelation _relation(String r) => switch (r) {
        'friends' => FriendRelation.friends,
        'requestSent' => FriendRelation.requestSent,
        'requestReceived' => FriendRelation.requestReceived,
        'requestRejected' => FriendRelation.requestRejected,
        'requestCancelled' => FriendRelation.requestCancelled,
        _ => FriendRelation.notFriends,
      };

  @override
  Future<Result<SocialProfile>> profile(AppUser viewer, String userId) => _run(() async {
        final d = (await _dio.get<Map<String, dynamic>>('users/$userId/profile')).data!;
        final rel = '${d['relation']}';
        final fam = d['familyId'] as String?;
        final canMedia = rel == 'self' || rel == 'friends' || !viewer.role.isStudent;
        final posts = <dynamic>[];
        if (fam != null && (canMedia || d['role'] != 'student')) {
          final p = (await _dio.get<Map<String, dynamic>>('families/$fam/community/posts', queryParameters: {'authorId': userId, 'pageSize': 50})).data!;
          posts.addAll(p['items'] as List);
        }
        final feed = [for (final p in posts) RemoteFeedRepository.postFrom((p as Map).cast())];
        final photos = [for (final p in posts) if ((p as Map)['kind'] == 'photo' && p['mediaUrl'] != null) '${p['mediaUrl']}'];
        final videos = [for (final p in posts) if ((p as Map)['kind'] == 'video' && p['mediaUrl'] != null) '${p['mediaUrl']}'];
        final selectedTalentIds = [for (final id in (d['talents'] as List? ?? const [])) '$id'];
        final talentOptions = <String, Talent>{for (final talent in defaultTalents) talent.id: talent};
        if (fam != null && selectedTalentIds.isNotEmpty) {
          try {
            final layoutDto = (await _dio.get<Map<String, dynamic>>('families/$fam/profile-layout')).data!;
            final rawLayout = (layoutDto['layout'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
            final layout = ProfileLayout.fromJson({...rawLayout, 'familyId': fam, 'status': 'published'});
            talentOptions.addAll({for (final talent in layout.talents) talent.id: talent});
          } on Object {
            // Default hobby labels still display when a custom family layout is unavailable.
          }
        }
        final talents = [
          for (final id in selectedTalentIds)
            talentOptions[id] ?? Talent(id: id, nameAr: id, nameEn: id, emoji: studentHobbyEmojis[id] ?? ''),
        ];
        return SocialProfile(
          person: _person(d, familyId: fam),
          bio: '${d['bio'] ?? ''}',
          bioEn: '${d['bioEn'] ?? ''}',
          status: _status(rel),
          friendCount: (d['friendCount'] as num).toInt(),
          postCount: (d['postCount'] as num).toInt(),
          canViewMedia: canMedia,
          photos: canMedia ? photos : const [],
          videos: canMedia ? videos : const [],
          posts: canMedia ? feed : const [],
          canChat: d['canChat'] == true,
          mutualCount: (d['mutualCount'] as num).toInt(),
          relation: _relation(rel),
          pendingAvatar: rel == 'self' ? d['pendingAvatar'] as String? : null,
          talents: talents,
        );
      });

  @override
  Future<Result<FriendsOverview>> overview(AppUser viewer) => _run(() async {
        final d = (await _dio.get<Map<String, dynamic>>('social/overview')).data!;
        final now = DateTime.now().toUtc();
        return FriendsOverview(
          friends: [for (final f in (d['friends'] as List)) _person((f as Map).cast())],
          incoming: [
            for (final r in (d['incoming'] as List))
              FriendRequest(from: _person(((r as Map)['from'] as Map).cast()), minutesAgo: now.difference(DateTime.tryParse('${r['createdAt']}')?.toUtc() ?? now).inMinutes.clamp(0, 1 << 30)),
          ],
          sent: [for (final s in (d['sent'] as List)) _person((s as Map).cast())],
        );
      });

  Future<Result<void>> _call(Future<Response<dynamic>> Function() f) => _run(() async {
        await f();
      });

  @override
  Future<Result<void>> updateStudentProfile(AppUser viewer, {required List<String> phraseIds, required List<String> talents, required bool isArabic}) =>
      _call(() => _dio.put<void>('me/profile/bio', data: {'phraseIds': phraseIds, 'isArabic': isArabic, 'talents': talents}));

  @override
  Future<Result<void>> requestAvatar(AppUser viewer, String avatar) => _run<void>(() async {
        final url = await resolveMediaUrl(_dio, avatar, familyId: viewer.familyId);
        await _dio.post<void>('me/profile/avatar-request', data: {'avatar': url});
      });

  @override
  Future<Result<List<AvatarReviewItem>>> pendingAvatars(AppUser viewer) => _run(() async {
        final rows = (await _dio.get<List<dynamic>>('profile/avatar-requests')).data!;
        return [for (final r in rows) AvatarReviewItem(
          studentId: '${(r as Map)['studentId']}',
          studentName: '${r['studentName']}',
          currentAvatar: r['currentAvatar'] as String?,
          pendingAvatar: '${r['pendingAvatar']}',
        )];
      });

  @override
  Future<Result<void>> reviewAvatar(AppUser viewer, String studentId, {required bool approve}) =>
      _call(() => _dio.post<void>('profile/avatar-requests/$studentId/review', data: {'approve': approve}));

  @override
  Future<Result<void>> sendRequest(AppUser viewer, String userId) => _call(() => _dio.post<void>('social/requests/$userId'));
  @override
  Future<Result<void>> cancelRequest(AppUser viewer, String userId) => _call(() => _dio.delete<void>('social/requests/$userId'));
  @override
  Future<Result<void>> accept(AppUser viewer, String userId) => _call(() => _dio.post<void>('social/requests/$userId/accept'));
  @override
  Future<Result<void>> decline(AppUser viewer, String userId) => _call(() => _dio.post<void>('social/requests/$userId/decline'));
  @override
  Future<Result<void>> unfriend(AppUser viewer, String userId) => _call(() => _dio.delete<void>('social/friends/$userId'));

  @override
  Future<Result<List<PersonInfo>>> searchFamilyMembers(AppUser viewer, String query) => _run(() async {
        final d = (await _dio.get<List<dynamic>>('social/search', queryParameters: {'q': query})).data!;
        return [for (final p in d) _person((p as Map).cast(), familyId: viewer.familyId)];
      });

  @override
  Future<Result<List<PersonInfo>>> mutualFriends(AppUser viewer, String userId) => _run(() async {
        final d = (await _dio.get<List<dynamic>>('social/mutual/$userId')).data!;
        return [for (final p in d) _person((p as Map).cast())];
      });

  @override
  Future<Result<void>> updateProfile(AppUser viewer, {String? bio, String? avatar, String? bioEn}) => _run<void>(() async {
        final uploaded = avatar == null ? null : await resolveMediaUrl(_dio, avatar, familyId: viewer.familyId);
        await _dio.put<void>('me/profile', data: {'bio': ?bio, 'avatar': ?uploaded, 'bioEn': ?bioEn});
      });
}
