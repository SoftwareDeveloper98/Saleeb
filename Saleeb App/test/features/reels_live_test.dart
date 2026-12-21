@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/reels/data/remote_reels_repository.dart';
import 'package:dio/dio.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

Future<(RemoteReelsRepository, dynamic, Dio)> _login(String id) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: _pw)).valueOrNull!;
  return (RemoteReelsRepository(dio), user, dio);
}

void main() {
  test('live reels: react / save / share', skip: _student.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (stu, su, _) = await _login(_student);
    final (_, mu, mdio) = await _login(_staff);
    final fam = mu.familyId as String;
    final created = await mdio.post<Map<String, dynamic>>('families/$fam/community/posts', data: {'kind': 'video', 'text': 'ريل اختبار\nوصف', 'mediaUrl': '/media/live.mp4'});
    final id = '${created.data!['id']}';

    expect((await stu.react(su, id, 'love')).failureOrNull, isNull);
    expect((await stu.toggleSave(su, id)).failureOrNull, isNull);
    expect((await stu.registerShare(su, id)).failureOrNull, isNull);
    final reel = (await stu.feed(su)).valueOrNull!.firstWhere((r) => r.id == id);
    expect(reel.myReaction, 'love');
    expect(reel.saved, isTrue);
    expect(reel.shares, 1);
    expect((await stu.react(su, id, null)).failureOrNull, isNull);
    expect((await stu.toggleLike(su, id)).failureOrNull, isNull);
    expect((await stu.feed(su)).valueOrNull!.firstWhere((r) => r.id == id).myReaction, 'like');
    expect((await stu.toggleSave(su, id)).failureOrNull, isNull);
    expect((await stu.feed(su)).valueOrNull!.firstWhere((r) => r.id == id).saved, isFalse);
    await mdio.delete<void>('families/$fam/community/posts/$id');
  });
}
