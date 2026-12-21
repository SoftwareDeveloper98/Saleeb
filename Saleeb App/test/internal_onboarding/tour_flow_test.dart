import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/internal_onboarding/data/remote_tour_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _slide(String id, {String? actionRoute}) => {
  'id': id,
  'titleAr': 'Title AR $id',
  'titleEn': 'Title EN $id',
  'bodyAr': 'Body AR',
  'bodyEn': 'Body EN',
  'image': '/img.png',
  'icon': 'star',
  'animation': 'slide',
  'actionRoute': actionRoute,
  'actionLabelAr': '',
  'actionLabelEn': 'Go',
};

Map<String, Object?> _campaign(String id, {String frequency = 'once'}) => {
  'id': id,
  'nameAr': 'Name AR',
  'nameEn': 'Name EN',
  'enabled': true,
  'priority': 3,
  'trigger': 'afterLogin',
  'frequency': frequency,
  'intervalDays': 14,
  'startsAt': '2026-12-01T00:00:00Z',
  'roles': ['student'],
  'slides': [_slide('sl1')],
  'revision': 2,
};

Map<String, Object?> _config() => {
  'kind': 'internal_in_app',
  'seasonalEnabled': true,
  'forcedSeasonId': 'fast',
  'campaigns': [_campaign('c1', frequency: 'everyLogin')],
};

Map<String, Object?> _plan(String campaignId) => {
  'plan': {
    'campaign': _campaign(campaignId),
    'slides': [_slide('sl1'), {'titleEn': 'missing id'}, _slide('sl2')],
    'seasonId': 'fast',
  },
};

void main() {
  late FakeApi fake;
  late RemoteTourRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteTourRepository(testDio(fake));
  });

  test('published maps config, campaigns, slides and optional fields', () async {
    fake.json('GET', 'content/tours/published', _config());

    final c = (await repo.published(studentUser)).valueOrNull!;
    expect(fake.last('GET', 'content/tours/published').queryParameters.containsKey('familyId'), isFalse);
    expect(c.seasonalEnabled, isTrue);
    expect(c.forcedSeasonId, 'fast');
    expect(c.campaigns, hasLength(1));
    final camp = c.campaigns.single;
    expect(camp.id, 'c1');
    expect(camp.nameAr, 'Name AR');
    expect(camp.nameEn, 'Name EN');
    expect(camp.priority, 3);
    expect(camp.trigger, TourTrigger.afterLogin);
    expect(camp.frequency, TourFrequency.everyLogin);
    expect(camp.intervalDays, 14);
    expect(camp.startsAt, DateTime.utc(2026, 12, 1));
    expect(camp.roles, ['student']);
    expect(camp.revision, 2);
    expect(camp.slides.single.id, 'sl1');
    expect(camp.slides.single.titleEn, 'Title EN sl1');
    expect(camp.slides.single.actionLabelEn, 'Go');
    expect(camp.canSkip, isTrue);
    expect(camp.canReplay, isTrue);

    fake.routes.clear();
    fake.json('GET', 'content/tours/published', null);
    final empty = (await repo.published(adminUser, familyId: 'fam-1')).valueOrNull!;
    expect(fake.last('GET', 'content/tours/published').queryParameters, {'familyId': 'fam-1'});
    expect(empty.campaigns, isEmpty);
    expect(empty.seasonalEnabled, isTrue);
    expect(empty.forcedSeasonId, isNull);
  });

  test('published filters invalid campaigns and slides', () async {
    fake.json('GET', 'content/tours/published', {
      'campaigns': [
        {'id': ''},
        {'nameEn': 'no id'},
        {'id': 'valid', 'slides': [{'titleEn': 'bad'}, _slide('s1')]},
      ],
    });
    final c = (await repo.published(studentUser)).valueOrNull!;
    expect(c.campaigns.map((e) => e.id), ['valid']);
    expect(c.campaigns.single.slides.map((s) => s.id), ['s1']);
  });

  test('draft and saveDraft call the family draft endpoints', () async {
    fake.json('GET', 'content/tours/families/f1/draft', {'config': _config(), 'hasChanges': true});
    final d = (await repo.draft(adminUser, 'f1')).valueOrNull!;
    expect(d.hasChanges, isTrue);
    expect(d.config.campaigns.single.id, 'c1');

    fake.noContent('PUT', 'content/tours/families/f1/draft');
    expect((await repo.saveDraft(adminUser, 'f1', d.config)).isOk, isTrue);
    final body = FakeApi.bodyOf(fake.last('PUT', 'content/tours/families/f1/draft'));
    expect(body['kind'], 'internal_in_app');
    expect(body['forcedSeasonId'], 'fast');
    expect((body['campaigns'] as List), hasLength(1));
  });

  test('workflow maps status, step, submitter and review notes', () async {
    fake.json('GET', 'content/tours/families/f1/workflow', {
      'status': 'underReview',
      'step': 2,
      'submittedBy': 'u1',
      'notes': [
        {'byId': 'rev-1', 'at': '2026-12-19T10:00:00Z', 'decision': 'reject', 'text': 'Fix slide'},
        {'byId': 'rev-2', 'at': 'bad-date', 'decision': 'approve'},
      ],
    });
    final w = (await repo.workflow(adminUser, 'f1')).valueOrNull!;
    expect(w.status, ContentStatus.underReview);
    expect(w.step, 2);
    expect(w.submittedBy, 'u1');
    expect(w.notes, hasLength(1));
    expect(w.notes.single.byId, 'rev-1');
    expect(w.notes.single.decision, 'reject');
    expect(w.notes.single.text, 'Fix slide');
    expect(w.notes.single.at, DateTime.utc(2026, 12, 19, 10));

    fake.routes.clear();
    fake.json('GET', 'content/tours/families/f2/workflow', {});
    final empty = (await repo.workflow(adminUser, 'f2')).valueOrNull!;
    expect(empty.status, ContentStatus.draft);
    expect(empty.step, 0);
    expect(empty.notes, isEmpty);
  });

  test('workflow actions post their bodies and delete endpoints', () async {
    fake.noContent('POST', 'content/tours/families/f1/submit');
    fake.noContent('POST', 'content/tours/families/f1/review');
    fake.noContent('POST', 'content/tours/families/f1/publish');
    fake.noContent('POST', 'content/tours/families/f1/unpublish');
    fake.noContent('DELETE', 'content/tours/families/f1/schedule');
    fake.noContent('DELETE', 'content/tours/families/f1/draft');
    fake.noContent('POST', 'content/tours/families/f1/reset');
    fake.noContent('POST', 'content/tours/families/f2/copy-from/f1');

    expect((await repo.submit(adminUser, 'f1')).isOk, isTrue);
    expect((await repo.review(adminUser, 'f1', ReviewDecision.requestChanges, comment: 'Tighten')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('POST', 'content/tours/families/f1/review')), {
      'decision': 'requestChanges',
      'comment': 'Tighten',
    });
    expect((await repo.review(adminUser, 'f1', ReviewDecision.approve)).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('POST', 'content/tours/families/f1/review')), {
      'decision': 'approve',
      'comment': '',
    });

    expect((await repo.publish(adminUser, 'f1')).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('POST', 'content/tours/families/f1/publish')), {
      'at': null,
      'reshow': <String>[],
    });
    expect(
      (await repo.publish(adminUser, 'f1', at: DateTime.utc(2026, 12, 20, 18), reshow: {'c1', 'c2'})).isOk,
      isTrue,
    );
    expect(FakeApi.bodyOf(fake.last('POST', 'content/tours/families/f1/publish')), {
      'at': '2026-12-20T18:00:00.000Z',
      'reshow': ['c1', 'c2'],
    });

    expect((await repo.unpublish(adminUser, 'f1')).isOk, isTrue);
    expect((await repo.cancelSchedule(adminUser, 'f1')).isOk, isTrue);
    expect((await repo.discardDraft(adminUser, 'f1')).isOk, isTrue);
    expect((await repo.resetToDefault(adminUser, 'f1')).isOk, isTrue);
    expect((await repo.copyToFamily(adminUser, from: 'f1', to: 'f2')).isOk, isTrue);
  });

  test('scheduledAt parses Cairo wall time and handles null', () async {
    fake.json('GET', 'content/tours/families/f1/schedule', {'at': '2026-12-20T18:00:00+02:00'});
    expect((await repo.scheduledAt(adminUser, 'f1')).valueOrNull, DateTime.utc(2026, 12, 20, 16));

    fake.routes.clear();
    fake.json('GET', 'content/tours/families/f1/schedule', {'at': '2026-12-20T18:00:00'});
    expect((await repo.scheduledAt(adminUser, 'f1')).valueOrNull, DateTime.utc(2026, 12, 20, 18), reason: 'zone-less timestamps are parsed as UTC');

    fake.routes.clear();
    fake.json('GET', 'content/tours/families/f1/schedule', {'at': null});
    expect((await repo.scheduledAt(adminUser, 'f1')).valueOrNull, isNull);

    fake.routes.clear();
    fake.json('GET', 'content/tours/families/f1/schedule', {'at': 'not-a-date'});
    expect((await repo.scheduledAt(adminUser, 'f1')).valueOrNull, isNull);
  });

  test('stats and familyStats map counters and summary', () async {
    fake.json('GET', 'content/tours/families/f1/stats', {
      'c1': {'shown': 10, 'completed': 4, 'skipped': 2},
      'c2': {'shown': 1},
    });
    final stats = (await repo.stats(adminUser, 'f1')).valueOrNull!;
    expect(stats['c1']!.shown, 10);
    expect(stats['c1']!.completed, 4);
    expect(stats['c1']!.skipped, 2);
    expect(stats['c2']!.completed, 0);

    fake.json('GET', 'content/tours/families/f1/summary', {
      'activePages': 5,
      'activeCampaigns': 2,
      'totalCampaigns': 3,
      'status': 'scheduled',
      'scheduledAt': '2026-12-20T16:00:00Z',
    });
    final s = (await repo.familyStats(adminUser, 'f1')).valueOrNull!;
    expect(s.activePages, 5);
    expect(s.activeCampaigns, 2);
    expect(s.totalCampaigns, 3);
    expect(s.status, ContentStatus.scheduled);
    expect(s.scheduledAt, DateTime.utc(2026, 12, 20, 16));

    fake.routes.clear();
    fake.json('GET', 'content/tours/families/f1/summary', {
      'activePages': 0,
      'activeCampaigns': 0,
      'totalCampaigns': 0,
      'status': 'draft',
      'scheduledAt': null,
    });
    expect((await repo.familyStats(adminUser, 'f1')).valueOrNull!.scheduledAt, isNull);
  });

  test('targetableGroups maps group options', () async {
    fake.json('GET', 'content/tours/families/f1/groups', [
      {'id': 'g1', 'name': 'Grade 7'},
      {'id': 2, 'name': 'Grade 8'},
    ]);
    final rows = (await repo.targetableGroups(adminUser, 'f1')).valueOrNull!;
    expect(rows.map((g) => g.id), ['g1', '2']);
    expect(rows.map((g) => g.name), ['Grade 7', 'Grade 8']);
  });

  test('pending omits unset query params and resolves plans', () async {
    fake.json('GET', 'content/tours/pending', _plan('c1'));
    final plan = (await repo.pending(studentUser)).valueOrNull!;
    expect(fake.last('GET', 'content/tours/pending').queryParameters, isEmpty);
    expect(plan.campaign.id, 'c1');
    expect(plan.seasonId, 'fast');
    expect(plan.slides.map((s) => s.id), ['sl1', 'sl2'], reason: 'slides without id are skipped');

    fake.routes.clear();
    fake.json('GET', 'content/tours/pending', {'plan': null});
    final withArgs = await repo.pending(studentUser, route: '/shared/events', seasonId: 'fast');
    expect(withArgs.valueOrNull, isNull);
    expect(fake.last('GET', 'content/tours/pending').queryParameters, {
      'route': '/shared/events',
      'seasonId': 'fast',
    });

    fake.routes.clear();
    fake.json('GET', 'content/tours/pending', {'plan': {'campaign': null}});
    expect((await repo.pending(studentUser)).valueOrNull, isNull);
  });

  test('markShown remembers the campaign in the session exclusion list and failures do not', () async {
    fake.noContent('POST', 'content/tours/campaigns/c1/shown');
    fake.noContent('POST', 'content/tours/campaigns/c2/shown');

    expect((await repo.markShown(studentUser, 'c1')).isOk, isTrue);
    expect((await repo.markShown(studentUser, 'c2')).isOk, isTrue);

    fake.json('GET', 'content/tours/pending', {'plan': null});
    await repo.pending(studentUser);
    expect(fake.last('GET', 'content/tours/pending').queryParameters, {'exclude': 'c1,c2'});

    // A failure for a new campaign does not add it to the session set.
    fake.problem('POST', 'content/tours/campaigns/c3/shown', 500, 'server_error');
    expect((await repo.markShown(studentUser, 'c3')).failureOrNull, isA<UnexpectedFailure>());
    await repo.pending(studentUser);
    expect(fake.last('GET', 'content/tours/pending').queryParameters, {'exclude': 'c1,c2'});
  });

  test('markCompleted, markSkipped, replayable and planFor use their endpoints', () async {
    fake.noContent('POST', 'content/tours/campaigns/c1/completed');
    fake.noContent('POST', 'content/tours/campaigns/c1/skipped');
    fake.json('GET', 'content/tours/replayable', [
      _campaign('c1'),
      {'id': ''},
      {'id': 'c2', 'nameEn': 'Second'},
    ]);
    fake.json('GET', 'content/tours/plan/c1', _plan('c1'));

    expect((await repo.markCompleted(studentUser, 'c1')).isOk, isTrue);
    expect((await repo.markSkipped(studentUser, 'c1')).isOk, isTrue);
    final rows = (await repo.replayable(studentUser)).valueOrNull!;
    expect(rows.map((r) => r.id), ['c1', 'c2']);

    final plan = (await repo.planFor(studentUser, 'c1', seasonId: 'fast', familyId: 'f1')).valueOrNull!;
    expect(plan.campaign.id, 'c1');
    expect(fake.last('GET', 'content/tours/plan/c1').queryParameters, {
      'seasonId': 'fast',
      'familyId': 'f1',
    });

    fake.routes.clear();
    fake.json('GET', 'content/tours/plan/c2', {'plan': null});
    expect((await repo.planFor(studentUser, 'c2')).valueOrNull, isNull);
  });

  test('failures map server problems', () async {
    fake.problem('GET', 'content/tours/published', 403, 'forbidden');
    expect((await repo.published(studentUser)).failureOrNull, isA<UnauthorizedFailure>());

    fake.problem('POST', 'content/tours/families/f1/submit', 409, 'invalid_state', title: 'Not ready');
    expect((await repo.submit(adminUser, 'f1')).failureOrNull, const ValidationFailure('Not ready'));

    fake.problem('GET', 'content/tours/replayable', 500, 'server_error');
    expect((await repo.replayable(studentUser)).failureOrNull, isA<UnexpectedFailure>());
  });
}
