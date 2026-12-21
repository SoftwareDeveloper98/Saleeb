@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/chat/data/remote_chat_repository.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

Future<(Dio, AppUser)> _login(String id) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: _pw)).valueOrNull!;
  return (dio, user);
}

void main() {
  final skip = _student.isEmpty || _staff.isEmpty ? 'needs LIVE_USER, LIVE_STAFF' : null;

  test('live chat: seeded conversations, send, read, react, search, safety rules', skip: skip, () async {
    final (ds, us) = await _login(_student);
    final (_, um) = await _login(_staff);
    final student = RemoteChatRepository(ds);

    // seeded data comes from the backend, not from assets
    final mine = (await student.conversations(us)).valueOrNull!;
    expect(mine, isNotEmpty);

    // student -> staff private chat is allowed and idempotent; student -> student is refused by the server
    final contacts = (await student.contacts(us)).valueOrNull!;
    expect(contacts, isNotEmpty);
    expect(contacts.every((p) => !p.role.isStudent), isTrue);
    final target = contacts.firstWhere((p) => p.id == um.id, orElse: () => contacts.first);
    final id = (await student.startPrivate(us, target.id)).valueOrNull!;
    expect((await student.startPrivate(us, target.id)).valueOrNull, id);

    // blocked text and empty text are refused server-side
    expect((await student.send(us, id, 'this is badword')).isErr, isTrue);
    expect((await student.send(us, id, '   ')).isErr, isTrue);
    expect((await student.send(us, id, 'مرحبا من الـlive test')).failureOrNull, isNull);

    final room = (await student.room(us, id)).valueOrNull!;
    final msg = room.messages.last;
    expect(msg.text, 'مرحبا من الـlive test');
    expect(msg.mine, isTrue);

    // search finds it, reactions toggle
    expect((await student.search(us, 'الـlive test')).valueOrNull!, isNotEmpty);
    expect((await student.react(us, msg.id, '👍')).failureOrNull, isNull);
    expect((await student.room(us, id)).valueOrNull!.messages.last.reactions[us.id], '👍');
    expect((await student.react(us, msg.id, '👍')).failureOrNull, isNull);
    expect((await student.room(us, id)).valueOrNull!.messages.last.reactions, isEmpty);

    // a student cannot create a group
    expect((await student.createGroup(us, 'x', [um.id, us.id])).isErr, isTrue);
  });
}
