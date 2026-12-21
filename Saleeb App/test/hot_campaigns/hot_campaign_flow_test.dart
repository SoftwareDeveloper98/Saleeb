import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/hot_campaigns/data/remote_hot_campaign_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _view(
  String id, {
  String phase = 'active',
  bool withWindow = true,
  String? start = '2026-12-19T09:00:00Z',
  String? end = '2026-12-19T11:00:00Z',
}) => {
  'campaign': {
    'id': id,
    'familyId': 'fam-1',
    'nameAr': 'Name Ar',
    'nameEn': 'Name En',
    'lifecycle': 'published',
    'enabled': true,
    'priority': 5,
  },
  'phase': phase,
  'window': withWindow
      ? {'start': start, 'end': end}
      : null,
  'serverTime': '2026-12-19T10:00:00Z',
};

void main() {
  late FakeApi fake;
  late RemoteHotCampaignRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteHotCampaignRepository(testDio(fake));
  });

  test('floatingFor maps active, teaser, lingering and next change', () async {
    fake.json('GET', 'hot-campaigns/floating', {
      'active': _view('c-active'),
      'teaser': _view('c-teaser', phase: 'scheduled', withWindow: false),
      'lingering': _view('c-linger', phase: 'ended'),
      'nextChange': '2026-12-19T11:00:00Z',
    });

    final f = (await repo.floatingFor(studentUser)).valueOrNull!;
    expect(f.isEmpty, isFalse);
    expect(f.active!.campaign.id, 'c-active');
    expect(f.active!.campaign.nameEn, 'Name En');
    expect(f.active!.campaign.familyId, 'fam-1');
    expect(f.active!.campaign.lifecycle, HotLifecycle.published);
    expect(f.active!.campaign.priority, 5);
    expect(f.active!.phase, HotPhase.active);
    expect(f.active!.isActive, isTrue);
    expect(f.active!.window!.start, DateTime.utc(2026, 12, 19, 9));
    expect(f.active!.window!.end, DateTime.utc(2026, 12, 19, 11));
    expect(f.active!.serverTime, DateTime.utc(2026, 12, 19, 10));
    expect(f.active!.activeAt(DateTime.utc(2026, 12, 19, 10)), isTrue);
    expect(f.active!.activeAt(DateTime.utc(2026, 12, 19, 9)), isTrue);
    expect(f.active!.activeAt(DateTime.utc(2026, 12, 19, 11)), isFalse, reason: 'half-open window');
    expect(f.teaser!.phase, HotPhase.scheduled);
    expect(f.teaser!.window, isNull);
    expect(f.teaser!.isActive, isFalse);
    expect(f.lingering!.phase, HotPhase.ended);
    expect(f.nextChange, DateTime.utc(2026, 12, 19, 11));
  });

  test('floatingFor maps an empty payload and missing optional fields', () async {
    fake.json('GET', 'hot-campaigns/floating', {
      'active': null,
      'teaser': null,
      'lingering': null,
      'nextChange': null,
    });

    final f = (await repo.floatingFor(studentUser)).valueOrNull!;
    expect(f.isEmpty, isTrue);
    expect(f.nextChange, isNull);

    fake.routes.clear();
    fake.json('GET', 'hot-campaigns/c1/view', {
      'campaign': {'id': 'c1'},
      'phase': 'unknown-phase',
    });
    final v = (await repo.viewFor(studentUser, 'c1')).valueOrNull!;
    expect(v.phase, HotPhase.ended, reason: 'unknown phase falls back to ended');
    expect(v.window, isNull);
    expect(v.serverTime, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
  });

  test('viewFor maps the campaign view', () async {
    fake.json('GET', 'hot-campaigns/c1/view', _view('c1'));
    final v = (await repo.viewFor(studentUser, 'c1')).valueOrNull!;
    expect(v.campaign.id, 'c1');
    expect(v.phase, HotPhase.active);
    expect(v.window, isNotNull);
  });

  test('track posts the event name and swallows transport failures', () async {
    fake.noContent('POST', 'hot-campaigns/c1/track');
    await repo.track(studentUser, 'c1', HotEvent.click);
    expect(FakeApi.bodyOf(fake.last('POST', 'hot-campaigns/c1/track')), {'event': 'click'});

    await repo.track(studentUser, 'c1', HotEvent.impression);
    expect(FakeApi.bodyOf(fake.last('POST', 'hot-campaigns/c1/track')), {'event': 'impression'});

    fake.routes.clear();
    fake.problem('POST', 'hot-campaigns/c1/track', 500, 'server_error');
    await expectLater(repo.track(studentUser, 'c1', HotEvent.visit), completes);
  });

  test('list maps campaigns and only sends familyId when provided', () async {
    fake.json('GET', 'hot-campaigns', [_view('c1'), _view('c2', phase: 'draft')]);
    final rows = (await repo.list(adminUser)).valueOrNull!;
    expect(rows.map((r) => r.campaign.id), ['c1', 'c2']);
    expect(rows.last.phase, HotPhase.draft);
    expect(fake.last('GET', 'hot-campaigns').queryParameters.containsKey('familyId'), isFalse);

    fake.routes.clear();
    fake.json('GET', 'hot-campaigns', []);
    expect((await repo.list(adminUser, familyId: 'fam-1')).valueOrNull, isEmpty);
    expect(fake.last('GET', 'hot-campaigns').queryParameters, {'familyId': 'fam-1'});

    fake.routes.clear();
    fake.json('GET', 'hot-campaigns', null);
    expect((await repo.list(adminUser)).valueOrNull, isEmpty);
  });

  test('baseWheels maps LuckyWheel JSON', () async {
    fake.json('GET', 'hot-campaigns/families/fam-1/base-wheels', [
      {'id': 'w1', 'familyId': 'fam-1', 'nameAr': 'Wheel', 'nameEn': 'Wheel EN', 'enabled': true, 'published': true},
      {'id': 'w2', 'familyId': 'fam-1', 'nameAr': 'Other', 'nameEn': 'Other'},
    ]);

    final wheels = (await repo.baseWheels(adminUser, 'fam-1')).valueOrNull!;
    expect(wheels.map((w) => w.id), ['w1', 'w2']);
    expect(wheels.first.nameEn, 'Wheel EN');
    expect(wheels.first.isLive, isTrue);
    expect(wheels.last.isLive, isFalse);

    fake.routes.clear();
    fake.json('GET', 'hot-campaigns/families/fam-1/base-wheels', null);
    expect((await repo.baseWheels(adminUser, 'fam-1')).valueOrNull, isEmpty);
  });

  test('save, lifecycle, enabled and delete write through and bump changes', () async {
    var notified = 0;
    repo.changes.addListener(() => notified++);

    const campaign = HotCampaign(id: 'c1', familyId: 'fam-1', nameAr: 'A', nameEn: 'A EN', lifecycle: HotLifecycle.published, priority: 2);
    fake.json('PUT', 'hot-campaigns/c1', campaign.toJson());
    final saved = (await repo.save(adminUser, campaign)).valueOrNull!;
    expect(saved.id, 'c1');
    expect(saved.nameEn, 'A EN');
    final put = FakeApi.bodyOf(fake.last('PUT', 'hot-campaigns/c1'));
    expect(put['id'], 'c1');
    expect(put['lifecycle'], 'published');
    expect(put.containsKey('schedule'), isTrue);
    expect(notified, 1);

    fake.noContent('PUT', 'hot-campaigns/c1/lifecycle');
    expect((await repo.setLifecycle(adminUser, 'c1', HotLifecycle.archived)).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'hot-campaigns/c1/lifecycle')), {'lifecycle': 'archived'});
    expect(notified, 2);

    fake.noContent('PUT', 'hot-campaigns/c1/enabled');
    expect((await repo.setEnabled(adminUser, 'c1', false)).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'hot-campaigns/c1/enabled')), {'enabled': false});
    expect(notified, 3);

    fake.noContent('DELETE', 'hot-campaigns/c1');
    expect((await repo.delete(adminUser, 'c1')).isOk, isTrue);
    expect(notified, 4);

    fake.routes.clear();
    fake.problem('DELETE', 'hot-campaigns/c1', 403, 'forbidden');
    expect((await repo.delete(adminUser, 'c1')).failureOrNull, isA<UnauthorizedFailure>());
    expect(notified, 4, reason: 'failed writes do not bump changes');
  });

  test('analytics maps counters and byPrize with defaults', () async {
    fake.json('GET', 'hot-campaigns/c1/analytics', {
      'impressions': 100,
      'clicks': 25,
      'visits': 10,
      'uniqueViewers': 20,
      'spins': 8,
      'wins': 3,
      'uniqueSpinners': 5,
      'byPrize': {'p1': 2, 'p2': 1},
    });

    final a = (await repo.analytics(adminUser, 'c1')).valueOrNull!;
    expect(a.impressions, 100);
    expect(a.clicks, 25);
    expect(a.visits, 10);
    expect(a.uniqueViewers, 20);
    expect(a.spins, 8);
    expect(a.wins, 3);
    expect(a.uniqueSpinners, 5);
    expect(a.byPrize, {'p1': 2, 'p2': 1});
    expect(a.clickRate, closeTo(0.25, 1e-9));
    expect(a.participationRate, closeTo(0.25, 1e-9));

    fake.routes.clear();
    fake.json('GET', 'hot-campaigns/c2/analytics', {});
    final empty = (await repo.analytics(adminUser, 'c2')).valueOrNull!;
    expect(empty.impressions, 0);
    expect(empty.clickRate, 0);
    expect(empty.participationRate, 0);
    expect(empty.byPrize, isEmpty);
  });

  test('dispatchDue is a no-op, newId is a GUID and now is UTC', () async {
    expect(await repo.dispatchDue(), 0);
    expect(fake.requests, isEmpty);

    final id = repo.newId();
    expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(repo.newId(), isNot(id));
    expect(repo.now().isUtc, isTrue);
  });

  test('failures map server problems', () async {
    fake.problem('GET', 'hot-campaigns/floating', 403, 'forbidden');
    expect((await repo.floatingFor(studentUser)).failureOrNull, isA<UnauthorizedFailure>());

    fake.problem('GET', 'hot-campaigns', 500, 'server_error');
    expect((await repo.list(adminUser)).failureOrNull, isA<UnexpectedFailure>());

    fake.problem('GET', 'hot-campaigns/c9/analytics', 404, 'not_found');
    expect((await repo.analytics(adminUser, 'c9')).failureOrNull, isA<NotFoundFailure>());
  });
}
