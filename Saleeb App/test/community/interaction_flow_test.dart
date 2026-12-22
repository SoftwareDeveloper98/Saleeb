import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/data/remote_feed_repository.dart';
import 'package:saleeb_app/features/community/data/remote_interaction_repository.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _post(
  String id, {
  String text = 'Hello',
  String? mediaUrl,
  Map<String, Object?> reactions = const {'like': 2, 'love': 0},
  String? myReaction = 'like',
  int comments = 3,
  bool pinned = false,
  bool canEdit = true,
  bool canDelete = false,
}) => {
  'id': id,
  'authorId': 'u-1',
  'authorName': 'Student One',
  'authorAvatar': null,
  'authorRole': 'student',
  'familyId': 'fam-1',
  'text': text,
  'createdAt': '2026-12-19T08:00:00Z',
  'mediaUrl': mediaUrl,
  'reactions': reactions,
  'myReaction': myReaction,
  'comments': comments,
  'pinned': pinned,
  'canEdit': canEdit,
  'canDelete': canDelete,
};

Map<String, Object?> _comment(String id, {String? parentId, int likes = 0, bool liked = false, bool canDelete = true}) => {
  'id': id,
  'authorId': 'u-2',
  'authorName': 'Other Student',
  'authorRole': 'student',
  'text': 'Comment $id',
  'createdAt': '2026-12-19T09:00:00Z',
  'parentId': parentId,
  'likes': likes,
  'likedByMe': liked,
  'canDelete': canDelete,
};

Map<String, Object?> _page(List<Map<String, Object?>> items, {bool hasNext = false, int? total}) => {
  'items': items,
  'hasNext': hasNext,
  'totalCount': total ?? items.length,
};

Map<String, Object?> _report(String id, {String status = 'open'}) => {
  'id': id,
  'targetType': 'post',
  'targetId': 'p-1',
  'reason': 'spam',
  'reporterId': 'u-1',
  'reporterName': 'Student One',
  'excerpt': 'bad post',
  'status': status,
  'createdAt': '2026-12-19T10:00:00Z',
  'contentRemoved': status == 'actioned',
  'ownerId': 'u-3',
  'ownerName': 'Owner',
  'mediaUrl': null,
  'reviewerName': status == 'open' ? null : 'Moderator',
  'reviewedAt': status == 'open' ? null : '2026-12-19T11:00:00Z',
  'warned': false,
  'notes': [
    {'at': '2026-12-19T10:30:00Z', 'authorName': 'Moderator', 'text': 'checked'},
  ],
};

void main() {
  late FakeApi fake;

  setUp(() => fake = FakeApi());

  group('RemoteFeedRepository feed', () {
    late RemoteFeedRepository repo;
    setUp(() => repo = RemoteFeedRepository(testDio(fake)));

    test('getFeed walks pages under the viewer family and maps posts', () async {
      fake.json('GET', 'families/fam-1/community/posts', _page([_post('p1', mediaUrl: '/m.jpg', pinned: true)], hasNext: true));
      fake.json('GET', 'families/fam-1/community/posts', _page([_post('p2', reactions: const {'like': 0})]));

      final posts = (await repo.getFeed(studentUser)).valueOrNull!;

      expect(posts.map((p) => p.id), ['p1', 'p2']);
      expect(posts.first.author.role, UserRole.student);
      expect(posts.first.media, ['/m.jpg']);
      expect(posts.first.reactions, {'like': 2});
      expect(posts.first.myReaction, 'like');
      expect(posts.first.commentCount, 3);
      expect(posts.first.pinned, isTrue);
      expect(posts.first.canEdit, isTrue);
      expect(posts.first.canDelete, isFalse);
      expect(posts.last.media, isEmpty);
      expect(posts.last.reactions, isEmpty);
      final reqs = fake.sent('GET', 'families/fam-1/community/posts');
      expect(reqs[0].queryParameters, {'page': 1, 'pageSize': 100});
      expect(reqs[1].queryParameters, {'page': 2, 'pageSize': 100});
    });

    test('video kind normalizes extensionless media URLs for inline playback', () {
      final post = RemoteFeedRepository.postFrom({
        ..._post('video-post', mediaUrl: 'https://cdn.example/watch?id=7'),
        'kind': 'video',
      });
      expect(post.media, ['video:https://cdn.example/watch?id=7']);
    });

    test('getFeedPage maps server pagination and forwards query/size', () async {
      fake.json('GET', 'families/fam-1/community/posts', _page([_post('p1')], hasNext: true, total: 9));

      final page = (await repo.getFeedPage(studentUser, const PageRequest(size: 1, page: 2, query: 'hello'))).valueOrNull!;

      expect(page.items.single.id, 'p1');
      expect(page.hasMore, isTrue);
      expect(page.nextCursor, '3');
      expect(page.total, 9);
      expect(fake.last('GET', 'families/fam-1/community/posts').queryParameters, {'page': 2, 'pageSize': 1, 'q': 'hello'});

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/community/posts', _page([], hasNext: false));
      final later = (await repo.getFeedPage(studentUser, const PageRequest(size: 5, cursor: '4'))).valueOrNull!;
      expect(later.hasMore, isFalse);
      expect(later.nextCursor, isNull);
      expect(fake.last('GET', 'families/fam-1/community/posts').queryParameters, {'page': 4, 'pageSize': 5});
    });

    test('getThread loads the post and every comment page', () async {
      fake.json('GET', 'families/fam-1/community/posts/p1', _post('p1'));
      fake.json('GET', 'families/fam-1/community/posts/p1/comments', _page([_comment('c1'), _comment('c2', parentId: 'c1', likes: 2, liked: true)], hasNext: true));
      fake.json('GET', 'families/fam-1/community/posts/p1/comments', _page([_comment('c3', canDelete: false)]));

      final thread = (await repo.getThread(studentUser, 'p1')).valueOrNull!;

      expect(thread.post.id, 'p1');
      expect(thread.comments.map((c) => c.id), ['c1', 'c2', 'c3']);
      expect(thread.comments[1].parentId, 'c1');
      expect(thread.comments[1].likes, 2);
      expect(thread.comments[1].liked, isTrue);
      expect(thread.comments[2].canDelete, isFalse);
    });

    test('getThread keeps the post when comments fail', () async {
      fake.json('GET', 'families/fam-1/community/posts/p1', _post('p1'));
      fake.problem('GET', 'families/fam-1/community/posts/p1/comments', 403, 'forbidden');
      expect((await repo.getThread(studentUser, 'p1')).failureOrNull, isA<UnauthorizedFailure>());
    });

    test('feeding for a user without a family scopes to the null family and surfaces the server error', () async {
      fake.problem('GET', 'families/null/community/posts', 403, 'forbidden');
      expect((await repo.getFeed(adminUser)).failureOrNull, isA<UnauthorizedFailure>());
      expect(fake.last('GET', 'families/null/community/posts').path, 'families/null/community/posts');
    });
  });

  group('RemoteFeedRepository mutations', () {
    late RemoteFeedRepository repo;
    setUp(() => repo = RemoteFeedRepository(testDio(fake)));

    test('createPost derives kind from the first media url', () async {
      fake.noContent('POST', 'families/fam-1/community/posts');
      await repo.createPost(studentUser, text: 'plain');
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/posts')), {'text': 'plain', 'mediaUrl': null, 'kind': 'text'});

      await repo.createPost(studentUser, text: 'clip', media: ['https://cdn/x/clip.MP4?token=1']);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/posts')), {'text': 'clip', 'mediaUrl': 'https://cdn/x/clip.MP4?token=1', 'kind': 'video'});

      await repo.createPost(studentUser, text: 'photo', media: ['/img/a.png']);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/posts'))['kind'], 'photo');
    });

    test('editPost reads the current media and kind before sending the new text', () async {
      fake.json('GET', 'families/fam-1/community/posts/p1', {..._post('p1'), 'mediaUrl': '/img/a.png', 'kind': 'photo'});
      fake.noContent('PUT', 'families/fam-1/community/posts/p1');

      final result = await repo.editPost(studentUser, 'p1', 'Updated');

      expect(result.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/posts/p1')), {'text': 'Updated', 'mediaUrl': '/img/a.png', 'kind': 'photo'});
    });

    test('deletePost calls DELETE on the viewer family post', () async {
      fake.noContent('DELETE', 'families/fam-1/community/posts/p1');
      expect((await repo.deletePost(studentUser, 'p1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/community/posts/p1'), hasLength(1));
    });

    test('react sets a reaction with PUT and clears it with DELETE', () async {
      fake.noContent('PUT', 'families/fam-1/community/interaction/community/p1/reaction');
      fake.noContent('DELETE', 'families/fam-1/community/interaction/community/p1/reaction');

      expect((await repo.react(studentUser, 'p1', 'love')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/interaction/community/p1/reaction')), {'reaction': 'love'});
      expect((await repo.react(studentUser, 'p1', null)).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/community/interaction/community/p1/reaction'), hasLength(1));
    });

    test('comments are only accepted for posts and reels; other targets are unsupported without HTTP', () async {
      final unsupported = await repo.addComment(studentUser, 'profile', 'x', 'hi');
      expect(unsupported.failureOrNull, isA<ApiUnsupportedFailure>());
      expect((await repo.comments(studentUser, 'photo', 'x')).failureOrNull, isA<ApiUnsupportedFailure>());
      expect(fake.requests, isEmpty);
    });

    test('addComment supports post and reel with optional parent', () async {
      fake.noContent('POST', 'families/fam-1/community/posts/p1/comments');
      fake.noContent('POST', 'families/fam-1/community/posts/reel-1/comments');

      expect((await repo.addComment(studentUser, 'post', 'p1', 'hello', parentId: 'c1')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/posts/p1/comments')), {'text': 'hello', 'parentId': 'c1'});
      expect((await repo.addComment(studentUser, 'reel', 'reel-1', 'nice')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/posts/reel-1/comments')), {'text': 'nice', 'parentId': null});
    });

    test('comment like, delete variants and listing hit their endpoints', () async {
      fake.noContent('POST', 'community/comments/c1/like');
      fake.noContent('DELETE', 'community/comments/c1');
      fake.noContent('DELETE', 'families/fam-1/community/posts/p1/comments/c2');
      fake.json('GET', 'families/fam-1/community/posts/p1/comments', _page([_comment('c1')]));

      expect((await repo.likeComment(studentUser, 'c1')).isOk, isTrue);
      expect((await repo.deleteComment(studentUser, 'c1')).isOk, isTrue);
      expect((await repo.deleteCommentOf(studentUser, 'p1', 'c2')).isOk, isTrue);
      final listed = (await repo.comments(studentUser, 'post', 'p1')).valueOrNull!;
      expect(listed.single.id, 'c1');
    });

    test('report posts the target and optional media; duplicate_report maps to a validation failure', () async {
      fake.noContent('POST', 'families/fam-1/community/reports');
      expect((await repo.report(studentUser, 'post', 'p1', 'spam', mediaUrl: '/m.jpg')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/reports')), {
        'targetType': 'post',
        'targetId': 'p1',
        'reason': 'spam',
        'mediaUrl': '/m.jpg',
      });

      fake.routes.clear();
      fake.noContent('POST', 'families/fam-1/community/reports');
      await repo.report(studentUser, 'comment', 'c1', 'abuse');
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/reports')).containsKey('mediaUrl'), isFalse);

      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/community/reports', 409, 'duplicate_report');
      expect((await repo.report(studentUser, 'post', 'p1', 'spam')).failureOrNull, const ValidationFailure('community.err.alreadyReported'));
    });

    test('blockUser puts the block under community/blocks', () async {
      fake.noContent('PUT', 'community/blocks/u-9');
      expect((await repo.blockUser(studentUser, 'u-9')).isOk, isTrue);
      expect(fake.sent('PUT', 'community/blocks/u-9'), hasLength(1));
    });
  });

  group('RemoteFeedRepository moderation', () {
    late RemoteFeedRepository repo;
    setUp(() => repo = RemoteFeedRepository(testDio(fake)));

    test('reports asks for open reports and maps them', () async {
      fake.json('GET', 'families/fam-1/community/reports', _page([_report('r1')]));

      final reports = (await repo.reports(staffUser)).valueOrNull!;

      expect(fake.last('GET', 'families/fam-1/community/reports').queryParameters['status'], 'open');
      expect(reports.single.id, 'r1');
      expect(reports.single.reporter.name, 'Student One');
      expect(reports.single.resolved, isFalse);
      expect(reports.single.excerpt, 'bad post');
    });

    test('resolveReport sends resolve or hide according to removeContent', () async {
      fake.noContent('POST', 'families/fam-1/community/reports/r1/resolve');
      await repo.resolveReport(staffUser, 'r1', removeContent: false);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/reports/r1/resolve')), {'action': 'resolve'});
      await repo.resolveReport(staffUser, 'r1', removeContent: true);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/reports/r1/resolve')), {'action': 'hide'});
    });

    test('moderationReports maps every field and filters by mapped status', () async {
      fake.json('GET', 'families/fam-1/community/reports', _page([
        _report('r1', status: 'open'),
        _report('r2', status: 'dismissed'),
        _report('r3', status: 'actioned'),
      ]));

      final all = (await repo.moderationReports(staffUser)).valueOrNull!;
      expect(all.map((r) => r.status), [ReportStatus.pending, ReportStatus.dismissed, ReportStatus.actioned]);
      expect(all[2].contentRemoved, isTrue);
      expect(all[1].reviewerName, 'Moderator');
      expect(all[1].reviewedAt, DateTime.utc(2026, 12, 19, 11));
      expect(all.first.notes.single.text, 'checked');
      expect(all.first.notes.single.authorName, 'Moderator');

      final onlyDismissed = (await repo.moderationReports(staffUser, status: ReportStatus.dismissed)).valueOrNull!;
      expect(onlyDismissed.map((r) => r.id), ['r2']);
    });

    test('review sends dismiss, hide or resolve plus warning and note', () async {
      fake.noContent('POST', 'families/fam-1/community/reports/r1/resolve');

      await repo.review(staffUser, 'r1', approve: false);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/reports/r1/resolve')), {'action': 'dismiss', 'warn': false});

      await repo.review(staffUser, 'r1', approve: true, warnOwner: true, note: 'watch it');
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/reports/r1/resolve')), {'action': 'resolve', 'warn': true, 'note': 'watch it'});

      fake.routes.clear();
      fake.noContent('POST', 'families/fam-1/community/reports/r1/resolve');
      await repo.review(staffUser, 'r1', approve: true, removeContent: true);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/reports/r1/resolve')), {'action': 'hide', 'warn': false});

      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/community/reports/r1/resolve', 409, 'already_handled');
      expect((await repo.review(staffUser, 'r1', approve: true)).failureOrNull, const ValidationFailure('community.err.alreadyHandled'));
    });

    test('addNote and history use the moderation endpoints', () async {
      fake.noContent('POST', 'families/fam-1/community/reports/r1/notes');
      fake.json('GET', 'families/fam-1/community/moderation-log', [
        {'at': '2026-12-19T12:00:00Z', 'actorName': 'Moderator', 'action': 'hide', 'reportId': 'r1', 'detail': 'removed'},
      ]);

      expect((await repo.addNote(staffUser, 'r1', 'check again')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/reports/r1/notes')), {'text': 'check again'});
      final log = (await repo.history(staffUser)).valueOrNull!;
      expect(log.single.actorName, 'Moderator');
      expect(log.single.action, 'hide');
      expect(log.single.reportId, 'r1');
      expect(log.single.detail, 'removed');
    });
  });

  group('RemoteInteractionRepository publishing', () {
    late RemoteInteractionRepository repo;
    setUp(() => repo = RemoteInteractionRepository(testDio(fake), () => 'fam-1'));

    test("canPublish reads each student's effective server grant and keeps staff eligible", () async {
      fake.json('GET', 'families/fam-1/community/publish-self', {'community': true, 'reels': false});
      expect(await repo.canPublish(staffUser, ContentKind.community), isTrue);
      expect(await repo.canPublish(studentUser, ContentKind.community), isTrue);
      expect(await repo.canPublish(studentUser, ContentKind.reel), isFalse);
      expect(await repo.canPublish(adminUser, ContentKind.reel), isTrue);
      const familyless = AppUser(id: 'x', role: UserRole.student, fullName: 'S', displayName: 'S');
      expect(await repo.canPublish(familyless, ContentKind.community), isFalse);
    });

    test('managedFamilies lists families and swallows errors into an empty list', () async {
      fake.json('GET', 'families', _page([{'id': 'fam-1', 'name': 'St Mary'}]));
      expect(await repo.managedFamilies(staffUser), [(id: 'fam-1', name: 'St Mary')]);

      fake.routes.clear();
      fake.problem('GET', 'families', 403, 'forbidden');
      expect(await repo.managedFamilies(staffUser), isEmpty);
    });

    test('publishStudents maps the per-student grants', () async {
      fake.json('GET', 'families/fam-1/community/publish-state', [
        {'studentId': 's1', 'name': 'Mina', 'community': true, 'reels': false, 'profileContent': true, 'explicit': true},
      ]);

      final rows = (await repo.publishStudents(staffUser, 'fam-1')).valueOrNull!;

      final row = rows.single;
      expect(row.id, 's1');
      expect(row.name, 'Mina');
      expect(row.community, isTrue);
      expect(row.reels, isFalse);
      expect(row.profileContent, isTrue);
      expect(row.explicit, isTrue);
    });

    test('setStudentPublishing and setFamilyPublishingDefault skip HTTP when nothing changes', () async {
      final noop = await repo.setStudentPublishing(staffUser, familyId: 'fam-1', studentId: 's1');
      final noopDefault = await repo.setFamilyPublishingDefault(staffUser, familyId: 'fam-1');
      expect(noop.isOk, isTrue);
      expect(noopDefault.isOk, isTrue);
      expect(fake.requests, isEmpty);

      fake.noContent('PUT', 'families/fam-1/community/publish-state/s1');
      fake.noContent('PUT', 'families/fam-1/community/publish-default');

      expect((await repo.setStudentPublishing(staffUser, familyId: 'fam-1', studentId: 's1', community: true, reels: false)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/publish-state/s1')), {'community': true, 'reels': false, 'profileContent': null});
      expect((await repo.setFamilyPublishingDefault(staffUser, familyId: 'fam-1', profileContent: true)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/publish-default')), {'community': null, 'reels': null, 'profileContent': true});
    });

    test('publishingAudit maps entries and familyPublishingDefault maps the family row', () async {
      fake.json('GET', 'families/fam-1/community/publish-audit', [
        {
          'id': 'a1',
          'studentId': 's1',
          'familyId': 'fam-1',
          'permission': 'community',
          'previous': false,
          'next': true,
          'byId': 'staff-1',
          'scope': 'student',
          'at': '2026-12-19T09:00:00Z',
        },
      ]);
      fake.json('GET', 'families/fam-1/community/publish-default', {'community': true, 'reels': false, 'profile': true});

      final audit = (await repo.publishingAudit(staffUser, 'fam-1')).valueOrNull!;
      expect(audit.single.permission, 'community');
      expect(audit.single.previous, isFalse);
      expect(audit.single.next, isTrue);
      expect(audit.single.byId, 'staff-1');

      final grant = (await repo.familyPublishingDefault(staffUser, 'fam-1')).valueOrNull!;
      expect(grant.isFamilyDefault, isTrue);
      expect(grant.familyId, 'fam-1');
      expect(grant.community, isTrue);
      expect(grant.reels, isFalse);
      expect(grant.profileContent, isTrue);
    });
  });

  group('RemoteInteractionRepository settings and reactions', () {
    late RemoteInteractionRepository repo;
    setUp(() => repo = RemoteInteractionRepository(testDio(fake), () => 'fam-1'));

    Map<String, Object?> settingsJson({bool communityReact = true}) => {
      'familyId': 'fam-1',
      'communityReact': communityReact,
      'communityShare': false,
      'reelsReact': true,
      'grantRoles': ['secretary'],
      'reactions': [
        {'id': 'like', 'emoji': 'L', 'nameEn': 'Like', 'active': true, 'order': 2},
        {'id': 'love', 'emoji': 'H', 'nameEn': 'Love', 'active': true, 'order': 1},
        {'id': 'sad', 'emoji': 'S', 'nameEn': 'Sad', 'active': false, 'order': 0},
      ],
    };

    test('settings resolves the explicit family first, then the viewer family, then the session family', () async {
      fake.json('GET', 'families/fam-2/community/interaction/settings', {...settingsJson(), 'familyId': 'fam-2'});
      final explicit = (await repo.settings(studentUser, familyId: 'fam-2')).valueOrNull!;
      expect(explicit.familyId, 'fam-2');
      expect(explicit.communityReact, isTrue);
      expect(explicit.communityShare, isFalse);
      expect(explicit.reelsReact, isTrue);
      expect(explicit.grantRoles, {'secretary'});
      expect(explicit.activeReactions.map((r) => r.id), ['love', 'like']);

      fake.json('GET', 'families/fam-1/community/interaction/settings', settingsJson());
      expect((await repo.settings(studentUser)).isOk, isTrue);

      const familyless = AppUser(id: 'x', role: UserRole.secretary, fullName: 'S', displayName: 'S');
      expect((await repo.settings(familyless)).isOk, isTrue, reason: 'falls back to the session family');
      expect(fake.last('GET', 'families/fam-1/community/interaction/settings').path, 'families/fam-1/community/interaction/settings');

      final none = RemoteInteractionRepository(testDio(fake), () => null);
      expect((await none.settings(familyless)).failureOrNull, isA<NotFoundFailure>());
    });

    test('registerShare uses the family-scoped endpoint and reports authorization failures', () async {
      fake.noContent('POST', 'families/fam-1/community/interaction/community/post-1/share');
      expect((await repo.registerShare(studentUser, ContentKind.community, 'post-1')).isOk, isTrue);
      fake.problem('POST', 'families/fam-1/community/interaction/community/post-2/share', 403, 'interaction_disabled');
      expect((await repo.registerShare(studentUser, ContentKind.community, 'post-2')).failureOrNull, isA<InteractionDisabledFailure>());
    });

    test('reactionCatalog returns only active reactions in order', () async {
      fake.json('GET', 'families/fam-1/community/interaction/settings', settingsJson());

      final catalog = (await repo.reactionCatalog(studentUser, ContentKind.community)).valueOrNull!;

      expect(catalog.map((r) => r.id), ['love', 'like']);
    });

    test('saveSettings validates reactions before sending', () async {
      final none = await repo.saveSettings(staffUser, const InteractionSettings(familyId: 'fam-1', reactions: [ReactionDef(id: 'like', emoji: 'L', active: false)]));
      expect(none.failureOrNull, const ValidationFailure('comm.v.noReaction'));

      final blank = await repo.saveSettings(staffUser, const InteractionSettings(familyId: 'fam-1', reactions: [ReactionDef(id: 'like', emoji: ' ')]));
      expect(blank.failureOrNull, const ValidationFailure('comm.v.reaction'));

      expect(fake.requests, isEmpty);

      fake.noContent('PUT', 'families/fam-1/community/interaction/settings');
      final ok = await repo.saveSettings(staffUser, const InteractionSettings(familyId: 'fam-1'));
      expect(ok.isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/interaction/settings'));
      expect(body['familyId'], 'fam-1');
      expect(body['communityReact'], isTrue);
      expect(body['reactions'], isA<List<dynamic>>());
    });

    test('react sets and clears reactions on the kind-specific path', () async {
      fake.noContent('PUT', 'families/fam-1/community/interaction/community/p1/reaction');
      fake.noContent('DELETE', 'families/fam-1/community/interaction/reel/r1/reaction');

      expect((await repo.react(studentUser, ContentKind.community, 'p1', 'like')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/interaction/community/p1/reaction')), {'reaction': 'like'});
      expect((await repo.react(studentUser, ContentKind.reel, 'r1', null)).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/community/interaction/reel/r1/reaction'), hasLength(1));
    });

    test('toggleSave and saved map the saved state and saved references', () async {
      fake.json('POST', 'families/fam-1/community/interaction/reel/r1/save', {'saved': true});
      expect((await repo.toggleSave(studentUser, ContentKind.reel, 'r1')).valueOrNull, isTrue);

      fake.json('GET', 'families/fam-1/community/interaction/saved', [
        {'kind': 'reel', 'contentId': 'r1', 'savedAt': '2026-12-19T09:00:00Z'},
        {'kind': 'community', 'contentId': 'p1', 'savedAt': '2026-12-19T10:00:00Z'},
      ]);
      final saved = (await repo.saved(studentUser, kind: ContentKind.reel)).valueOrNull!;
      expect(saved.map((s) => s.contentId), ['r1', 'p1']);
      expect(saved.first.kind, ContentKind.reel);
      expect(saved.first.savedAt, DateTime.utc(2026, 12, 19, 9));
      expect(fake.last('GET', 'families/fam-1/community/interaction/saved').queryParameters, {'kind': 'reel'});
    });
  });

  group('RemoteInteractionRepository predefined comments and management', () {
    late RemoteInteractionRepository repo;
    setUp(() => repo = RemoteInteractionRepository(testDio(fake), () => 'fam-1'));

    List<Map<String, Object?>> choicesJson() => [
      {
        'category': {'id': 'cat-1', 'nameAr': 'تشجيع', 'nameEn': 'Encourage', 'emoji': 'star', 'displayOrder': 1, 'isActive': true, 'availabilityScope': 'both'},
        'comments': [
          {'id': 't1', 'categoryId': 'cat-1', 'textAr': 'برافو', 'textEn': 'Bravo', 'emoji': 'clap', 'displayOrder': 1, 'isActive': true},
        ],
      },
    ];

    test('choices and previewChoices parse categories with their templates', () async {
      fake.json('GET', 'families/fam-1/community/interaction/community/p1/comment-choices', choicesJson());
      final choices = (await repo.choices(studentUser, ContentKind.community, 'p1')).valueOrNull!;
      expect(choices.single.category.familyId, 'fam-1');
      expect(choices.single.category.scope, CommentScope.both);
      expect(choices.single.comments.single.familyId, 'fam-1');
      expect(choices.single.comments.single.categoryId, 'cat-1');

      fake.json('GET', 'families/fam-1/community/comment-preview', choicesJson());
      final preview = (await repo.previewChoices(staffUser, 'fam-1', ContentKind.reel)).valueOrNull!;
      expect(preview.single.comments.single.textEn, 'Bravo');
      expect(fake.last('GET', 'families/fam-1/community/comment-preview').queryParameters, {'kind': 'reel'});
    });

    test('submitPredefined posts the template id and maps the created comment', () async {
      fake.json('POST', 'families/fam-1/community/interaction/community/p1/comments/predefined', {
        'id': 'c-1',
        'postId': 'p1',
        'authorId': 'u-1',
        'predefinedId': 't1',
        'textAr': 'برافو',
        'textEn': 'Bravo',
        'createdAt': '2026-12-19T09:00:00Z',
      });

      final c = (await repo.submitPredefined(studentUser, ContentKind.community, 'p1', 't1')).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/interaction/community/p1/comments/predefined')), {'templateId': 't1'});
      expect(c.id, 'c-1');
      expect(c.familyId, 'fam-1');
      expect(c.kind, ContentKind.community);
      expect(c.contentId, 'p1');
      expect(c.userId, 'u-1');
      expect(c.predefinedId, 't1');
      expect(c.textEn, 'Bravo');
    });

    test('commentsPage paginates and commentCount reads totalCount with fallbacks', () async {
      fake.json('GET', 'families/fam-1/community/posts/p1/comments', _page([
        {'id': 'c1', 'postId': 'p1', 'authorId': 'u-1', 'text': 'Hi', 'createdAt': '2026-12-19T09:00:00Z'},
      ], hasNext: true, total: 8));

      final page = (await repo.commentsPage(studentUser, ContentKind.community, 'p1', const PageRequest(page: 2, size: 1))).valueOrNull!;
      expect(page.items.single.textEn, 'Hi');
      expect(page.hasMore, isTrue);
      expect(page.total, 8);
      expect(fake.last('GET', 'families/fam-1/community/posts/p1/comments').queryParameters, {'page': 2, 'pageSize': 1});

      expect(await repo.commentCount(ContentKind.community, 'p1'), 8);

      fake.problem('GET', 'families/fam-1/community/posts/p2/comments', 500, 'boom');
      expect(await repo.commentCount(ContentKind.community, 'p2'), 0);

      final noFamily = RemoteInteractionRepository(testDio(fake), () => null);
      expect(await noFamily.commentCount(ContentKind.community, 'p1'), 0);
    });

    test('removeComment calls the shared community comment endpoint', () async {
      fake.noContent('DELETE', 'community/comments/c1');
      expect((await repo.removeComment(staffUser, 'c1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'community/comments/c1'), hasLength(1));
    });

    test('categories and templates list and map their rows', () async {
      fake.json('GET', 'families/fam-1/community/comment-categories', [
        {'id': 'cat-1', 'nameAr': 'تشجيع', 'nameEn': 'Encourage', 'emoji': 'star', 'displayOrder': 2, 'isActive': false, 'availabilityScope': 'reels'},
      ]);
      fake.json('GET', 'families/fam-1/community/comment-templates', [
        {'id': 't1', 'categoryId': 'cat-1', 'textAr': 'برافو', 'textEn': 'Bravo', 'emoji': 'clap', 'displayOrder': 3, 'isActive': true},
      ]);

      final cats = (await repo.categories(staffUser, 'fam-1')).valueOrNull!;
      final temps = (await repo.templates(staffUser, 'fam-1')).valueOrNull!;

      expect(cats.single.order, 2);
      expect(cats.single.active, isFalse);
      expect(cats.single.scope, CommentScope.reels);
      expect(temps.single.categoryId, 'cat-1');
      expect(temps.single.order, 3);
      expect(temps.single.active, isTrue);
    });

    test('saveCategory validates, then POSTs new rows and PUTs existing ones', () async {
      final invalid = await repo.saveCategory(staffUser, const CommentCategory(id: '', familyId: 'fam-1'));
      expect(invalid.failureOrNull, const ValidationFailure('comm.v.catName'));

      fake.noContent('POST', 'families/fam-1/community/comment-categories');
      fake.noContent('PUT', 'families/fam-1/community/comment-categories/cat-1');

      expect((await repo.saveCategory(staffUser, const CommentCategory(id: '', familyId: 'fam-1', nameEn: 'New', scope: CommentScope.reels))).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/comment-categories')), {
        'nameAr': '',
        'nameEn': 'New',
        'emoji': '',
        'isActive': true,
        'availabilityScope': 'reels',
      });
      expect((await repo.saveCategory(staffUser, const CommentCategory(id: 'cat-1', familyId: 'fam-1', nameEn: 'Edit'))).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/comment-categories/cat-1'))['nameEn'], 'Edit');
    });

    test('categories and templates delete and reorder endpoints send the ordered ids', () async {
      fake.noContent('DELETE', 'families/fam-1/community/comment-categories/cat-1');
      fake.noContent('PUT', 'families/fam-1/community/comment-categories/order');
      fake.noContent('PUT', 'families/fam-1/community/comment-categories/cat-1/templates/order');
      fake.noContent('DELETE', 'families/fam-1/community/comment-templates/t1');

      expect((await repo.deleteCategory(staffUser, 'fam-1', 'cat-1')).isOk, isTrue);
      expect((await repo.reorderCategories(staffUser, 'fam-1', ['b', 'a'])).isOk, isTrue);
      expect(FakeApi.listBodyOf(fake.last('PUT', 'families/fam-1/community/comment-categories/order')), ['b', 'a']);
      expect((await repo.reorderTemplates(staffUser, 'fam-1', 'cat-1', ['t2', 't1'])).isOk, isTrue);
      expect(FakeApi.listBodyOf(fake.last('PUT', 'families/fam-1/community/comment-categories/cat-1/templates/order')), ['t2', 't1']);
      expect((await repo.deleteTemplate(staffUser, 'fam-1', 't1')).isOk, isTrue);
    });

    test('saveTemplate validates, then POSTs new rows and PUTs existing ones', () async {
      final invalid = await repo.saveTemplate(staffUser, const PredefinedComment(id: '', familyId: 'fam-1', categoryId: 'cat-1'));
      expect(invalid.failureOrNull, const ValidationFailure('comm.v.text'));

      fake.noContent('POST', 'families/fam-1/community/comment-templates');
      fake.noContent('PUT', 'families/fam-1/community/comment-templates/t1');

      expect((await repo.saveTemplate(staffUser, const PredefinedComment(id: '', familyId: 'fam-1', categoryId: 'cat-1', textEn: 'Bravo', emoji: 'clap'))).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/community/comment-templates')), {
        'categoryId': 'cat-1',
        'textAr': '',
        'textEn': 'Bravo',
        'emoji': 'clap',
        'isActive': true,
      });
      expect((await repo.saveTemplate(staffUser, const PredefinedComment(id: 't1', familyId: 'fam-1', categoryId: 'cat-1', textEn: 'Edit'))).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/community/comment-templates/t1'))['textEn'], 'Edit');
    });

    test('viewer-side interaction calls fail with NotFound when no family can be resolved', () async {
      const familyless = AppUser(id: 'x', role: UserRole.student, fullName: 'S', displayName: 'S');
      final noFamily = RemoteInteractionRepository(testDio(fake), () => null);
      expect((await noFamily.react(familyless, ContentKind.community, 'p1', 'like')).failureOrNull, isA<NotFoundFailure>());
      expect((await noFamily.toggleSave(familyless, ContentKind.community, 'p1')).failureOrNull, isA<NotFoundFailure>());
      expect((await noFamily.saved(familyless)).failureOrNull, isA<NotFoundFailure>());
      expect((await noFamily.choices(familyless, ContentKind.community, 'p1')).failureOrNull, isA<NotFoundFailure>());
      expect((await noFamily.commentsPage(familyless, ContentKind.community, 'p1', const PageRequest())).failureOrNull, isA<NotFoundFailure>());
      expect(fake.requests, isEmpty);
    });
  });
}
