import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/chat/data/remote_chat_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _person(String id, String name, {String role = 'student', String? avatar}) => {
  'id': id,
  'name': name,
  'role': role,
  'avatar': avatar,
};

Map<String, Object?> _conversation(
  String id, {
  bool isGroup = false,
  String title = 'Chat',
  Object? other,
  List<Map<String, Object?>> members = const [],
  String? lastMessage = 'Hi',
  String? lastAt = '2026-12-19T09:00:00Z',
  int unread = 0,
}) => {
  'id': id,
  'isGroup': isGroup,
  'title': title,
  'members': members,
  'lastMessage': lastMessage,
  'lastAt': lastAt,
  'unread': unread,
  'other': other,
};

Map<String, Object?> _message(
  String id, {
  String senderId = 'u1',
  String text = 'Hello',
  String? media,
  String createdAt = '2026-12-19T09:05:00Z',
  List<String> readBy = const [],
  Map<String, String> reactions = const {},
  bool mine = false,
}) => {
  'id': id,
  'sender': _person(senderId, 'Mina'),
  'text': text,
  'media': media,
  'createdAt': createdAt,
  'readBy': readBy,
  'reactions': reactions,
  'mine': mine,
};

void main() {
  late FakeApi fake;
  late RemoteChatRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteChatRepository(testDio(fake));
  });

  test('conversations maps group and private rows', () async {
    fake.json('GET', 'chat/conversations', [
      _conversation('c1', isGroup: true, title: 'Youth', members: [_person('u1', 'Mina', avatar: '/a.png'), _person('u2', 'Fr. Bishoy', role: 'servant')], unread: 3),
      _conversation('c2', title: 'Private', other: _person('u3', 'John'), lastMessage: null, lastAt: null),
    ]);

    final list = (await repo.conversations(studentUser)).valueOrNull!;

    expect(list, hasLength(2));
    final group = list.first;
    expect(group.id, 'c1');
    expect(group.isGroup, isTrue);
    expect(group.title, 'Youth');
    expect(group.members.map((m) => m.id), ['u1', 'u2']);
    expect(group.members.first.name, 'Mina');
    expect(group.members.first.avatar, '/a.png');
    expect(group.members.last.role, UserRole.servant);
    expect(group.lastMessage, 'Hi');
    expect(group.lastAt, DateTime.utc(2026, 12, 19, 9).toLocal());
    expect(group.unread, 3);
    expect(group.other, isNull);

    final priv = list.last;
    expect(priv.isGroup, isFalse);
    expect(priv.other!.id, 'u3');
    expect(priv.other!.role, UserRole.student);
    expect(priv.lastMessage, isNull);
    expect(priv.lastAt, isNull);
    expect(priv.members, isEmpty);
  });

  test('room maps the conversation and its messages', () async {
    fake.json('GET', 'chat/conversations/c1', {
      'conversation': _conversation('c1', title: 'Youth', members: [_person('u1', 'Mina')]),
      'messages': [
        _message('m1', text: 'Hello', media: '/img.png', readBy: ['u2'], reactions: {'like': 'u2', 'amen': 'u3'}, mine: true),
        _message('m2', senderId: 'u2', text: '', createdAt: '2026-12-19T09:06:00Z'),
      ],
    });

    final room = (await repo.room(studentUser, 'c1')).valueOrNull!;

    expect(room.conversation.id, 'c1');
    expect(room.messages, hasLength(2));
    final first = room.messages.first;
    expect(first.id, 'm1');
    expect(first.sender.id, 'u1');
    expect(first.text, 'Hello');
    expect(first.media, '/img.png');
    expect(first.createdAt, DateTime.utc(2026, 12, 19, 9, 5).toLocal());
    expect(first.readBy, ['u2']);
    expect(first.seen, isTrue);
    expect(first.reactions, {'like': 'u2', 'amen': 'u3'});
    expect(first.mine, isTrue);
    final second = room.messages.last;
    expect(second.text, '');
    expect(second.media, isNull);
    expect(second.readBy, isEmpty);
    expect(second.reactions, isEmpty);
    expect(second.mine, isFalse);
    expect(second.seen, isFalse);
  });

  test('send and react post the documented bodies', () async {
    fake.noContent('POST', 'chat/conversations/c1/messages');
    fake.noContent('PUT', 'chat/messages/m1/reaction');

    expect((await repo.send(studentUser, 'c1', 'Hello', media: '/img.png')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('POST', 'chat/conversations/c1/messages')), {'text': 'Hello', 'media': '/img.png'});

    expect((await repo.send(studentUser, 'c1', 'Plain')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('POST', 'chat/conversations/c1/messages')), {'text': 'Plain', 'media': null});

    expect((await repo.react(studentUser, 'm1', 'like')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'chat/messages/m1/reaction')), {'emoji': 'like'});

    expect((await repo.react(studentUser, 'm1', null)).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'chat/messages/m1/reaction')), {'emoji': null});
  });

  test('contacts, startPrivate and createGroup map the server answers', () async {
    fake.json('GET', 'chat/contacts', [_person('u1', 'Mina', role: 'student'), _person('u9', 'Secretary', role: 'secretary')]);
    fake.json('POST', 'chat/conversations/private', {'id': 'c-priv'});
    fake.json('POST', 'chat/conversations/group', {'id': 'c-group'});

    final contacts = (await repo.contacts(studentUser)).valueOrNull!;
    expect(contacts.map((p) => p.id), ['u1', 'u9']);
    expect(contacts.first.name, 'Mina');
    expect(contacts.first.displayName, 'Mina');
    expect(contacts.last.role, UserRole.secretary);

    expect((await repo.startPrivate(studentUser, 'u9')).valueOrNull, 'c-priv');
    expect(FakeApi.bodyOf(fake.last('POST', 'chat/conversations/private')), {'otherId': 'u9'});

    expect((await repo.createGroup(studentUser, 'Servants', ['u1', 'u2'])).valueOrNull, 'c-group');
    expect(FakeApi.bodyOf(fake.last('POST', 'chat/conversations/group')), {
      'title': 'Servants',
      'memberIds': ['u1', 'u2'],
    });
  });

  test('search trims the query, skips blank searches and maps results', () async {
    fake.json('GET', 'chat/search', [_message('m1', text: 'Found it', mine: true)]);

    expect((await repo.search(studentUser, '   ')).valueOrNull, isEmpty);
    expect(fake.sent('GET', 'chat/search'), isEmpty);

    final rows = (await repo.search(studentUser, '  found  ')).valueOrNull!;
    expect(rows.single.id, 'm1');
    expect(rows.single.text, 'Found it');
    expect(fake.last('GET', 'chat/search').queryParameters, {'q': 'found'});
  });

  test('chat failures map server problems', () async {
    fake.problem('GET', 'chat/conversations', 403, 'forbidden');
    expect((await repo.conversations(studentUser)).failureOrNull, isA<UnauthorizedFailure>());

    fake.problem('POST', 'chat/conversations/private', 400, 'validation_failed', errors: {
      'otherId': ['Not allowed'],
    });
    expect((await repo.startPrivate(studentUser, 'bad')).failureOrNull, const ValidationFailure('Not allowed'));

    fake.problem('GET', 'chat/conversations/c1', 500, 'server_error');
    expect((await repo.room(studentUser, 'c1')).failureOrNull, isA<UnexpectedFailure>());
  });
}
