@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/lucky_wheel/data/remote_wheel_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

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

  test('live wheel: seeded wheels, create, spin, idempotency, limit, redemption', skip: skip, () async {
    final (ds, us) = await _login(_student);
    final (dm, um) = await _login(_staff);
    final student = RemoteWheelRepository(ds);
    final staff = RemoteWheelRepository(dm);

    final seeded = (await staff.allWheels(um)).valueOrNull!;
    expect(seeded, isNotEmpty, reason: 'wheels come from the backend seed');
    final familyId = seeded.first.familyId;

    // staff creates a one-prize wheel with stock 1
    final id = newWheelId();
    final w = LuckyWheel(
      id: id,
      familyId: familyId,
      nameAr: 'اختبار',
      nameEn: 'Live test',
      published: true,
      prizes: const [
        WheelPrize(id: 'g', nameAr: 'هدية', nameEn: 'Gift', category: 'gift', weight: 1, quantity: 1),
        WheelPrize(id: 'n', nameAr: 'حاول', nameEn: 'Again', category: 'none', weight: 0),
      ],
    );
    final saved = await staff.saveWheel(um, w);
    expect(saved.failureOrNull, isNull, reason: '${saved.failureOrNull}');

    final live = (await student.liveWheels(us)).valueOrNull!;
    expect(live.any((x) => x.id == id), isTrue);
    final st = (await student.status(us, id)).valueOrNull!;
    expect(st.eligibility.ok, isTrue);

    final spinKey = 'live-wheel-${DateTime.now().microsecondsSinceEpoch}';
    final first = (await student.spin(us, id, spinKey)).valueOrNull!;
    expect(first.prize.id, 'g');
    final again = (await student.spin(us, id, spinKey)).valueOrNull!;
    expect(again.spin.id, first.spin.id, reason: 'same key returns the first outcome');
    expect((await student.spin(us, id, '$spinKey-2')).failureOrNull, isNotNull, reason: 'daily limit is enforced by the server');

    final mine = (await student.myHistory(us)).valueOrNull!;
    expect(mine.first.redemption, isNotNull);
    final reds = (await staff.redemptions(um, familyId)).valueOrNull!;
    expect(reds.any((r) => r.spinId == first.spin.id), isTrue);
    expect((await student.allWheels(us)).failureOrNull, isNotNull, reason: 'students cannot manage wheels');
    expect((await student.hotWheel(us, 'x')).failureOrNull, isA<Object>());
  });
}
