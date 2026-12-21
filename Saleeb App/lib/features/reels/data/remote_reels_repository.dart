import 'dart:async';

import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/data/remote_feed_repository.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';

/// Reels are photo/video community posts. The server exposes one newest-first
/// paged stream through `kind=reel` and applies the independent Reels publish
/// grant/permission. Uploads go through `POST api/v1/media` first.
///
/// Reactions, saves and the share counter go through
/// `api/v1/families/{id}/community/interaction/reel/{id}/...`.
///
/// Duration and thumbnail metadata are stored on the post
/// (`durationSeconds`, `thumbnailUrl`) and returned by the post endpoints.
class RemoteReelsRepository implements ReelsRepository {
  RemoteReelsRepository(this._dio);

  final Dio _dio;

  String _c(AppUser u) => 'families/${u.familyId}/community';

  Reel _reel(Map<String, dynamic> j) {
    final p = RemoteFeedRepository.postFrom(j);
    final lines = p.text.split('\n');
    final title = lines.first.trim();
    final rest = lines.skip(1).join('\n').trim();
    // All configured reactions contribute to the social reaction total.
    final likes = p.reactions.values.fold<int>(0, (total, count) => total + count);
    return Reel(
      id: p.id,
      badge: '',
      title: title,
      subtitle: rest,
      videoUrl: j['kind'] == 'video' && p.media.isNotEmpty ? MediaRef.video(p.media.first) : (p.media.isEmpty ? '' : p.media.first),
      durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
      likes: likes,
      liked: p.myReaction != null,
      saved: j['savedByMe'] == true,
      shares: (j['shares'] as num?)?.toInt() ?? 0,
      author: p.author,
      thumbnail: (j['thumbnailUrl'] as String?)?.isNotEmpty == true ? j['thumbnailUrl'] as String : (j['kind'] == 'photo' && p.media.isNotEmpty ? p.media.first : null),
      reactions: p.reactions,
      myReaction: p.myReaction,
      commentCount: p.commentCount,
      familyId: j['familyId'] as String?,
    );
  }

  Future<Map<String, dynamic>> _page(AppUser viewer, int page, int size, {String? aroundId}) async {
    final d = (await _dio.get<Map<String, dynamic>>(
      '${_c(viewer)}/posts',
      queryParameters: {
        'kind': 'reel',
        'page': page,
        'pageSize': size,
        if (aroundId != null && aroundId.isNotEmpty) 'aroundId': aroundId,
      },
    )).data!;
    return d;
  }

  @override
  Future<Result<List<Reel>>> feed(AppUser viewer) async {
    try {
      final d = await _page(viewer, 1, 100);
      return Result.ok([for (final e in (d['items'] as List)) _reel((e as Map).cast<String, dynamic>())]);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<PageResult<Reel>>> feedPage(AppUser viewer, PageRequest request) async {
    try {
      final page = request.cursor != null ? int.tryParse(request.cursor!) ?? 1 : request.page;
      final d = await _page(viewer, page, request.size, aroundId: request.filters['aroundId']);
      final rows = (d['items'] as List).cast<Map>().map((e) => e.cast<String, dynamic>());
      final more = d['hasNext'] == true;
      final actualPage = (d['page'] as num?)?.toInt() ?? page;
      return Result.ok(PageResult<Reel>(
        [for (final j in rows) _reel(j)],
        nextCursor: more ? '${actualPage + 1}' : null,
        hasMore: more,
        total: (d['totalCount'] as num?)?.toInt(),
      ));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  String _i(AppUser v, String id) => '${_c(v)}/interaction/reel/$id';

  @override
  Future<Result<void>> toggleLike(AppUser viewer, String reelId) async {
    try {
      final cur = (await _dio.get<Map<String, dynamic>>('${_c(viewer)}/posts/$reelId')).data!;
      return await react(viewer, reelId, cur['myReaction'] == null ? 'like' : null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<void>> react(AppUser viewer, String reelId, String? reaction) async {
    try {
      if (reaction == null) {
        await _dio.delete<void>('${_i(viewer, reelId)}/reaction');
      } else {
        await _dio.put<void>('${_i(viewer, reelId)}/reaction', data: {'reaction': reaction});
      }
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<void>> toggleSave(AppUser viewer, String reelId) async {
    try {
      await _dio.post<void>('${_i(viewer, reelId)}/save');
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<void>> registerShare(AppUser viewer, String reelId) async {
    try {
      await _dio.post<void>('${_i(viewer, reelId)}/share');
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Stream<UploadProgress> upload(AppUser viewer, {required String title, required String description, required String media, int? durationSeconds, String? thumbnailUrl}) async* {
    if (title.trim().isEmpty) throw const ValidationFailure('reels.needTitle');
    if (media.isEmpty) throw const ValidationFailure('reels.needMedia');
    final source = MediaRef.source(media);
    final controller = StreamController<UploadProgress>();
    unawaited(() async {
      try {
        String url;
        if (MediaRef.isNetwork(media) && !source.startsWith('blob:')) {
          url = source;
        } else if (MediaRef.isFile(media) || source.startsWith('blob:')) {
          // a web `blob:` pick is read back as bytes, a file path is streamed
          final part = source.startsWith('blob:')
              ? MultipartFile.fromBytes((await _dio.get<List<int>>(source, options: Options(responseType: ResponseType.bytes))).data!, filename: 'reel${MediaRef.isVideo(media) ? '.mp4' : '.jpg'}')
              : await MultipartFile.fromFile(source);
          final form = FormData.fromMap({'file': part, 'familyId': viewer.familyId});
          final res = await _dio.post<Map<String, dynamic>>('media', data: form, onSendProgress: (sent, total) {
            if (total > 0 && !controller.isClosed) controller.add(UploadProgress(0.9 * sent / total));
          });
          url = '${res.data!['url']}';
        } else {
          throw const ApiUnsupportedFailure('reels.uploadSource');
        }
        final res = await _dio.post<Map<String, dynamic>>('${_c(viewer)}/posts', data: {
          'text': description.trim().isEmpty ? title.trim() : '${title.trim()}\n${description.trim()}',
          'mediaUrl': url,
          'kind': MediaRef.isVideo(media) ? 'video' : 'photo',
          'durationSeconds': ?durationSeconds,
          if (thumbnailUrl != null && thumbnailUrl.isNotEmpty) 'thumbnailUrl': thumbnailUrl,
        });
        controller.add(UploadProgress(1, done: true, reelId: res.data == null ? null : '${res.data!['id']}'));
      } on Object catch (e) {
        controller.addError(e is Failure ? e : apiFailure(e));
      } finally {
        await controller.close();
      }
    }());
    yield* controller.stream;
  }
}
