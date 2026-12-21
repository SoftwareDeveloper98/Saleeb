@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/hot_campaigns/data/remote_hot_campaign_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/data/remote_wheel_repository.dart';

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

  test('live hot campaigns: list, create, float, spin as hot:id, analytics, archive', skip: skip, () async {
    final (ds, us) = await _login(_student);
    final (dm, um) = await _login(_staff);
    final student = RemoteHotCampaignRepository(ds);
    final staff = RemoteHotCampaignRepository(dm);
    final wheels = RemoteWheelRepository(ds);

    final seeded = (await staff.list(um)).valueOrNull!;
    expect(seeded, isNotEmpty, reason: 'seeded campaigns come from the backend');
    final template = seeded.firstWhere((v) => v.campaign.prizes.ownPrizes).campaign;

    // a new always-on campaign of its own prizes (a high priority so it wins)
    final id = staff.newId();
    final now = DateTime.now().toUtc();
    final c = HotCampaign.fromJson({
      ...template.toJson(),
      'id': id,
      'lifecycle': 'published',
      'priority': 99,
      'nameEn': 'Live test',
      'nameAr': 'اختبار',
      'schedule': {
        'zone': 'UTC',
        'useDuration': true,
        'duration': {'value': 60, 'unit': 'minutes'},
        'startAt': now.subtract(const Duration(minutes: 1)).toIso8601String(),
        'recurrence': {'kind': 'none', 'times': <String>[], 'weekdays': <int>[], 'dates': <String>[], 'skipDates': <String>[], 'paused': false},
      },
      'notifications': <Map<String, dynamic>>[],
    });
    final saved = await staff.save(um, c);
    expect(saved.isOk, isTrue, reason: '${saved.failureOrNull}');

    final f = (await student.floatingFor(us)).valueOrNull!;
    expect(f.active?.campaign.id, id);
    expect(f.active!.activeAt(student.now()), isTrue);

    final w = (await wheels.hotWheel(us, id)).valueOrNull;
    expect(w, isNotNull);
    expect(w!.prizes, isNotEmpty);

    final st = (await wheels.status(us, 'hot:$id')).valueOrNull!;
    expect(st.eligibility.ok, isTrue);
    final out = await wheels.spin(us, 'hot:$id', 'live-hot-${DateTime.now().microsecondsSinceEpoch}');
    expect(out.isOk, isTrue, reason: '${out.failureOrNull}');

    await student.track(us, id, HotEvent.click);
    final a = (await staff.analytics(um, id)).valueOrNull!;
    expect(a.spins, 1);
    expect(a.clicks, 1);

    // spins exist: delete is refused, archive works
    expect((await staff.delete(um, id)).isErr, isTrue);
    expect((await staff.setLifecycle(um, id, HotLifecycle.archived)).isOk, isTrue);
    expect((await student.viewFor(us, id)).isErr, isTrue, reason: 'an archived campaign is invisible to students');
  });
}
