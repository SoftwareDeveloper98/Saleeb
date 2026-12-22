import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart' show FriendRelation;
import 'package:saleeb_app/features/social/data/remote_social_repository.dart';
import 'package:saleeb_app/features/social/domain/social_domain.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _person(String id, {String name = 'Mina', String role = 'student', String? avatar}) => {
  'id': id,
  'name': name,
  'role': role,
  'avatar': avatar,
};

Map<String, Object?> _profile({
  String role = 'student',
  String relation = 'none',
  String? familyId = 'fam-1',
  bool canChat = false,
  num friendCount = 3,
  num postCount = 2,
  num mutualCount = 1,
}) => {
  'id': 'u2',
  'name': 'Mina',
  'role': role,
  'avatar': '/a.png',
  'bio': 'Hello',
  'relation': relation,
  'familyId': familyId,
  'friendCount': friendCount,
  'postCount': postCount,
  'canChat': canChat,
  'mutualCount': mutualCount,
};

Map<String, Object?> _post(
  String id, {
  String kind = 'photo',
  String authorId = 'u2',
  String authorName = 'Mina',
  String? mediaUrl = '/p1.png',
  String text = 'A post',
  String createdAt = '2026-12-19T09:00:00Z',
  Map<String, num> reactions = const {'like': 2},
  String? myReaction,
  num comments = 1,
}) => {
  'id': id,
  'authorId': authorId,
  'authorName': authorName,
  'authorRole': 'student',
  'familyId': 'fam-1',
  'text': text,
  'mediaUrl': mediaUrl,
  'kind': kind,
  'createdAt': createdAt,
  'reactions': reactions,
  'myReaction': myReaction,
  'comments': comments,
};

void main() {
  late FakeApi fake;
  late RemoteSocialRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteSocialRepository(testDio(fake));
  });

  test('profile for a non-friend student hides media and skips posts', () async {
    fake.json('GET', 'users/u2/profile', _profile(relation: 'none'));

    final p = (await repo.profile(studentUser, 'u2')).valueOrNull!;

    expect(p.person.id, 'u2');
    expect(p.person.name, 'Mina');
    expect(p.person.role, UserRole.student);
    expect(p.person.familyId, 'fam-1');
    expect(p.bio, 'Hello');
    expect(p.status, FriendStatus.none);
    expect(p.relation, FriendRelation.notFriends);
    expect(p.friendCount, 3);
    expect(p.postCount, 2);
    expect(p.canViewMedia, isFalse);
    expect(p.photos, isEmpty);
    expect(p.videos, isEmpty);
    expect(p.posts, isEmpty);
    expect(p.canChat, isFalse);
    expect(p.mutualCount, 1);
    expect(fake.sent('GET', 'families/fam-1/community/posts'), isEmpty);
  });

  test('profile for a friend fetches posts and splits photos and videos', () async {
    fake.json('GET', 'users/u2/profile', _profile(relation: 'friends', canChat: true));
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [
        _post('p1', kind: 'photo', mediaUrl: '/one.png', myReaction: 'like'),
        _post('p2', kind: 'video', mediaUrl: 'https://v/2.mp4', createdAt: '2026-12-19T10:00:00Z'),
        _post('p3', kind: 'photo', mediaUrl: null),
        _post('p4', kind: 'text', mediaUrl: '/file'),
      ],
    });

    final p = (await repo.profile(studentUser, 'u2')).valueOrNull!;

    expect(p.status, FriendStatus.friends);
    expect(p.relation, FriendRelation.friends);
    expect(p.canViewMedia, isTrue);
    expect(p.canChat, isTrue);
    expect(p.photos, ['/one.png']);
    expect(p.videos, ['https://v/2.mp4']);
    expect(p.posts.map((e) => e.id), ['p1', 'p2', 'p3', 'p4']);
    expect(p.posts.first.reactions, {'like': 2});
    expect(p.posts.first.myReaction, 'like');
    expect(p.posts.first.commentCount, 1);
    expect(fake.last('GET', 'families/fam-1/community/posts').queryParameters, {
      'authorId': 'u2',
      'pageSize': 50,
    });
  });

  test('staff viewer sees student media and self sees own media', () async {
    fake.json('GET', 'users/u2/profile', _profile(relation: 'none'));
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [_post('p1', kind: 'video', mediaUrl: 'https://v/1.mp4')],
    });
    final staffView = (await repo.profile(staffUser, 'u2')).valueOrNull!;
    expect(staffView.canViewMedia, isTrue);
    expect(staffView.videos, ['https://v/1.mp4']);
    expect(staffView.posts, hasLength(1));

    fake.routes.clear();
    fake.json('GET', 'users/u2/profile', _profile(relation: 'self'));
    fake.json('GET', 'families/fam-1/community/posts', {
      'items': [_post('p2', kind: 'photo', mediaUrl: '/self.png')],
    });
    final selfView = (await repo.profile(studentUser, 'u2')).valueOrNull!;
    expect(selfView.status, FriendStatus.self);
    expect(selfView.canViewMedia, isTrue);
    expect(selfView.photos, ['/self.png']);

    fake.routes.clear();
    fake.json('GET', 'users/u2/profile', _profile(relation: 'friends'));
    fake.json('GET', 'families/fam-1/community/posts', {'items': []});
    final empty = (await repo.profile(studentUser, 'u2')).valueOrNull!;
    expect(empty.photos, isEmpty);
    expect(empty.videos, isEmpty);
    expect(empty.posts, isEmpty);
  });

  test('profile for a staff target without family skips posts and defaults fields', () async {
    fake.json('GET', 'users/u9/profile', {
      'id': 'u9',
      'name': 'Servant',
      'role': 'servant',
      'relation': 'requestSent',
      'familyId': null,
      'friendCount': 0,
      'postCount': 0,
      'canChat': false,
      'mutualCount': 0,
    });

    final p = (await repo.profile(studentUser, 'u9')).valueOrNull!;
    expect(p.person.role, UserRole.servant);
    expect(p.status, FriendStatus.requestSent);
    expect(p.relation, FriendRelation.requestSent);
    expect(p.bio, '');
    expect(p.photos, isEmpty);
    expect(p.posts, isEmpty);
    expect(fake.sent('GET', 'families/fam-1/community/posts'), isEmpty);
  });

  test('profile maps every friend status and relation value', () async {
    Future<SocialProfile> fetch(String relation) async {
      fake.routes.clear();
      fake.json('GET', 'users/u2/profile', _profile(relation: relation, familyId: null));
      return (await repo.profile(studentUser, 'u2')).valueOrNull!;
    }

    expect((await fetch('self')).status, FriendStatus.self);
    expect((await fetch('friends')).status, FriendStatus.friends);
    expect((await fetch('requestSent')).status, FriendStatus.requestSent);
    expect((await fetch('requestReceived')).status, FriendStatus.requestReceived);
    final other = await fetch('requestRejected');
    expect(other.status, FriendStatus.none);
    expect(other.relation, FriendRelation.requestRejected);
    expect((await fetch('requestCancelled')).relation, FriendRelation.requestCancelled);
  });

  test('overview maps friends, sent and incoming with minutes ago', () async {
    final recent = DateTime.now().toUtc().subtract(const Duration(minutes: 20)).toIso8601String();
    final future = DateTime.now().toUtc().add(const Duration(minutes: 5)).toIso8601String();
    fake.json('GET', 'social/overview', {
      'friends': [_person('f1', name: 'Friend', role: 'servant')],
      'incoming': [
        {'from': _person('i1', name: 'Incoming'), 'createdAt': recent},
        {'from': _person('i2', name: 'Future'), 'createdAt': future},
        {'from': _person('i3', name: 'Invalid'), 'createdAt': 'bad'},
      ],
      'sent': [_person('s1', name: 'Sent')],
    });

    final o = (await repo.overview(studentUser)).valueOrNull!;
    expect(o.friends.single.id, 'f1');
    expect(o.friends.single.role, UserRole.servant);
    expect(o.sent.single.id, 's1');
    expect(o.incoming.map((r) => r.from.id), ['i1', 'i2', 'i3']);
    expect(o.incoming[0].minutesAgo, inInclusiveRange(19, 21));
    expect(o.incoming[1].minutesAgo, 0);
    expect(o.incoming[2].minutesAgo, 0);
  });

  test('friend actions call their endpoints', () async {
    fake.noContent('POST', 'social/requests/u2');
    fake.noContent('DELETE', 'social/requests/u2');
    fake.noContent('POST', 'social/requests/u2/accept');
    fake.noContent('POST', 'social/requests/u2/decline');
    fake.noContent('DELETE', 'social/friends/u2');

    expect((await repo.sendRequest(studentUser, 'u2')).isOk, isTrue);
    expect((await repo.cancelRequest(studentUser, 'u2')).isOk, isTrue);
    expect((await repo.accept(studentUser, 'u2')).isOk, isTrue);
    expect((await repo.decline(studentUser, 'u2')).isOk, isTrue);
    expect((await repo.unfriend(studentUser, 'u2')).isOk, isTrue);

    expect(fake.sent('POST', 'social/requests/u2'), hasLength(1));
    expect(fake.sent('DELETE', 'social/requests/u2'), hasLength(1));
    expect(fake.sent('POST', 'social/requests/u2/accept'), hasLength(1));
    expect(fake.sent('POST', 'social/requests/u2/decline'), hasLength(1));
    expect(fake.sent('DELETE', 'social/friends/u2'), hasLength(1));
  });

  test('action failures map business codes', () async {
    fake.problem('POST', 'social/requests/u2', 409, 'already_friends');
    expect(
      (await repo.sendRequest(studentUser, 'u2')).failureOrNull,
      const ValidationFailure('social.err.alreadyFriends'),
    );

    fake.routes.clear();
    fake.problem('POST', 'social/requests/u2', 409, 'request_exists');
    expect(
      (await repo.sendRequest(studentUser, 'u2')).failureOrNull,
      const ValidationFailure('social.err.requestExists'),
    );

    fake.problem('POST', 'social/requests/u2/accept', 404, 'not_found');
    expect((await repo.accept(studentUser, 'u2')).failureOrNull, isA<NotFoundFailure>());
  });

  test('searchFamilyMembers sends q and tags results with the viewer family', () async {
    fake.json('GET', 'social/search', [
      _person('u1', name: 'Mina'),
      _person('u2', name: 'John', role: 'servant'),
    ]);
    final rows = (await repo.searchFamilyMembers(studentUser, 'mi')).valueOrNull!;
    expect(fake.last('GET', 'social/search').queryParameters, {'q': 'mi'});
    expect(rows.map((p) => p.id), ['u1', 'u2']);
    expect(rows.every((p) => p.familyId == 'fam-1'), isTrue);
    expect(rows.last.role, UserRole.servant);
  });

  test('mutualFriends maps people and updateProfile sends only provided fields', () async {
    fake.json('GET', 'social/mutual/u2', [_person('m1', name: 'Mutual')]);
    final mutual = (await repo.mutualFriends(studentUser, 'u2')).valueOrNull!;
    expect(mutual.single.id, 'm1');

    fake.noContent('PUT', 'me/profile');
    expect((await repo.updateProfile(studentUser, bio: 'New bio')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'me/profile')), {'bio': 'New bio'});

    expect((await repo.updateProfile(studentUser, avatar: '/a.png')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'me/profile')), {'avatar': '/a.png'});

    expect((await repo.updateProfile(studentUser, bio: '', avatar: '')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'me/profile')), {'bio': '', 'avatar': ''});
    expect((await repo.updateProfile(studentUser)).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'me/profile')), isEmpty);
  });

  test('profile and overview map failures', () async {
    fake.problem('GET', 'users/u2/profile', 404, 'not_found');
    expect((await repo.profile(studentUser, 'u2')).failureOrNull, isA<NotFoundFailure>());

    fake.problem('GET', 'social/overview', 500, 'server_error');
    expect((await repo.overview(studentUser)).failureOrNull, isA<UnexpectedFailure>());

    fake.problem('GET', 'social/search', 403, 'forbidden');
    expect((await repo.searchFamilyMembers(studentUser, 'x')).failureOrNull, isA<UnauthorizedFailure>());
  });
}
