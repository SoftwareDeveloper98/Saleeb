import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/media/media_upload.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';

/// Community posts, comments, likes and reports against
/// `api/v1/families/{familyId}/community/*`. Visibility, who may edit/delete,
/// publishing grants and moderation rights are decided by the server.
///
/// Reactions (with per-kind counts), comment likes, per-user blocking, reports on
/// posts/comments/profiles/photos and the moderators' review, warnings, notes and log
/// are all served by the API. Comments can only be added to posts and reels
/// (reels are posts stored with kind `video`/`photo`).
class RemoteFeedRepository implements FeedRepository, ModerationRepository {
  RemoteFeedRepository(this._dio);

  final Dio _dio;

  String _c(AppUser u) => 'families/${u.familyId}/community';

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e, business: (api) => switch (api.code) {
            'duplicate_report' => const ValidationFailure('community.err.alreadyReported'),
            'already_handled' => const ValidationFailure('community.err.alreadyHandled'),
            _ => null,
          }));
    }
  }

  Result<T> _unsupported<T>(String op) => Result.err(ApiUnsupportedFailure('community.$op'));

  static DateTime _dt(Object? v) => DateTime.tryParse('$v')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  // The API returns the author's role (`authorRole`); fall back to a plain member.
  static PersonInfo _person(String id, String name, String? avatar, String? familyId, {String? role}) =>
      PersonInfo(id: id, name: name, displayName: name, role: UserRole.fromId(role), avatar: avatar, familyId: familyId);

  static FeedPost postFrom(Map<String, dynamic> j) {
    final counts = <String, int>{
      for (final e in ((j['reactions'] as Map?) ?? const {}).entries)
        if (((e.value as num?)?.toInt() ?? 0) > 0) '${e.key}': (e.value as num).toInt(),
    };
    final media = j['mediaUrl'] as String?;
    final isVideo = j['kind'] == 'video' ||
        (media != null && MediaRef.isVideo(media));
    final mediaRef = media == null || media.isEmpty
        ? null
        : (isVideo && !MediaRef.isVideo(media) ? MediaRef.video(media) : media);
    return FeedPost(
      id: '${j['id']}',
      author: _person('${j['authorId']}', '${j['authorName']}', j['authorAvatar'] as String?, '${j['familyId']}', role: j['authorRole'] as String?),
      text: '${j['text'] ?? ''}',
      createdAt: _dt(j['createdAt']),
      media: [?mediaRef],
      reactions: counts,
      myReaction: j['myReaction'] as String?,
      commentCount: (j['comments'] as num?)?.toInt() ?? 0,
      pinned: j['pinned'] == true,
      edited: false,
      canEdit: j['canEdit'] == true,
      canDelete: j['canDelete'] == true,
      textEn: '${j['textEn'] ?? ''}',
    );
  }

  static FeedComment commentFrom(Map<String, dynamic> j) => FeedComment(
        id: '${j['id']}',
        author: _person('${j['authorId']}', '${j['authorName']}', null, null, role: j['authorRole'] as String?),
        text: '${j['text']}',
        createdAt: _dt(j['createdAt']),
        parentId: j['parentId'] as String?,
        likes: (j['likes'] as num?)?.toInt() ?? 0,
        liked: j['likedByMe'] == true,
        canDelete: j['canDelete'] == true,
        textEn: j['textEn'] as String?,
      );

  Future<List<Map<String, dynamic>>> _all(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 50; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List)) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  // ------------------------------------------------------------------ feed
  @override
  Future<Result<List<FeedPost>>> getFeed(AppUser viewer) => _run(() async => [for (final p in await _all('${_c(viewer)}/posts')) postFrom(p)]);

  @override
  Future<Result<PageResult<FeedPost>>> getFeedPage(AppUser viewer, PageRequest request) => _run(() async {
        final page = request.cursor != null ? int.tryParse(request.cursor!) ?? 1 : request.page;
        final d = (await _dio.get<Map<String, dynamic>>('${_c(viewer)}/posts', queryParameters: {'page': page, 'pageSize': request.size, if (request.query.isNotEmpty) 'q': request.query})).data!;
        final hasNext = d['hasNext'] == true;
        return PageResult<FeedPost>([for (final p in (d['items'] as List)) postFrom((p as Map).cast())], nextCursor: hasNext ? '${page + 1}' : null, hasMore: hasNext, total: (d['totalCount'] as num?)?.toInt());
      });

  @override
  Future<Result<PostThread>> getThread(AppUser viewer, String postId) => _run(() async {
        final post = postFrom((await _dio.get<Map<String, dynamic>>('${_c(viewer)}/posts/$postId')).data!);
        final comments = [for (final c in await _all('${_c(viewer)}/posts/$postId/comments')) commentFrom(c)];
        return PostThread(post: post, comments: comments);
      });

  static bool _isVideo(String url) {
    final u = url.toLowerCase().split('?').first;
    return u.endsWith('.mp4') || u.endsWith('.mov') || u.endsWith('.webm');
  }

  @override
  Future<Result<void>> createPost(AppUser viewer, {required String text, List<String> media = const [], String? textEn}) => _run(() async {
        final raw = media.isEmpty ? null : media.first;
        final url = raw == null ? null : await resolveMediaUrl(_dio, raw, familyId: viewer.familyId);
        final video = raw != null && (MediaRef.isVideo(raw) || _isVideo(url ?? raw));
        final en = textEn?.trim() ?? '';
        await _dio.post<void>('${_c(viewer)}/posts', data: {'text': text, 'mediaUrl': url, 'kind': url == null ? 'text' : (video ? 'video' : 'photo'), if (en.isNotEmpty) 'textEn': en});
      });

  @override
  Future<Result<void>> editPost(AppUser viewer, String id, String text, {String? textEn}) => _run(() async {
        final cur = (await _dio.get<Map<String, dynamic>>('${_c(viewer)}/posts/$id')).data!;
        final en = textEn?.trim() ?? '';
        await _dio.put<void>('${_c(viewer)}/posts/$id', data: {'text': text, 'mediaUrl': cur['mediaUrl'], 'kind': cur['kind'], if (en.isNotEmpty) 'textEn': en});
      });

  @override
  Future<Result<void>> deletePost(AppUser viewer, String id) => _run(() async {
        await _dio.delete<void>('${_c(viewer)}/posts/$id');
      });

  /// Sets (or, with `null`, clears) the caller's reaction; the server keeps one per user and counts each kind.
  @override
  Future<Result<void>> react(AppUser viewer, String postId, String? reaction) => _run(() async {
        final path = '${_c(viewer)}/interaction/community/$postId/reaction';
        if (reaction == null) {
          await _dio.delete<void>(path);
        } else {
          await _dio.put<void>(path, data: {'reaction': reaction});
        }
      });

  @override
  Future<Result<void>> addComment(AppUser viewer, String targetType, String targetId, String text, {String? parentId, String? textEn}) async {
    if (targetType != 'post' && targetType != 'reel') return _unsupported('comment.$targetType');
    return _run(() async {
      final en = textEn?.trim() ?? '';
      await _dio.post<void>('${_c(viewer)}/posts/$targetId/comments', data: {'text': text, 'parentId': parentId, if (en.isNotEmpty) 'textEn': en});
    });
  }

  @override
  Future<Result<void>> likeComment(AppUser viewer, String commentId) => _run(() async {
        await _dio.post<void>('community/comments/$commentId/like');
      });

  @override
  Future<Result<void>> deleteComment(AppUser viewer, String commentId) => _run(() async {
        await _dio.delete<void>('community/comments/$commentId');
      });

  /// Delete a comment when the post is known.
  Future<Result<void>> deleteCommentOf(AppUser viewer, String postId, String commentId) => _run(() async {
        await _dio.delete<void>('${_c(viewer)}/posts/$postId/comments/$commentId');
      });

  @override
  Future<Result<List<FeedComment>>> comments(AppUser viewer, String targetType, String targetId) async {
    if (targetType != 'post' && targetType != 'reel') return _unsupported('comment.$targetType');
    return _run(() async => [for (final c in await _all('${_c(viewer)}/posts/$targetId/comments')) commentFrom(c)]);
  }

  @override
  Future<Result<void>> report(AppUser viewer, String targetType, String targetId, String reason, {String? mediaUrl, String? reasonEn}) => _run(() async {
        final uploaded = mediaUrl == null ? null : await resolveMediaUrl(_dio, mediaUrl, familyId: viewer.familyId);
        final en = reasonEn?.trim() ?? '';
        await _dio.post<void>('${_c(viewer)}/reports', data: {'targetType': targetType, 'targetId': targetId, 'reason': reason, 'mediaUrl': ?uploaded, if (en.isNotEmpty) 'reasonEn': en});
      });

  @override
  Future<Result<void>> blockUser(AppUser viewer, String userId) => _run(() async {
        await _dio.put<void>('community/blocks/$userId');
      });

  // ------------------------------------------------------------- moderation
  Future<List<Map<String, dynamic>>> _reports(AppUser actor, {String? status}) => _all('${_c(actor)}/reports', query: {'status': ?status});

  @override
  Future<Result<List<ContentReport>>> reports(AppUser viewer) => _run(() async {
        final rows = await _reports(viewer, status: 'open');
        return [
          for (final r in rows)
            ContentReport(
              id: '${r['id']}',
              targetType: '${r['targetType']}',
              targetId: '${r['targetId']}',
              reason: '${r['reason']}',
              reporter: _person('${r['reporterId']}', '${r['reporterName']}', null, null),
              excerpt: '${r['excerpt'] ?? ''}',
              resolved: r['status'] != 'open',
              reasonEn: '${r['reasonEn'] ?? ''}',
            ),
        ];
      });

  @override
  Future<Result<void>> resolveReport(AppUser viewer, String reportId, {required bool removeContent}) => _run(() async {
        await _dio.post<void>('${_c(viewer)}/reports/$reportId/resolve', data: {'action': removeContent ? 'hide' : 'resolve'});
      });

  static ReportStatus _rs(String? s) => switch (s) {
        'open' => ReportStatus.pending,
        'dismissed' => ReportStatus.dismissed,
        _ => ReportStatus.actioned,
      };

  @override
  Future<Result<List<ModerationReport>>> moderationReports(AppUser actor, {ReportStatus? status}) => _run(() async {
        final rows = await _reports(actor);
        final out = <ModerationReport>[];
        for (final r in rows) {
          final st = _rs(r['status'] as String?);
          if (status != null && st != status) continue;
          out.add(ModerationReport(
            id: '${r['id']}',
            targetType: '${r['targetType']}',
            targetId: '${r['targetId']}',
            reason: '${r['reason']}',
            reasonEn: '${r['reasonEn'] ?? ''}',
            reporterName: '${r['reporterName']}',
            excerpt: '${r['excerpt'] ?? ''}',
            status: st,
            createdAt: _dt(r['createdAt']),
            contentRemoved: r['contentRemoved'] == true,
            ownerId: r['ownerId'] as String?,
            ownerName: r['ownerName'] as String?,
            mediaUrl: r['mediaUrl'] as String?,
            reviewerName: r['reviewerName'] as String?,
            reviewedAt: r['reviewedAt'] == null ? null : _dt(r['reviewedAt']),
            userWarned: r['warned'] == true,
            notes: [for (final n in ((r['notes'] as List?) ?? const [])) ModerationNote(at: _dt((n as Map)['at']), authorName: '${n['authorName']}', text: '${n['text']}')],
          ));
        }
        return out;
      });

  @override
  Future<Result<void>> review(AppUser actor, String reportId, {required bool approve, bool removeContent = false, bool warnOwner = false, String note = ''}) => _run(() async {
        await _dio.post<void>('${_c(actor)}/reports/$reportId/resolve', data: {'action': !approve ? 'dismiss' : (removeContent ? 'hide' : 'resolve'), 'warn': warnOwner, if (note.isNotEmpty) 'note': note});
      });

  @override
  Future<Result<void>> addNote(AppUser actor, String reportId, String text) => _run(() async {
        await _dio.post<void>('${_c(actor)}/reports/$reportId/notes', data: {'text': text});
      });

  @override
  Future<Result<List<ModerationLogEntry>>> history(AppUser actor) => _run(() async {
        final rows = (await _dio.get<List<dynamic>>('${_c(actor)}/moderation-log')).data!;
        return [for (final e in rows) ModerationLogEntry(at: _dt((e as Map)['at']), actorName: '${e['actorName']}', action: '${e['action']}', reportId: '${e['reportId']}', detail: '${e['detail'] ?? ''}')];
      });
}
