@Tags(['live'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/assets/shipped_json.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/attendance/data/remote_attendance_repository.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/onboarding/data/asset_onboarding_repository.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';
import 'package:saleeb_app/features/rewards/data/remote_rewards_repository.dart';
import 'package:saleeb_app/features/rewards/domain/entities/reward.dart';

/// Reads the shipped default straight from disk (no asset bundle in a plain Dart test).
class _Shipped implements ShippedJson {
  @override
  Future<Map<String, dynamic>> loadMap(String assetPath) async => (jsonDecode(await File(assetPath).readAsString()) as Map).cast<String, dynamic>();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _staff = String.fromEnvironment('LIVE_STAFF');
const _admin = String.fromEnvironment('LIVE_ADMIN');
const _pw = String.fromEnvironment('LIVE_PASSWORD');
const _apw = String.fromEnvironment('LIVE_ADMIN_PASSWORD');

Future<(Dio, dynamic)> _login(String id, String pw) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: pw)).valueOrNull!;
  return (dio, user);
}

void main() {
  test('live rewards CRUD + attendance reopen', skip: _staff.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (dio, mu) = await _login(_staff, _pw);
    final fam = mu.familyId as String;
    final rewards = RemoteRewardsRepository(dio, () => fam);

    expect((await rewards.saveCategory(mu, const ShopCategory(id: '', name: 'فئة اختبار حي'))).failureOrNull, isNull);
    final cat = (await rewards.getCategories()).valueOrNull!.lastWhere((c) => c.name == 'فئة اختبار حي');
    expect((await rewards.saveCategory(mu, ShopCategory(id: cat.id, name: 'فئة معدلة'))).failureOrNull, isNull);
    expect((await rewards.saveReward(mu, Reward(id: '', title: 'مكافأة اختبار حي', price: 7, category: cat.id, image: '', stock: 3))).failureOrNull, isNull);
    var r = (await rewards.allRewards(mu)).valueOrNull!.firstWhere((x) => x.title == 'مكافأة اختبار حي');
    expect(r.price, 7);
    expect((await rewards.saveReward(mu, Reward(id: r.id, title: r.title, price: 9, category: cat.id, image: '', stock: 3, enabled: false))).failureOrNull, isNull);
    r = (await rewards.allRewards(mu)).valueOrNull!.firstWhere((x) => x.id == r.id);
    expect(r.price, 9);
    expect(r.enabled, isFalse);
    expect((await rewards.deleteReward(mu, r.id)).failureOrNull, isNull);
    // the server archives a deleted product (order history is kept), so its category stays non-empty
    final gone = (await rewards.allRewards(mu)).valueOrNull!.where((x) => x.id == r.id).firstOrNull;
    expect(gone == null || gone.archived, isTrue);
    expect((await rewards.deleteCategory(mu, cat.id)).failureOrNull, isNotNull);

    // attendance: close then re-open a session
    final groups = (await dio.get<Map<String, dynamic>>('families/$fam/groups', queryParameters: {'pageSize': 5})).data!['items'] as List;
    final sess = await dio.post<Map<String, dynamic>>('families/$fam/attendance/sessions', data: {'groupId': (groups.first as Map)['id'], 'title': 'reopen live', 'scheduledAt': DateTime.now().toUtc().toIso8601String()});
    final repo = RemoteAttendanceRepository(dio, () => fam);
    final sid = '${sess.data!['id']}';
    expect((await repo.setSessionOpen(sessionId: sid, servantId: mu.id, open: false)).valueOrNull!.status.name, 'closed');
    expect((await repo.setSessionOpen(sessionId: sid, servantId: mu.id, open: true)).valueOrNull!.status.name, 'open');
  });

  test('live onboarding editor', skip: _admin.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (dio, au) = await _login(_admin, _apw);
    final repo = AssetOnboardingRepository(_Shipped(), dio);
    final shipped = (await repo.published()).valueOrNull!;
    expect(shipped.pages, isNotEmpty);
    final d0 = (await repo.draft(au)).valueOrNull!;
    final edited = OnboardingConfig(pages: d0.config.pages.take(1).toList(), settings: d0.config.settings, seasonalEnabled: d0.config.seasonalEnabled, seasonal: d0.config.seasonal, revision: d0.config.revision + 1);
    expect((await repo.saveDraft(au, edited)).failureOrNull, isNull);
    expect((await repo.draft(au)).valueOrNull!.hasChanges, isTrue);
    expect((await repo.publish(au)).failureOrNull, isNull);
    expect((await repo.published()).valueOrNull!.pages, hasLength(1));
    expect((await repo.resetToDefault(au)).failureOrNull, isNull);
    expect((await repo.published()).valueOrNull!.pages.length, shipped.pages.length); // shipped default again
  });
}
