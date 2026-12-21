@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/data/remote_daily_verse_repository.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';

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

  test('live daily verse: seeded verse is live, create/publish/archive, students cannot manage', skip: skip, () async {
    final (ds, us) = await _login(_student);
    final (dm, um) = await _login(_staff);
    final student = RemoteDailyVerseRepository(ds);
    final staff = RemoteDailyVerseRepository(dm);

    final cur = (await student.current(us)).valueOrNull!;
    expect(cur.source, VerseSource.active, reason: 'the seeded verse for today comes from the backend');
    expect(cur.verse!.textAr, isNotEmpty);
    final famId = cur.verse!.familyId;

    final list = (await staff.list(um, famId)).valueOrNull!;
    expect(list.length, greaterThanOrEqualTo(3));
    expect((await student.list(us, famId)).failureOrNull, isNotNull, reason: 'students cannot manage');

    final next = (await staff.nextFreeStart(um, famId)).valueOrNull!;
    final saved = (await staff.save(um, DailyVerse(id: '', familyId: famId, textAr: 'نص', textEn: 'text', bookEn: 'John', chapter: 1, verse: '1', startsAt: next))).valueOrNull!;
    expect(saved.status, ContentStatus.draft);
    final pub = (await staff.publish(um, saved.id)).valueOrNull!;
    expect(pub.status, ContentStatus.scheduled);
    expect((await staff.archive(um, saved.id)).valueOrNull!.status, ContentStatus.archived);
    expect((await staff.delete(um, saved.id)).failureOrNull, isNull);
  });
}
