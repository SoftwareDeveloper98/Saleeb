@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/family_content/data/remote_content_policy_repository.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/seasons/data/remote_season_repository.dart';

const _admin = String.fromEnvironment('LIVE_ADMIN');
const _apw = String.fromEnvironment('LIVE_ADMIN_PASSWORD');

Future<(Dio, dynamic)> _login(String id, String pw) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: pw)).valueOrNull!;
  return (dio, user);
}

void main() {
  test('live seasons catalog + admin edit + reset', skip: _admin.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (dio, au) = await _login(_admin, _apw);
    final repo = RemoteSeasonRepository(dio);
    final c0 = (await repo.load()).valueOrNull!;
    expect(c0.seasons.length, greaterThan(20));
    expect(c0.themes.any((t) => t.id == 'default'), isTrue);

    final regular = c0.seasons.firstWhere((s) => s.id == 'regular');
    expect((await repo.deleteSeason(au, regular.id)).failureOrNull, isNotNull); // built in
    expect((await repo.saveSeason(au, regular)).failureOrNull, isNull);
    expect((await repo.resetAll(au)).failureOrNull, isNull);
    expect((await repo.load()).valueOrNull!.seasons.length, c0.seasons.length);
  });

  test('live content policy + audit', skip: _admin.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (dio, au) = await _login(_admin, _apw);
    final fam = ((await dio.get<Map<String, dynamic>>('families')).data!['items'] as List).first['id'] as String;
    final repo = RemoteContentPolicyRepository(dio);
    expect((await repo.setPolicy(fam, const ApprovalPolicy(required: true, chain: ['secretary']))).valueOrNull!.required, isTrue);
    expect((await repo.policy(fam)).valueOrNull!.chain, ['secretary']);
    final rows = (await repo.audit(fam)).valueOrNull!;
    expect(rows.any((a) => a.action == 'policy_change'), isTrue);
    expect((await repo.setPolicy(fam, const ApprovalPolicy())).failureOrNull, isNull);
    expect(au, isNotNull);
  });
}
