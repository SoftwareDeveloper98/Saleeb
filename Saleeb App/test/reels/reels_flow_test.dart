import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/features/reels/data/remote_reels_repository.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _post(
  String id, {
  String kind = 'video',
  String? mediaUrl = 'https://cdn.test/1.mp4',
  String text = 'Title\nSubtitle line',
  String createdAt = '2026-12-19T09:00:00Z',
  String? thumbnailUrl,
  bool savedByMe = false,
  num shares = 0,
  num? durationSeconds,
  Map<String, num> reactions = const {'like': 4, 'love': 1},
  String? myReaction,
  num comments = 2,
}) => {
  'id': id,
  'authorId': 'u1',
  'authorName': 'Mina',
  'authorAvatar': '/a.png',
  'authorRole': 'servant',
  'familyId': 'fam-1',
  'text': text,
  'mediaUrl': mediaUrl,
  'kind': kind,
  'createdAt': createdAt,
  'thumbnailUrl': thumbnailUrl,
  'savedByMe': savedByMe,
  'shares': shares,
  'durationSeconds': durationSeconds,
  'reactions': reactions,
  'myReaction': myReaction,
  'comments': comments,
};

void main() {
  late FakeApi fake;
  late RemoteReelsRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteReelsRepository(testDio(fake));
  });

  test('feed merges video and photo posts newest first and maps metadata', () async {
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [
        _post(
          'v1',
          kind: 'video',
          text: '  First title  \n line two \nline three ',
          thumbnailUrl: '/thumb.jpg',
          durationSeconds: 42,
          savedByMe: true,
          shares: 7,
          reactions: {'like': 5, 'wow': 2},
          myReaction: 'like',
          comments: 3,
          createdAt: '2026-12-19T08:00:00Z',
        ),
      ],
    });
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [
        _post(
          'p1',
          kind: 'photo',
          mediaUrl: '/photo.jpg',
          text: 'Photo title',
          reactions: {'love': 3},
          createdAt: '2026-12-19T10:00:00Z',
        ),
      ],
    });

    final reels = (await repo.feed(studentUser)).valueOrNull!;

    expect(reels.map((r) => r.id), ['p1', 'v1']);
    final video = reels.last;
    expect(video.title, 'First title');
    expect(video.subtitle, 'line two \nline three');
    expect(video.videoUrl, 'video:https://cdn.test/1.mp4');
    expect(video.isVideo, isTrue);
    expect(video.durationSeconds, 42);
    expect(video.likes, 5);
    expect(video.liked, isTrue);
    expect(video.saved, isTrue);
    expect(video.shares, 7);
    expect(video.author!.name, 'Mina');
    expect(video.author!.role.name, 'servant');
    expect(video.thumbnail, '/thumb.jpg');
    expect(video.reactions, {'like': 5, 'wow': 2});
    expect(video.myReaction, 'like');
    expect(video.commentCount, 3);
    expect(video.familyId, 'fam-1');
    expect(video.badge, '');

    final photo = reels.first;
    expect(photo.videoUrl, '/photo.jpg');
    expect(photo.isVideo, isFalse);
    expect(photo.title, 'Photo title');
    expect(photo.subtitle, '');
    expect(photo.durationSeconds, 0);
    expect(photo.likes, 0);
    expect(photo.liked, isFalse);
    expect(photo.saved, isFalse);
    expect(photo.shares, 0);
    expect(photo.thumbnail, '/photo.jpg', reason: 'a photo uses its own media as thumbnail');
    expect(photo.reactions, {'love': 3});
    expect(photo.commentCount, 2);

    final videoReq = fake.sent('GET', 'families/fam-1/community/posts').first;
    final photoReq = fake.sent('GET', 'families/fam-1/community/posts').last;
    expect(videoReq.queryParameters, {'kind': 'video', 'page': 1, 'pageSize': 100});
    expect(photoReq.queryParameters, {'kind': 'photo', 'page': 1, 'pageSize': 100});
  });

  test('video without a thumbnail gets null; photo without media keeps empty url', () async {
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [_post('v1', thumbnailUrl: '')],
    });
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [_post('p1', kind: 'photo', mediaUrl: null, text: 'Only title')],
    });

    final reels = (await repo.feed(studentUser)).valueOrNull!;
    final video = reels.firstWhere((r) => r.id == 'v1');
    final photo = reels.firstWhere((r) => r.id == 'p1');
    expect(video.thumbnail, isNull);
    expect(photo.videoUrl, '');
    expect(photo.thumbnail, isNull);
  });

  test('feedPage requests page size and computes next cursor', () async {
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [_post('v1', createdAt: '2026-12-19T09:00:00Z')],
    });
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [_post('p1', kind: 'photo', mediaUrl: '/p.jpg', createdAt: '2026-12-19T08:00:00Z')],
    });

    final first = (await repo.feedPage(studentUser, const PageRequest(size: 2))).valueOrNull!;
    expect(first.items.map((r) => r.id), ['v1', 'p1']);
    expect(first.hasMore, isTrue);
    expect(first.nextCursor, '2');
    expect(fake.last('GET', 'families/fam-1/community/posts').queryParameters['page'], 1);
    expect(fake.last('GET', 'families/fam-1/community/posts').queryParameters['pageSize'], 2);

    fake.routes.clear();
    fake.json('GET', 'families/fam-1/community/posts', {'items': []});
    fake.json('GET', 'families/fam-1/community/posts', {'items': []});
    final second = (await repo.feedPage(studentUser, const PageRequest(size: 2, cursor: '2'))).valueOrNull!;
    expect(second.items, isEmpty);
    expect(second.hasMore, isFalse);
    expect(second.nextCursor, isNull);
    expect(fake.last('GET', 'families/fam-1/community/posts').queryParameters['page'], 2);
  });

  test('feedPage treats an invalid cursor as page one and falls back to request.page', () async {
    fake.json('GET', 'families/fam-1/community/posts', {'items': []});
    fake.json('GET', 'families/fam-1/community/posts', {'items': []});
    await repo.feedPage(studentUser, const PageRequest(size: 5, cursor: 'nope', page: 4));
    expect(fake.last('GET', 'families/fam-1/community/posts').queryParameters['page'], 1);

    fake.routes.clear();
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [_post('v1', createdAt: '2026-12-19T09:00:00Z')],
    });
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [_post('p1', kind: 'photo', createdAt: '2026-12-19T08:00:00Z')],
    });
    final page = (await repo.feedPage(studentUser, const PageRequest(size: 2, page: 4))).valueOrNull!;
    expect(fake.last('GET', 'families/fam-1/community/posts').queryParameters['page'], 4);
    expect(page.hasMore, isTrue);
    expect(page.nextCursor, '5');
  });

  test('toggleLike reads myReaction then likes or unlikes', () async {
    fake.json('GET', 'families/fam-1/community/posts/r1', {'id': 'r1', 'myReaction': null});
    fake.noContent('PUT', 'families/fam-1/community/interaction/reel/r1/reaction');
    expect((await repo.toggleLike(studentUser, 'r1')).isOk, isTrue);
    expect(
      FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/interaction/reel/r1/reaction')),
      {'reaction': 'like'},
    );

    fake.routes.clear();
    fake.json('GET', 'families/fam-1/community/posts/r1', {'id': 'r1', 'myReaction': 'love'});
    fake.noContent('DELETE', 'families/fam-1/community/interaction/reel/r1/reaction');
    expect((await repo.toggleLike(studentUser, 'r1')).isOk, isTrue);
    expect(fake.sent('DELETE', 'families/fam-1/community/interaction/reel/r1/reaction'), hasLength(1));
  });

  test('react sets or removes a reaction, toggleSave and registerShare call their endpoints', () async {
    fake.noContent('PUT', 'families/fam-1/community/interaction/reel/r1/reaction');
    fake.noContent('DELETE', 'families/fam-1/community/interaction/reel/r1/reaction');
    fake.noContent('POST', 'families/fam-1/community/interaction/reel/r1/save');
    fake.noContent('POST', 'families/fam-1/community/interaction/reel/r1/share');

    expect((await repo.react(studentUser, 'r1', 'love')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/interaction/reel/r1/reaction')), {'reaction': 'love'});
    expect((await repo.react(studentUser, 'r1', null)).isOk, isTrue);
    expect(fake.sent('DELETE', 'families/fam-1/community/interaction/reel/r1/reaction'), hasLength(1));
    expect((await repo.toggleSave(studentUser, 'r1')).isOk, isTrue);
    expect((await repo.registerShare(studentUser, 'r1')).isOk, isTrue);
    expect(fake.sent('POST', 'families/fam-1/community/interaction/reel/r1/save'), hasLength(1));
    expect(fake.sent('POST', 'families/fam-1/community/interaction/reel/r1/share'), hasLength(1));
  });

  test('upload rejects blank title and empty media before HTTP', () async {
    final noTitle = repo.upload(studentUser, title: '  ', description: 'd', media: 'https://x/v.mp4');
    await expectLater(noTitle.toList(), throwsA(isA<ValidationFailure>().having((f) => f.message, 'message', 'reels.needTitle')));
    final noMedia = repo.upload(studentUser, title: 't', description: 'd', media: '');
    await expectLater(noMedia.toList(), throwsA(isA<ValidationFailure>().having((f) => f.message, 'message', 'reels.needMedia')));
    expect(fake.requests, isEmpty);
  });

  test('upload posts a network video with description, duration and thumbnail', () async {
    fake.json('POST', 'families/fam-1/community/posts', {'id': 'new-reel'});
    final events = await repo
        .upload(
          studentUser,
          title: '  Title  ',
          description: '  About it  ',
          media: 'https://cdn.test/v.mp4',
          durationSeconds: 15,
          thumbnailUrl: '/t.jpg',
        )
        .toList();

    expect(events, hasLength(1));
    expect(events.single.fraction, 1);
    expect(events.single.done, isTrue);
    expect(events.single.reelId, 'new-reel');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/posts')), {
      'text': 'Title\nAbout it',
      'mediaUrl': 'https://cdn.test/v.mp4',
      'kind': 'video',
      'durationSeconds': 15,
      'thumbnailUrl': '/t.jpg',
    });
  });

  test('upload posts a photo with minimal optional metadata and blank description', () async {
    fake.json('POST', 'families/fam-1/community/posts', {'id': 'photo-reel'});
    final events = await repo
        .upload(
          studentUser,
          title: 'Photo',
          description: '   ',
          media: 'https://cdn.test/p.jpg',
          thumbnailUrl: '',
        )
        .toList();

    expect(events.single.reelId, 'photo-reel');
    final body = FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/posts'));
    expect(body, {
      'text': 'Photo',
      'mediaUrl': 'https://cdn.test/p.jpg',
      'kind': 'photo',
    });
    expect(body.containsKey('durationSeconds'), isFalse);
    expect(body.containsKey('thumbnailUrl'), isFalse);
  });

  test('upload handles a server response without an id and emits failures', () async {
    fake.json('POST', 'families/fam-1/community/posts', null);
    fake.on('POST', 'families/fam-1/community/posts', (_) => FakeApi.jsonBody(null, 201));
    final events = await repo.upload(studentUser, title: 'T', description: 'D', media: 'https://cdn.test/p.jpg').toList();
    expect(events.single.done, isTrue);
    expect(events.single.reelId, isNull);

    final unsupported = repo.upload(studentUser, title: 'T', description: 'D', media: 'media://uploaded');
    await expectLater(
      unsupported.toList(),
      throwsA(isA<ApiUnsupportedFailure>().having((f) => f.operation, 'operation', 'reels.uploadSource')),
    );

    fake.routes.clear();
    fake.problem('POST', 'families/fam-1/community/posts', 403, 'forbidden');
    final denied = repo.upload(studentUser, title: 'T', description: 'D', media: 'https://cdn.test/p.jpg');
    await expectLater(denied.toList(), throwsA(isA<UnauthorizedFailure>()));
  });

  test('failures map server problems across operations', () async {
    fake.problem('GET', 'families/fam-1/community/posts', 403, 'forbidden');
    expect((await repo.feed(studentUser)).failureOrNull, isA<UnauthorizedFailure>());

    fake.problem('GET', 'families/fam-1/community/posts', 403, 'forbidden');
    expect((await repo.feedPage(studentUser, const PageRequest())).failureOrNull, isA<UnauthorizedFailure>());

    fake.problem('PUT', 'families/fam-1/community/interaction/reel/r1/reaction', 404, 'not_found');
    expect((await repo.react(studentUser, 'r1', 'like')).failureOrNull, isA<NotFoundFailure>());

    fake.problem('POST', 'families/fam-1/community/interaction/reel/r1/save', 500, 'server_error');
    expect((await repo.toggleSave(studentUser, 'r1')).failureOrNull, isA<UnexpectedFailure>());

    fake.problem('POST', 'families/fam-1/community/interaction/reel/r1/share', 500, 'server_error');
    expect((await repo.registerShare(studentUser, 'r1')).failureOrNull, isA<UnexpectedFailure>());

    fake.problem('GET', 'families/fam-1/community/posts/r1', 500, 'server_error');
    expect((await repo.toggleLike(studentUser, 'r1')).failureOrNull, isA<UnexpectedFailure>());
  });
}
