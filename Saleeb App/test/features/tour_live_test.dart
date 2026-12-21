@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/internal_onboarding/data/remote_tour_repository.dart';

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

  test('live tours: seeded campaign is offered once, replayable, staff see draft and stats', skip: skip, () async {
    final (ds, us) = await _login(_student);
    final (dm, um) = await _login(_staff);
    final student = RemoteTourRepository(ds);
    final staff = RemoteTourRepository(dm);

    final plan = (await student.pending(us)).valueOrNull;
    expect(plan, isNotNull, reason: 'the seeded welcome tour comes from the backend');
    expect(plan!.slides, isNotEmpty);
    final id = plan.campaign.id;
    final fam = um.familyId!;

    expect((await student.markShown(us, id)).isOk, isTrue);
    final again = (await student.pending(us)).valueOrNull;
    expect(again?.campaign.id, isNot(id), reason: 'a "once" campaign is not offered twice');
    expect((await student.replayable(us)).valueOrNull!.any((c) => c.id == id), isTrue);
    expect((await student.markCompleted(us, id)).isOk, isTrue);

    final draft = (await staff.draft(um, fam)).valueOrNull!;
    expect(draft.config.campaigns, isNotEmpty);
    expect((await staff.stats(um, fam)).valueOrNull![id]!.completed, greaterThanOrEqualTo(1));
    expect((await student.saveDraft(us, fam, draft.config)).isErr, isTrue, reason: 'students cannot edit');
    expect((await student.draft(us, fam)).isErr, isTrue);

    // Put the `once` campaign back on offer (bump its revision via reshow) so
    // the same seeded database stays reusable for the next QA run.
    final published = (await staff.published(um, familyId: fam)).valueOrNull!;
    expect((await staff.saveDraft(um, fam, published)).isOk, isTrue, reason: 'staff can edit tours');
    final reshow = await staff.publish(um, fam, reshow: {id});
    expect(reshow.isOk, isTrue, reason: 'reshow for the next run: ${reshow.failureOrNull}');
    expect((await RemoteTourRepository(ds).pending(us)).valueOrNull?.campaign.id, id, reason: 'the reopened tour is offered again');
  });
}
