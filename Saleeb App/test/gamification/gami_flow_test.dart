import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/gamification/data/remote_gami_repository.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';

import '../helpers/test_harness.dart';

const _servant = AppUser(
  id: 'sv-1',
  role: UserRole.servant,
  fullName: 'Servant One',
  displayName: 'Servant',
  familyId: 'fam-1',
  classId: 'class-1',
);

const _familylessStudent = AppUser(id: 'x', role: UserRole.student, fullName: 'No Family', displayName: 'No Family');

Map<String, Object?> _page(List<Map<String, Object?>> items, {bool hasNext = false}) => {'items': items, 'hasNext': hasNext};

Map<String, Object?> _compJson(
  String id, {
  String familyId = 'fam-1',
  String title = 'Memory Cup',
  String scope = 'family',
  String status = 'active',
  List<String>? groupIds,
  List<String>? familyIds,
  List<String>? stageIds,
  Map<String, Object?>? extra,
}) => {
  'id': id,
  'familyId': familyId,
  'title': title,
  'description': 'Cup description',
  'scope': scope,
  'groupId': groupIds != null && groupIds.length == 1 ? groupIds.first : null,
  'groupIds': groupIds ?? const <String>[],
  'familyIds': familyIds ?? const <String>[],
  'startsAt': '2026-12-01T00:00:00Z',
  'endsAt': '2026-12-31T00:00:00Z',
  'effectiveStatus': status,
  'winnerPoints': 100,
  'resultsPublishedAt': null,
  'extra': extra ??
      {
        'titleEn': 'Memory Cup EN',
        'descEn': 'Cup description EN',
        'cover': '/cup.png',
        'stageIds': stageIds ?? ['st-1'],
        'managerIds': ['m-1'],
        'scoring': 'all',
        'autoEnroll': true,
        'showLeaderboard': false,
        'prizePoints': [100, 50, 25],
        'achievementId': 'ach-1',
        'milestones': [10, 20],
      },
};

Map<String, Object?> _chalJson(
  String id, {
  String familyId = 'fam-1',
  String title = 'Read Psalm 23',
  String status = 'active',
  String? mySubmissionStatus,
  String? endsAt,
  List<String>? groupIds,
  List<String>? studentIds,
  Map<String, Object?>? extra,
}) => {
  'id': id,
  'familyId': familyId,
  'title': title,
  'description': 'Challenge description',
  'categoryId': 'cat-1',
  'groupIds': groupIds ?? const <String>['g1'],
  'groupId': (groupIds == null || groupIds.length == 1) ? (groupIds?.first ?? 'g1') : null,
  'studentIds': studentIds ?? const <String>[],
  'competitionId': 'comp-1',
  'startsAt': '2026-12-10T00:00:00Z',
  'endsAt': endsAt ?? '2026-12-20T00:00:00Z',
  'points': 30,
  'requiresReview': true,
  'effectiveStatus': status,
  'mySubmissionStatus': mySubmissionStatus,
  'extra': extra ??
      {
        'titleEn': 'Psalm 23',
        'descEn': 'Challenge description EN',
        'cover': '/chal.png',
        'requirementsAr': '',
        'requirementsEn': 'Read daily',
        'evidence': 'image',
        'shopPoints': 5,
        'achievementId': 'ach-1',
        'maxParticipants': 20,
        'allowResubmit': true,
      },
};

Map<String, Object?> _boardJson({String? meId}) => {
  'rows': [
    {'studentId': 's1', 'name': 'Mina', 'avatar': '/a.png', 'points': 40, 'rank': 1},
    {'studentId': meId ?? 's2', 'name': 'John', 'points': 25, 'rank': 2},
  ],
  if (meId != null)
    'me': {'studentId': meId, 'name': 'Me', 'avatar': null, 'points': 10, 'rank': 3},
};

void main() {
  late FakeApi fake;
  late RemoteGamiRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteGamiRepository(testDio(fake), now: () => fixedNow());
  });

  group('student overview and challenges', () {
    late int changes;
    void valChanges() {
      changes = 0;
      void onChange() => changes++;
      repo.changes.addListener(onChange);
      addTearDown(() => repo.changes.removeListener(onChange));
    }
    test('overview aggregates profile, active challenges, competitions, boards and achievements', () async {
      fake.json('GET', 'families/fam-1/gamification/me/overview', {
        'weekPoints': 15,
        'monthPoints': 60,
        'totalPoints': 250,
        'familyRank': 2,
        'groupRank': 1,
        'recentAchievements': [
          {'id': 'ach-1', 'titleAr': 'نجم', 'titleEn': 'Star', 'icon': 'star'},
        ],
      });
      fake.json('GET', 'families/fam-1/gamification/categories', [
        {'id': 'cat-1', 'nameAr': 'حفظ', 'nameEn': 'Memory', 'icon': 'book'},
      ]);
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([
        _chalJson('ch-late', endsAt: '2026-12-25T00:00:00Z'),
        _chalJson('ch-early', endsAt: '2026-12-15T00:00:00Z', mySubmissionStatus: 'pending'),
        _chalJson('ch-draft', status: 'draft'),
        _chalJson('ch-done', status: 'ended'),
      ]));
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([
        _compJson('comp-1', status: 'active'),
        _compJson('comp-draft', status: 'draft'),
        _compJson('comp-arch', status: 'archived'),
      ]));
      fake.json('GET', 'gamification/cross-family-competitions', _page([
        _compJson('comp-x', familyId: 'fam-2', scope: 'crossFamily', familyIds: ['fam-1', 'fam-2'], status: 'scheduled'),
      ]));
      fake.json('GET', 'families/fam-1/gamification/leaderboard', _boardJson(meId: studentUser.id));
      fake.json('GET', 'families/fam-1/gamification/leaderboard', _boardJson(meId: studentUser.id));

      final overview = (await repo.overview(studentUser)).valueOrNull!;

      expect(overview.config.familyId, 'fam-1');
      expect(overview.weekPoints, 15);
      expect(overview.monthPoints, 60);
      expect(overview.totalPoints, 250);
      expect(overview.familyRank, 2);
      expect(overview.groupRank, 1);
      expect(overview.activeChallenges.map((c) => c.challenge.id), ['ch-late', 'ch-early']);
      expect(overview.activeChallenges.last.state, MyState.underReview);
      expect(overview.activeChallenges.first.categoryName, 'حفظ');
      expect(overview.deadlines.map((c) => c.challenge.id), ['ch-early', 'ch-late']);
      expect(overview.myCompetitions.map((c) => c.id), ['comp-1', 'comp-x']);
      expect(overview.myCompetitions.last.scope, CompScope.crossFamily);
      expect(overview.myCompetitions.last.familyId, crossFamilyId);
      expect(overview.familyTop.map((r) => r.person.id), ['s1', studentUser.id]);
      expect(overview.familyTop.last.isMe, isTrue, reason: 's2 is the viewer id in the fixture');
      expect(overview.familyTop.first.entry.points, 40);
      expect(overview.groupTop, isNotEmpty);
      expect(overview.recentAchievements.single.$1.achievementId, 'ach-1');
      expect(overview.recentAchievements.single.$2.nameEn, 'Star');
      expect(overview.recentAchievements.single.$2.icon, 'star');

      final boards = fake.sent('GET', 'families/fam-1/gamification/leaderboard');
      expect(boards.first.queryParameters, {'period': 'month', 'limit': 5});
      expect(boards.last.queryParameters, {'period': 'month', 'limit': 5, 'groupId': 'class-1'});
    });

    test('overview skips group board and tolerates missing optional counters', () async {
      fake.json('GET', 'families/fam-1/gamification/me/overview', {
        'weekPoints': 0,
        'monthPoints': 0,
        'totalPoints': 0,
        'recentAchievements': [],
      });
      fake.json('GET', 'families/fam-1/gamification/categories', []);
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([]));
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([]));
      fake.json('GET', 'gamification/cross-family-competitions', _page([]));
      fake.json('GET', 'families/fam-1/gamification/leaderboard', {'rows': [], 'me': null});
      fake.json('GET', 'families/fam-1/gamification/leaderboard', {'rows': []});

      final overview = (await repo.overview(otherStudentUser)).valueOrNull!;

      expect(overview.familyRank, isNull);
      expect(overview.groupRank, isNull);
      expect(overview.recentAchievements, isEmpty);
      expect(overview.familyTop, isEmpty);
      expect(overview.groupTop, isEmpty);
      expect(fake.sent('GET', 'families/fam-1/gamification/leaderboard'), hasLength(2));
    });

    test('myChallenges walks every page and maps every submission state', () async {
      fake.json('GET', 'families/fam-1/gamification/categories', [
        {'id': 'cat-1', 'nameAr': 'Memory', 'nameEn': 'Memory'},
      ]);
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([
        _chalJson('c-open', mySubmissionStatus: null),
        _chalJson('c-pending', mySubmissionStatus: 'pending', extra: {..._chalJson('x')['extra'] as Map<String, Object?>, 'maxParticipants': 1}),
      ], hasNext: true));
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([
        _chalJson('c-approved', mySubmissionStatus: 'approved'),
        _chalJson('c-rejected-open', mySubmissionStatus: 'rejected'),
        _chalJson('c-rejected-closed', status: 'ended', mySubmissionStatus: 'rejected'),
        _chalJson('c-cancelled', mySubmissionStatus: 'cancelled'),
        _chalJson('c-draft', status: 'draft'),
        _chalJson('c-closed', status: 'ended'),
        _chalJson('c-paused', status: 'paused'),
      ]));

      final list = (await repo.myChallenges(studentUser)).valueOrNull!;

      expect(list.map((c) => c.challenge.id), [
        'c-open',
        'c-pending',
        'c-approved',
        'c-rejected-open',
        'c-rejected-closed',
        'c-cancelled',
        'c-draft',
        'c-closed',
        'c-paused',
      ]);
      expect(list.map((c) => c.state), [
        MyState.joined,
        MyState.underReview,
        MyState.completed,
        MyState.rejected,
        MyState.expired,
        MyState.cancelled,
        MyState.notJoined,
        MyState.expired,
        MyState.notJoined,
      ]);
      expect(list.first.canJoin, isFalse, reason: 'an open challenge without a submission is already joinable');
      expect(list[6].canJoin, isFalse, reason: 'draft challenges are not joinable');
      expect(list.first.canSubmit, isTrue);
      expect(list[1].canJoin, isFalse);
      expect(list[2].challenge.points, 30);
      expect(list[3].canSubmit, isTrue, reason: 'rejected open challenges can be resubmitted');
      expect(list[4].canSubmit, isFalse);
      expect(list.every((c) => c.categoryName == 'Memory'), isTrue);
      expect(fake.sent('GET', 'families/fam-1/gamification/challenges').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('challengeFor and join look the challenge up and fail with NotFound when absent', () async {
      fake.json('GET', 'families/fam-1/gamification/categories', []);
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([_chalJson('ch-1')]));

      final found = (await repo.challengeFor(studentUser, 'ch-1')).valueOrNull!;
      expect(found.challenge.id, 'ch-1');
      final joined = (await repo.join(studentUser, 'ch-1')).valueOrNull!;
      expect(joined.challenge.id, 'ch-1');
      expect(fake.sent('POST', 'families/fam-1/gamification/challenges/ch-1/submissions'), isEmpty);

      expect((await repo.challengeFor(studentUser, 'missing')).failureOrNull, const NotFoundFailure('challenge'));
      expect((await repo.join(studentUser, 'missing')).failureOrNull, const NotFoundFailure('challenge'));
    });

    test('submit posts note and first evidence, notifies changes and re-reads the challenge', () async {
      valChanges();
      fake.noContent('POST', 'families/fam-1/gamification/challenges/ch-1/submissions');
      fake.json('GET', 'families/fam-1/gamification/categories', []);
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([_chalJson('ch-1', mySubmissionStatus: 'pending')]));

      final view = (await repo.submit(studentUser, 'ch-1', note: 'Done', evidence: ['/proof.png', '/second.png'])).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/challenges/ch-1/submissions')), {
        'text': 'Done',
        'mediaUrl': '/proof.png',
      });
      expect(view.state, MyState.underReview);
      expect(changes, 1);

      fake.routes.clear();
      fake.noContent('POST', 'families/fam-1/gamification/challenges/ch-1/submissions');
      fake.json('GET', 'families/fam-1/gamification/categories', []);
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([_chalJson('ch-1', mySubmissionStatus: 'pending')]));
      await repo.submit(studentUser, 'ch-1');
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/challenges/ch-1/submissions')), {'text': null, 'mediaUrl': null});
      expect(changes, 2);
    });

    test('submit maps duplicate and closed errors without touching changes', () async {
      valChanges();
      for (final code in ['duplicate_submission', 'submission_exists']) {
        fake.routes.clear();
        fake.problem('POST', 'families/fam-1/gamification/challenges/ch-1/submissions', 409, code);
        final r = await repo.submit(studentUser, 'ch-1');
        expect(r.failureOrNull, const ValidationFailure('gami.err.alreadySubmitted'), reason: code);
      }
      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/gamification/challenges/ch-1/submissions', 409, 'challenge_closed');
      expect((await repo.submit(studentUser, 'ch-1')).failureOrNull, const ValidationFailure('gami.err.closed'));
      expect(changes, 0);
      expect(fake.sent('GET', 'families/fam-1/gamification/challenges'), isEmpty);
    });

    test('cancelParticipation cancels the pending submission or reports NotFound', () async {
      valChanges();
      fake.json('GET', 'families/fam-1/gamification/submissions', _page([
        {'id': 'sub-1', 'challengeId': 'ch-1', 'status': 'pending'},
      ]));
      fake.noContent('POST', 'families/fam-1/gamification/submissions/sub-1/cancel');
      fake.json('GET', 'families/fam-1/gamification/categories', []);
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([_chalJson('ch-1', mySubmissionStatus: 'cancelled')]));

      final view = (await repo.cancelParticipation(studentUser, 'ch-1')).valueOrNull!;

      expect(fake.last('GET', 'families/fam-1/gamification/submissions').queryParameters, {
        'challengeId': 'ch-1',
        'status': 'pending',
        'page': 1,
        'pageSize': 100,
      });
      expect(fake.sent('POST', 'families/fam-1/gamification/submissions/sub-1/cancel'), hasLength(1));
      expect(view.state, MyState.cancelled);
      expect(changes, 1);

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/gamification/submissions', _page([]));
      final missing = await repo.cancelParticipation(studentUser, 'ch-1');
      expect(missing.failureOrNull, const NotFoundFailure('submission'));
      expect(changes, 1);
      expect(fake.sent('POST', 'families/fam-1/gamification/submissions/sub-1/cancel'), hasLength(1));
    });


    test('myCompetitions merges family and cross-family rows without duplicates', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([
        _compJson('comp-1', scope: 'groups', groupIds: ['g1', 'g2'], stageIds: ['st-1'], extra: {
          'titleEn': 'Cup EN',
          'descEn': 'Desc EN',
          'cover': '/cup.png',
          'stageIds': ['st-1'],
          'managerIds': ['m-1'],
          'scoring': 'all',
          'autoEnroll': false,
          'showLeaderboard': false,
          'prizePoints': [100, 50],
          'achievementId': 'ach-1',
          'milestones': [10, 20],
        }),
        _compJson('comp-2', scope: 'group', groupIds: ['g1'], extra: {
          'scoring': 'weird',
          'prizePoints': <int>[],
          'autoEnroll': true,
          'showLeaderboard': true,
        }),
        _compJson('comp-3', scope: 'groups', groupIds: ['g1', 'g2'], extra: {
          'prizePoints': <int>[],
          'milestones': <int>[],
          'autoEnroll': true,
          'showLeaderboard': true,
        }),
      ]));
      fake.json('GET', 'gamification/cross-family-competitions', _page([
        _compJson('comp-1'),
        _compJson('comp-x', familyId: 'fam-2', scope: 'crossFamily', familyIds: ['fam-1', 'fam-2'], extra: {
          'titleEn': 'Cross EN',
          'scoring': 'all',
          'autoEnroll': false,
          'showLeaderboard': true,
          'prizePoints': [30],
          'milestones': [5],
          'familyIds': ['fam-1', 'fam-2'],
          'achievementId': 'should-drop',
        }),
      ]));

      final comps = (await repo.myCompetitions(studentUser)).valueOrNull!;

      expect(comps.map((c) => c.id), ['comp-1', 'comp-2', 'comp-3', 'comp-x']);
      final c1 = comps[0];
      expect(c1.familyId, 'fam-1');
      expect(c1.titleAr, 'Memory Cup');
      expect(c1.titleEn, 'Cup EN');
      expect(c1.descAr, 'Cup description');
      expect(c1.descEn, 'Desc EN');
      expect(c1.cover, '/cup.png');
      expect(c1.scope, CompScope.groups);
      expect(c1.groupIds, ['g1', 'g2']);
      expect(c1.stageIds, ['st-1']);
      expect(c1.familyIds, isEmpty);
      expect(c1.managerIds, ['m-1']);
      expect(c1.start, DateTime.utc(2026, 12, 1));
      expect(c1.end, DateTime.utc(2026, 12, 31));
      expect(c1.status, GStatus.active);
      expect(c1.scoring, Scoring.all);
      expect(c1.autoEnroll, isFalse);
      expect(c1.showLeaderboard, isFalse);
      expect(c1.prizePoints, [100, 50]);
      expect(c1.achievementId, 'ach-1');
      expect(c1.milestones, [10, 20]);
      expect(c1.createdAt, DateTime.utc(2026, 12, 1));
      expect(c1.resultsPublishedAt, isNull);

      final c2 = comps[1];
      expect(c2.scope, CompScope.group);
      expect(c2.groupIds, ['g1']);
      expect(c2.scoring, Scoring.linked);
      expect(c2.prizePoints, [100], reason: 'falls back to winnerPoints');
      expect(c2.milestones, [50, 100, 200, 300]);
      expect(c2.titleEn, '');

      final c3 = comps[2];
      expect(c3.scope, CompScope.groups);
      expect(c3.groupIds, ['g1', 'g2']);

      final cx = comps[3];
      expect(cx.familyId, crossFamilyId);
      expect(cx.scope, CompScope.crossFamily);
      expect(cx.familyIds, ['fam-1', 'fam-2']);
      expect(cx.groupIds, isEmpty);
      expect(cx.stageIds, isEmpty);
      expect(cx.achievementId, isNull);
      expect(cx.prizePoints, [30]);
      expect(cx.status, GStatus.active);
      expect(cx.autoEnroll, isFalse);
    });

    test('familyIds with more than one entry force a cross-family scope', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([
        _compJson('comp-force-cross', familyId: 'fam-1', scope: 'family', familyIds: ['fam-1', 'fam-2']),
      ]));
      fake.json('GET', 'gamification/cross-family-competitions', _page([]));

      final comps = (await repo.myCompetitions(studentUser)).valueOrNull!;

      expect(comps.single.scope, CompScope.crossFamily);
      expect(comps.single.familyId, crossFamilyId);
      expect(comps.single.familyIds, ['fam-1', 'fam-2']);
    });

    test('myCompetitions tolerates a forbidden cross-family listing', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([_compJson('comp-1')]));
      fake.problem('GET', 'gamification/cross-family-competitions', 403, 'forbidden');

      final comps = (await repo.myCompetitions(studentUser)).valueOrNull!;

      expect(comps.map((c) => c.id), ['comp-1']);
    });

    test('joinedCompetitionIds includes joined and auto-enrolled competitions only', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([
        {..._compJson('c-joined'), 'joined': true},
        _compJson('c-auto'),
        {
          ..._compJson('c-not-joined'),
          'joined': false,
          'extra': {..._compJson('x')['extra'] as Map<String, Object?>, 'autoEnroll': false},
        },
        {
          ..._compJson('c-joined-manual'),
          'joined': true,
          'extra': {..._compJson('x')['extra'] as Map<String, Object?>, 'autoEnroll': false},
        },
      ]));
      fake.json('GET', 'gamification/cross-family-competitions', _page([
        {
          ..._compJson('c-cross', familyId: 'fam-2', scope: 'crossFamily', familyIds: ['fam-1', 'fam-2']),
          'joined': false,
          'extra': {..._compJson('x')['extra'] as Map<String, Object?>, 'autoEnroll': false},
        },
      ]));

      final ids = (await repo.joinedCompetitionIds(studentUser)).valueOrNull!;

      expect(ids, {'c-joined', 'c-auto', 'c-joined-manual'});
    });

    test('joinCompetition routes to the family or global endpoint and refreshes', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([_compJson('comp-1', status: 'scheduled')]));
      fake.noContent('POST', 'families/fam-1/gamification/competitions/comp-1/join');
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([_compJson('comp-1', status: 'active')]));

      final joined = (await repo.joinCompetition(studentUser, 'comp-1')).valueOrNull!;
      expect(joined.status, GStatus.active);
      expect(fake.sent('POST', 'families/fam-1/gamification/competitions/comp-1/join'), hasLength(1));
    });

    test('joinCompetition uses the global endpoint for cross-family competitions', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([
        _compJson('comp-x', familyId: 'fam-1', scope: 'crossFamily', familyIds: ['fam-1', 'fam-2']),
      ]));
      fake.noContent('POST', 'gamification/cross-family-competitions/comp-x/join');

      final joined = (await repo.joinCompetition(studentUser, 'comp-x')).valueOrNull!;

      expect(joined.id, 'comp-x');
      expect(joined.scope, CompScope.crossFamily);
      expect(fake.sent('POST', 'gamification/cross-family-competitions/comp-x/join'), hasLength(1));
      expect(fake.sent('POST', 'families/fam-1/gamification/competitions/comp-x/join'), isEmpty);
    });

    test('joinCompetition falls back to the global list for a competition the family does not list', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([]));
      fake.noContent('POST', 'gamification/cross-family-competitions/comp-x/join');
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([]));
      fake.json('GET', 'gamification/cross-family-competitions', _page([
        _compJson('comp-x', familyId: 'fam-2', scope: 'crossFamily', familyIds: ['fam-1', 'fam-2']),
      ]));

      final joined = (await repo.joinCompetition(studentUser, 'comp-x')).valueOrNull!;

      expect(joined.id, 'comp-x');
      expect(joined.scope, CompScope.crossFamily);
      expect(fake.sent('GET', 'families/fam-1/gamification/competitions'), hasLength(2));
      expect(fake.sent('GET', 'gamification/cross-family-competitions'), hasLength(1));
    });

    test('joinCompetition reports NotFound when no list carries the competition, and maps failures', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([]));
      fake.noContent('POST', 'gamification/cross-family-competitions/gone/join');
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([]));
      fake.json('GET', 'gamification/cross-family-competitions', _page([]));

      expect((await repo.joinCompetition(studentUser, 'gone')).failureOrNull, const NotFoundFailure('competition'));

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([_compJson('comp-1')]));
      fake.problem('POST', 'families/fam-1/gamification/competitions/comp-1/join', 409, 'competition_closed');
      expect((await repo.joinCompetition(studentUser, 'comp-1')).failureOrNull, const ValidationFailure('gami.err.closed'));
    });

    test('boards map rows, me, group and competition routes', () async {
      fake.json('GET', 'families/fam-1/gamification/leaderboard', _boardJson(meId: studentUser.id));
      fake.json('GET', 'families/fam-1/gamification/leaderboard', _boardJson(meId: studentUser.id));

      final family = (await repo.studentBoard(studentUser, family: true, period: Period.week)).valueOrNull!;
      expect(family.rows, hasLength(2));
      expect(family.rows.first.person.id, 's1');
      expect(family.rows.first.person.name, 'Mina');
      expect(family.rows.first.person.avatar, '/a.png');
      expect(family.rows.first.entry.points, 40);
      expect(family.rows.first.entry.rank, 1);
      expect(family.rows.first.total, 40);
      expect(family.rows[1].isMe, isTrue);
      expect(family.me!.isMe, isTrue);
      expect(family.me!.entry.rank, 3);
      expect(family.range.start, isNotNull);
      expect(family.range.end, isNotNull);
      expect(fake.last('GET', 'families/fam-1/gamification/leaderboard').queryParameters, {'period': 'week', 'limit': 50});

      final group = (await repo.studentBoard(studentUser, family: false, period: Period.all)).valueOrNull!;
      expect(group.rows, isNotEmpty);
      expect(fake.last('GET', 'families/fam-1/gamification/leaderboard').queryParameters, {
        'period': 'all',
        'limit': 50,
        'groupId': 'class-1',
      });
    });

    test('studentBoard rejects a group board without a class and uses the global route for cross competitions', () async {
      expect((await repo.studentBoard(_familylessStudent, family: false, period: Period.week)).failureOrNull, const NotFoundFailure('group'));
      expect(fake.requests, isEmpty);

      fake.json('GET', 'gamification/cross-family-competitions/comp-x/board', {'rows': _boardJson()['rows'], 'me': null});
      final cross = (await repo.studentBoard(_familylessStudent, family: true, period: Period.month, competitionId: 'comp-x')).valueOrNull!;
      expect(cross.rows.map((r) => r.person.id), ['s1', 's2']);
      expect(cross.me, isNull);
      expect(cross.rows.every((r) => !r.isMe), isTrue);
      expect(fake.last('GET', 'gamification/cross-family-competitions/comp-x/board').queryParameters, {'limit': 50});
    });

    test('studentBoard falls back to the global board when the family route answers 404', () async {
      fake.problem('GET', 'families/fam-1/gamification/competitions/comp-x/board', 404, 'not_found');
      fake.json('GET', 'gamification/cross-family-competitions/comp-x/board', {'rows': _boardJson()['rows'], 'me': null});

      final board = (await repo.studentBoard(studentUser, family: true, period: Period.month, competitionId: 'comp-x')).valueOrNull!;

      expect(board.rows, hasLength(2));
      expect(fake.sent('GET', 'families/fam-1/gamification/competitions/comp-x/board'), hasLength(1));
      expect(fake.sent('GET', 'gamification/cross-family-competitions/comp-x/board'), hasLength(1));
    });

    test('studentBoard does not fall back on a non-404 competition board error', () async {
      fake.problem('GET', 'families/fam-1/gamification/competitions/comp-x/board', 403, 'forbidden');
      final r = await repo.studentBoard(studentUser, family: true, period: Period.month, competitionId: 'comp-x');
      expect(r.failureOrNull, isA<UnauthorizedFailure>());
      expect(fake.sent('GET', 'gamification/cross-family-competitions/comp-x/board'), isEmpty);
    });

    test('achievementsOf maps earned achievements and falls back for missing icons', () async {
      fake.json('GET', 'families/fam-1/gamification/students/stu-9/achievements', [
        {'id': 'ach-1', 'titleAr': 'نجم', 'titleEn': 'Star', 'icon': 'star', 'earnedAt': '2026-12-18T12:00:00Z'},
        {'id': 'ach-2', 'titleAr': 'بطل', 'titleEn': '', 'icon': '', 'earnedAt': 'bad-date'},
      ]);

      final rows = (await repo.achievementsOf(staffUser, 'stu-9')).valueOrNull!;

      expect(rows, hasLength(2));
      expect(rows.first.$1.id, 'ach-1');
      expect(rows.first.$1.studentId, 'stu-9');
      expect(rows.first.$1.familyId, 'fam-1');
      expect(rows.first.$1.achievementId, 'ach-1');
      expect(rows.first.$1.at, DateTime.utc(2026, 12, 18, 12));
      expect(rows.first.$2.nameEn, 'Star');
      expect(rows.first.$2.icon, 'star');
      expect(rows.last.$2.icon, 'emoji_events');
      expect(rows.last.$1.at, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
    });
  });

  group('manager configuration and scope', () {
    test('config reads categories and every setting', () async {
      fake.json('GET', 'families/fam-1/gamification/categories', [
        {'id': 'cat-1', 'nameAr': 'حفظ', 'nameEn': 'Memory', 'icon': 'book'},
        {'id': 'cat-2', 'nameAr': 'خدمة', 'nameEn': 'Service'},
      ]);
      fake.json('GET', 'families/fam-1/gamification/config', {
        'enabled': false,
        'weekStartDay': 1,
        'allowResubmit': true,
        'servantMaxPoints': 100,
        'shopMapping': true,
        'shopRatio': 2,
        'reminderHours': 12,
      });

      final config = (await repo.config(staffUser, 'fam-1')).valueOrNull!;

      expect(config.familyId, 'fam-1');
      expect(config.enabled, isFalse);
      expect(config.weekStartDay, DateTime.monday);
      expect(config.allowResubmit, isTrue);
      expect(config.servantMaxPoints, 100);
      expect(config.shopMapping, isTrue);
      expect(config.shopRatio, 2);
      expect(config.reminderHours, 12);
      expect(config.categories.map((c) => c.id), ['cat-1', 'cat-2']);
      expect(config.categories.first.icon, 'book');
      expect(config.categories.last.icon, 'star');
    });

    test('config falls back to documented defaults when keys are missing', () async {
      fake.json('GET', 'families/fam-1/gamification/categories', []);
      fake.json('GET', 'families/fam-1/gamification/config', {});

      final config = (await repo.config(staffUser, 'fam-1')).valueOrNull!;

      expect(config.familyId, 'fam-1');
      expect(config.enabled, isTrue);
      expect(config.weekStartDay, DateTime.saturday);
      expect(config.allowResubmit, isFalse);
      expect(config.servantMaxPoints, 0);
      expect(config.shopMapping, isFalse);
      expect(config.shopRatio, 1);
      expect(config.reminderHours, 24);
      expect(config.categories, isEmpty);
    });

    test('saveConfig PUTs every setting and notifies changes', () async {
      fake.noContent('PUT', 'families/fam-1/gamification/config');
      var changes = 0;
      void onChange() => changes++;
      repo.changes.addListener(onChange);
      addTearDown(() => repo.changes.removeListener(onChange));

      final result = await repo.saveConfig(
        staffUser,
        const FamilyGamiConfig(
          familyId: 'fam-1',
          enabled: false,
          weekStartDay: DateTime.friday,
          allowResubmit: true,
          servantMaxPoints: 50,
          shopMapping: true,
          shopRatio: 3,
          reminderHours: 6,
        ),
      );

      expect(result.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/gamification/config')), {
        'enabled': false,
        'weekStartDay': DateTime.friday,
        'allowResubmit': true,
        'servantMaxPoints': 50,
        'shopMapping': true,
        'shopRatio': 3,
        'reminderHours': 6,
      });
      expect(changes, 1);
    });

    test('scope lists stages and groups and derives wholeFamily from the role', () async {
      fake.json('GET', 'families/fam-1/stages', [
        {'id': 'st-1', 'name': 'Preparatory'},
      ]);
      fake.json('GET', 'families/fam-1/groups', _page([
        {'id': 'g1', 'name': 'Grade 7', 'stageId': 'st-1', 'studentCount': 12},
        {'id': 'g2', 'name': 'Grade 8', 'stageId': 'st-2'},
      ], hasNext: true));
      fake.json('GET', 'families/fam-1/groups', _page([
        {'id': 'g3', 'name': 'Grade 9', 'stageId': 'st-1', 'studentCount': 4},
      ]));

      final secretary = (await repo.scope(staffUser, 'fam-1')).valueOrNull!;
      expect(secretary.wholeFamily, isTrue);
      expect(secretary.groups.map((g) => g.id), ['g1', 'g2', 'g3']);
      expect(secretary.allGroups.map((g) => g.id), ['g1', 'g2', 'g3']);
      final g1 = secretary.groups.first;
      expect(g1.name, 'Grade 7');
      expect(g1.stageId, 'st-1');
      expect(g1.stageName, 'Preparatory');
      expect(g1.studentCount, 12);
      expect(secretary.groups[1].stageName, '');
      expect(secretary.groups[1].studentCount, 0);

      final admin = (await repo.scope(adminUser, 'fam-1')).valueOrNull!;
      expect(admin.wholeFamily, isTrue);

      final servant = (await repo.scope(_servant, 'fam-1')).valueOrNull!;
      expect(servant.wholeFamily, isFalse);
    });

    test('config and scope map server failures', () async {
      fake.problem('GET', 'families/fam-1/gamification/categories', 403, 'forbidden');
      expect((await repo.config(staffUser, 'fam-1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('PUT', 'families/fam-1/gamification/config', 400, 'validation_failed', errors: {
        'servantMaxPoints': ['Must be positive'],
      });
      expect((await repo.saveConfig(staffUser, const FamilyGamiConfig(familyId: 'fam-1'))).failureOrNull, const ValidationFailure('Must be positive'));
    });
  });

  group('manager competitions', () {
    test('competitions merges family and cross-family rows', () async {
      fake.json('GET', 'families/fam-1/gamification/competitions', _page([_compJson('comp-1')]));
      fake.json('GET', 'gamification/cross-family-competitions', _page([
        _compJson('comp-x', familyId: 'fam-2', scope: 'crossFamily', familyIds: ['fam-1', 'fam-2']),
      ]));

      final comps = (await repo.competitions(staffUser, 'fam-1')).valueOrNull!;

      expect(comps.map((c) => c.id), ['comp-1', 'comp-x']);
      expect(comps.last.scope, CompScope.crossFamily);
    });

    test('saveCompetition creates a family competition with fallbacks and extra payload', () async {
      fake.json('POST', 'families/fam-1/gamification/competitions', _compJson('comp-new'));
      var changes = 0;
      void onChange() => changes++;
      repo.changes.addListener(onChange);
      addTearDown(() => repo.changes.removeListener(onChange));

      final draft = Competition(
        id: '',
        familyId: 'fam-1',
        titleAr: '',
        titleEn: 'Memory Cup EN',
        descAr: '',
        descEn: 'Desc EN',
        cover: '/cup.png',
        scope: CompScope.family,
        stageIds: const ['st-1'],
        managerIds: const ['m-1'],
        start: DateTime.utc(2026, 12, 1),
        end: DateTime.utc(2026, 12, 31),
        scoring: Scoring.all,
        autoEnroll: false,
        showLeaderboard: false,
        prizePoints: const [100, 50],
        achievementId: 'ach-1',
        milestones: const [10, 20],
        createdAt: DateTime.utc(2026, 11, 1),
      );

      final saved = (await repo.saveCompetition(staffUser, draft)).valueOrNull!;

      expect(saved.id, 'comp-new');
      final body = FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/competitions'));
      expect(body['title'], 'Memory Cup EN');
      expect(body['description'], 'Desc EN');
      expect(body['startsAt'], '2026-12-01T00:00:00.000Z');
      expect(body['endsAt'], '2026-12-31T00:00:00.000Z');
      expect(body['scope'], 'family');
      expect(body.containsKey('familyIds'), isFalse);
      expect(body.containsKey('groupId'), isTrue);
      expect(body['groupId'], isNull);
      expect(body.containsKey('groupIds'), isFalse);
      expect(body['winnerPoints'], 100);
      final extra = body['extra'] as Map;
      expect(extra['titleEn'], 'Memory Cup EN');
      expect(extra['descEn'], 'Desc EN');
      expect(extra['cover'], '/cup.png');
      expect(extra['stageIds'], ['st-1']);
      expect(extra['managerIds'], ['m-1']);
      expect(extra['scoring'], 'all');
      expect(extra['autoEnroll'], false);
      expect(extra['showLeaderboard'], false);
      expect(extra['prizePoints'], [100, 50]);
      expect(extra['achievementId'], 'ach-1');
      expect(extra['milestones'], [10, 20]);
      expect(changes, 1);
    });

    test('saveCompetition picks group, groups and update routes from the scope and groups', () async {
      fake.json('PUT', 'families/fam-1/gamification/competitions/comp-1', _compJson('comp-1', scope: 'group', groupIds: ['g1']));
      fake.json('PUT', 'families/fam-1/gamification/competitions/comp-1', _compJson('comp-1', scope: 'groups', groupIds: ['g1', 'g2']));

      Competition base({required List<String> groupIds}) => Competition(
        id: 'comp-1',
        familyId: 'fam-1',
        titleAr: 'كأس',
        titleEn: 'Cup',
        start: DateTime.utc(2026, 12, 1),
        end: DateTime.utc(2026, 12, 31),
        scope: CompScope.family,
        groupIds: groupIds,
        createdAt: DateTime.utc(2026, 11, 1),
      );

      final single = (await repo.saveCompetition(staffUser, base(groupIds: const ['g1']))).valueOrNull!;
      expect(single.scope, CompScope.group);
      final singleBody = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/gamification/competitions/comp-1'));
      expect(singleBody['title'], 'كأس');
      expect(singleBody['description'], '');
      expect(singleBody['scope'], 'group');
      expect(singleBody['groupId'], 'g1');
      expect(singleBody.containsKey('groupIds'), isFalse);
      expect(singleBody['winnerPoints'], 0);

      final multi = (await repo.saveCompetition(staffUser, base(groupIds: const ['g1', 'g2']))).valueOrNull!;
      expect(multi.scope, CompScope.groups);
      final multiBody = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/gamification/competitions/comp-1'));
      expect(multiBody['scope'], 'groups');
      expect(multiBody['groupId'], isNull);
      expect(multiBody['groupIds'], ['g1', 'g2']);
    });

    test('saveCompetition stores cross-family competitions through the global routes and remembers them', () async {
      fake.json('POST', 'gamification/cross-family-competitions', _compJson('cross-1', familyId: 'fam-2', scope: 'crossFamily', familyIds: ['fam-1', 'fam-2']));
      fake.noContent('POST', 'gamification/cross-family-competitions/cross-1/cancel');
      fake.noContent('DELETE', 'gamification/cross-family-competitions/cross-1');
      fake.json('POST', 'gamification/cross-family-competitions/cross-1/publish-results', {'awarded': 4});

      final cross = Competition(
        id: '',
        familyId: 'fam-1',
        titleAr: 'Cross Cup',
        scope: CompScope.crossFamily,
        familyIds: const ['fam-1', 'fam-2'],
        start: DateTime.utc(2026, 12, 1),
        end: DateTime.utc(2026, 12, 31),
        createdAt: DateTime.utc(2026, 11, 1),
      );
      final saved = (await repo.saveCompetition(adminUser, cross)).valueOrNull!;

      expect(saved.id, 'cross-1');
      expect(saved.scope, CompScope.crossFamily);
      final body = FakeApi.bodyOf(fake.last('POST', 'gamification/cross-family-competitions'));
      expect(body['scope'], 'crossFamily');
      expect(body['familyIds'], ['fam-1', 'fam-2']);
      expect(body.containsKey('groupId'), isFalse);
      expect(body.containsKey('groupIds'), isFalse);
      final extra = body['extra'] as Map;
      expect(extra['stageIds'], isEmpty);
      expect(extra.containsKey('achievementId'), isFalse);

      // Admin (no family) actions on the remembered cross competition go straight to the global route.
      expect((await repo.setCompetitionStatus(adminUser, 'cross-1', GStatus.cancelled)).isOk, isTrue);
      expect(fake.sent('POST', 'gamification/cross-family-competitions/cross-1/cancel'), hasLength(1));
      expect((await repo.deleteCompetition(adminUser, 'cross-1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'gamification/cross-family-competitions/cross-1'), hasLength(1));
      final awarded = (await repo.publishResults(adminUser, 'cross-1')).valueOrNull!;
      expect(awarded, 4);
      expect(fake.sent('POST', 'gamification/cross-family-competitions/cross-1/publish-results'), hasLength(1));
    });

    test('saveCompetition updates an existing cross competition with PUT and maps failures', () async {
      fake.json('PUT', 'gamification/cross-family-competitions/cross-1', _compJson('cross-1', familyId: 'fam-2', scope: 'crossFamily', familyIds: ['fam-1', 'fam-2']));
      final existing = Competition(
        id: 'cross-1',
        familyId: '',
        titleAr: 'Cross Cup',
        familyIds: const ['fam-1', 'fam-2'],
        start: DateTime.utc(2026, 12, 1),
        end: DateTime.utc(2026, 12, 31),
        createdAt: DateTime.utc(2026, 11, 1),
      );

      final saved = (await repo.saveCompetition(adminUser, existing)).valueOrNull!;
      expect(saved.id, 'cross-1');
      expect(fake.sent('PUT', 'gamification/cross-family-competitions/cross-1'), hasLength(1));

      fake.problem('POST', 'families/fam-1/gamification/competitions', 400, 'validation_failed', errors: {'endsAt': ['Must be after start']});
      final invalid = Competition(
        id: '',
        familyId: 'fam-1',
        titleAr: 'Bad',
        start: DateTime.utc(2026, 12, 1),
        end: DateTime.utc(2026, 12, 1),
        createdAt: DateTime.utc(2026, 11, 1),
      );
      expect((await repo.saveCompetition(staffUser, invalid)).failureOrNull, const ValidationFailure('Must be after start'));
    });

    test('setCompetitionStatus maps every status to its operation on the family route', () async {
      for (final op in ['publish', 'end', 'cancel', 'pause', 'archive', 'draft']) {
        fake.noContent('POST', 'families/fam-1/gamification/competitions/comp-1/$op');
      }

      final expected = {
        GStatus.active: 'publish',
        GStatus.scheduled: 'publish',
        GStatus.completed: 'end',
        GStatus.expired: 'end',
        GStatus.cancelled: 'cancel',
        GStatus.paused: 'pause',
        GStatus.archived: 'archive',
        GStatus.draft: 'draft',
      };
      for (final entry in expected.entries) {
        final r = await repo.setCompetitionStatus(staffUser, 'comp-1', entry.key);
        expect(r.isOk, isTrue, reason: '${entry.key}');
        expect(fake.last('POST', 'families/fam-1/gamification/competitions/comp-1/${entry.value}').path,
            'families/fam-1/gamification/competitions/comp-1/${entry.value}');
      }
      expect(fake.sent('POST', 'families/fam-1/gamification/competitions/comp-1/publish'), hasLength(2));
      expect(fake.sent('POST', 'families/fam-1/gamification/competitions/comp-1/end'), hasLength(2));
    });

    test('competition actions fall back to the global route only on 404', () async {
      fake.problem('POST', 'families/fam-1/gamification/competitions/cross-9/pause', 404, 'not_found');
      fake.noContent('POST', 'gamification/cross-family-competitions/cross-9/pause');

      expect((await repo.setCompetitionStatus(staffUser, 'cross-9', GStatus.paused)).isOk, isTrue);
      expect(fake.sent('POST', 'gamification/cross-family-competitions/cross-9/pause'), hasLength(1));

      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/gamification/competitions/cross-9/archive', 403, 'forbidden');
      expect((await repo.setCompetitionStatus(staffUser, 'cross-9', GStatus.archived)).failureOrNull, isA<UnauthorizedFailure>());
      expect(fake.sent('POST', 'gamification/cross-family-competitions/cross-9/archive'), isEmpty);
    });

    test('deleteCompetition falls back to the global route on 404 and surfaces other errors', () async {
      fake.problem('DELETE', 'families/fam-1/gamification/competitions/cross-9', 404, 'not_found');
      fake.noContent('DELETE', 'gamification/cross-family-competitions/cross-9');

      expect((await repo.deleteCompetition(staffUser, 'cross-9')).isOk, isTrue);
      expect(fake.sent('DELETE', 'gamification/cross-family-competitions/cross-9'), hasLength(1));

      fake.routes.clear();
      fake.problem('DELETE', 'families/fam-1/gamification/competitions/comp-1', 409, 'competition_closed');
      expect((await repo.deleteCompetition(staffUser, 'comp-1')).failureOrNull, const ValidationFailure('gami.err.closed'));
    });

    test('publishResults returns the awarded count and falls back on 404', () async {
      fake.json('POST', 'families/fam-1/gamification/competitions/comp-1/publish-results', {'awarded': 7});
      expect((await repo.publishResults(staffUser, 'comp-1')).valueOrNull, 7);

      fake.problem('POST', 'families/fam-1/gamification/competitions/cross-9/publish-results', 404, 'not_found');
      fake.json('POST', 'gamification/cross-family-competitions/cross-9/publish-results', {'awarded': 2});
      expect((await repo.publishResults(staffUser, 'cross-9')).valueOrNull, 2);

      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/gamification/competitions/comp-1/publish-results', 409, 'results_published');
      expect((await repo.publishResults(staffUser, 'comp-1')).failureOrNull, const ValidationFailure('gami.err.alreadyPublished'));
      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/gamification/competitions/comp-1/publish-results', 409, 'competition_not_ended');
      expect((await repo.publishResults(staffUser, 'comp-1')).failureOrNull, const ValidationFailure('gami.err.notFinished'));
    });
  });

  group('manager challenges, submissions and achievements', () {
    test('challenges walks pages and maps full and minimal rows', () async {
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([_chalJson('ch-1')], hasNext: true));
      fake.json('GET', 'families/fam-1/gamification/challenges', _page([
        {
          'id': 'ch-min',
          'familyId': 'fam-1',
          'title': 'Minimal',
          'startsAt': '2026-12-01T00:00:00Z',
          'endsAt': '2026-12-02T00:00:00Z',
          'points': 5,
        },
        _chalJson('ch-no-review', extra: {
          ..._chalJson('x')['extra'] as Map<String, Object?>,
          'evidence': 'weird',
        })
          ..['requiresReview'] = false
          ..['extra'] = {
            ..._chalJson('x')['extra'] as Map<String, Object?>,
            'evidence': 'weird',
            'allowResubmit': false,
          },
      ]));

      final list = (await repo.challenges(staffUser, 'fam-1')).valueOrNull!;

      expect(list.map((c) => c.id), ['ch-1', 'ch-min', 'ch-no-review']);
      final full = list.first;
      expect(full.familyId, 'fam-1');
      expect(full.titleAr, 'Read Psalm 23');
      expect(full.titleEn, 'Psalm 23');
      expect(full.descAr, 'Challenge description');
      expect(full.descEn, 'Challenge description EN');
      expect(full.cover, '/chal.png');
      expect(full.categoryId, 'cat-1');
      expect(full.groupIds, ['g1']);
      expect(full.studentIds, isEmpty);
      expect(full.competitionId, 'comp-1');
      expect(full.start, DateTime.utc(2026, 12, 10));
      expect(full.end, DateTime.utc(2026, 12, 20));
      expect(full.requirementsEn, 'Read daily');
      expect(full.evidence, EvidenceKind.image);
      expect(full.points, 30);
      expect(full.shopPoints, 5);
      expect(full.achievementId, 'ach-1');
      expect(full.maxParticipants, 20);
      expect(full.approvalRequired, isTrue);
      expect(full.allowResubmit, isTrue);
      expect(full.status, GStatus.active);
      expect(full.createdAt, DateTime.utc(2026, 12, 10));

      final minimal = list[1];
      expect(minimal.titleEn, '');
      expect(minimal.categoryId, '');
      expect(minimal.groupIds, isEmpty);
      expect(minimal.evidence, EvidenceKind.text);
      expect(minimal.approvalRequired, isTrue);
      expect(minimal.allowResubmit, isTrue);
      expect(minimal.status, GStatus.draft);
      expect(minimal.shopPoints, 0);
      expect(minimal.maxParticipants, 0);

      final noReview = list[2];
      expect(noReview.approvalRequired, isFalse);
      expect(noReview.allowResubmit, isFalse);
      expect(noReview.evidence, EvidenceKind.text);
      expect(fake.sent('GET', 'families/fam-1/gamification/challenges').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('saveChallenge posts and puts the mapped body for creation and edits', () async {
      fake.json('POST', 'families/fam-1/gamification/challenges', _chalJson('ch-new'));
      fake.json('PUT', 'families/fam-1/gamification/challenges/ch-1', _chalJson('ch-1', title: 'Edited'));
      var changes = 0;
      void onChange() => changes++;
      repo.changes.addListener(onChange);
      addTearDown(() => repo.changes.removeListener(onChange));

      final draft = Challenge(
        id: '',
        familyId: 'fam-1',
        titleAr: '',
        titleEn: 'Psalm 23',
        descAr: '',
        descEn: 'Read it',
        cover: '/chal.png',
        categoryId: 'cat-1',
        groupIds: const ['g1'],
        competitionId: 'comp-1',
        start: DateTime.utc(2026, 12, 10),
        end: DateTime.utc(2026, 12, 20),
        requirementsAr: '',
        requirementsEn: 'Read daily',
        evidence: EvidenceKind.both,
        points: 30,
        shopPoints: 5,
        achievementId: 'ach-1',
        maxParticipants: 20,
        approvalRequired: false,
        allowResubmit: false,
        createdAt: DateTime.utc(2026, 12, 1),
      );

      final saved = (await repo.saveChallenge(staffUser, draft)).valueOrNull!;
      expect(saved.id, 'ch-new');
      final post = FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/challenges'));
      expect(post['title'], 'Psalm 23');
      expect(post['description'], 'Read it');
      expect(post['points'], 30);
      expect(post['startsAt'], '2026-12-10T00:00:00.000Z');
      expect(post['endsAt'], '2026-12-20T00:00:00.000Z');
      expect(post['requiresReview'], false);
      expect(post['groupId'], 'g1');
      expect(post.containsKey('groupIds'), isFalse);
      expect(post.containsKey('studentIds'), isFalse);
      expect(post['categoryId'], 'cat-1');
      expect(post['competitionId'], 'comp-1');
      final extra = post['extra'] as Map;
      expect(extra['titleEn'], 'Psalm 23');
      expect(extra['descEn'], 'Read it');
      expect(extra['cover'], '/chal.png');
      expect(extra['requirementsEn'], 'Read daily');
      expect(extra['evidence'], 'both');
      expect(extra['shopPoints'], 5);
      expect(extra['achievementId'], 'ach-1');
      expect(extra['maxParticipants'], 20);
      expect(extra['allowResubmit'], false);

      Challenge edit({required List<String> groupIds, required List<String> studentIds}) => Challenge(
        id: 'ch-1',
        familyId: 'fam-1',
        titleAr: 'Edited',
        start: DateTime.utc(2026, 12, 10),
        end: DateTime.utc(2026, 12, 20),
        groupIds: groupIds,
        studentIds: studentIds,
        categoryId: '',
        createdAt: DateTime.utc(2026, 12, 1),
      );

      final first = (await repo.saveChallenge(staffUser, edit(groupIds: const ['g1', 'g2'], studentIds: const ['s1']))).valueOrNull!;
      expect(first.titleAr, 'Edited');
      var put = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/gamification/challenges/ch-1'));
      expect(put['groupId'], isNull);
      expect(put['groupIds'], ['g1', 'g2']);
      expect(put['studentIds'], ['s1']);
      expect(put['categoryId'], isNull);
      expect(put['competitionId'], isNull);
      expect((put['extra'] as Map)['titleEn'], '');
      expect((put['extra'] as Map)['evidence'], 'text');

      await repo.saveChallenge(staffUser, edit(groupIds: const ['g1'], studentIds: const ['s1']));
      put = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/gamification/challenges/ch-1'));
      expect(put['groupId'], isNull);
      expect(put['groupIds'], ['g1']);
      expect(put['studentIds'], ['s1']);
      expect(changes, 3);
    });

    test('setChallengeStatus maps every status and deleteChallenge removes it', () async {
      for (final op in ['publish', 'end', 'cancel', 'pause', 'archive', 'draft']) {
        fake.noContent('POST', 'families/fam-1/gamification/challenges/ch-1/$op');
      }
      fake.noContent('DELETE', 'families/fam-1/gamification/challenges/ch-1');

      final expected = {
        GStatus.active: 'publish',
        GStatus.scheduled: 'publish',
        GStatus.completed: 'end',
        GStatus.expired: 'end',
        GStatus.cancelled: 'cancel',
        GStatus.paused: 'pause',
        GStatus.archived: 'archive',
        GStatus.draft: 'draft',
      };
      for (final entry in expected.entries) {
        expect((await repo.setChallengeStatus(staffUser, 'ch-1', entry.key)).isOk, isTrue, reason: '${entry.key}');
        expect(fake.sent('POST', 'families/fam-1/gamification/challenges/ch-1/${entry.value}'), isNotEmpty);
      }
      expect(fake.sent('POST', 'families/fam-1/gamification/challenges/ch-1/publish'), hasLength(2));
      expect(fake.sent('POST', 'families/fam-1/gamification/challenges/ch-1/end'), hasLength(2));

      expect((await repo.deleteChallenge(staffUser, 'ch-1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/gamification/challenges/ch-1'), hasLength(1));

      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/gamification/challenges/ch-1/draft', 409, 'not_active');
      expect((await repo.setChallengeStatus(staffUser, 'ch-1', GStatus.draft)).failureOrNull, const ValidationFailure('gami.err.closed'));
    });

    test('submissions walks pages and maps every status, note and evidence', () async {
      fake.json('GET', 'families/fam-1/gamification/submissions', _page([
        {
          'id': 'sub-1',
          'challengeId': 'ch-1',
          'challengeTitle': 'Psalm 23',
          'studentId': 's1',
          'studentName': 'Mina',
          'text': 'Done',
          'mediaUrl': '/proof.png',
          'status': 'approved',
          'createdAt': '2026-12-18T10:00:00Z',
          'points': 30,
        },
        {
          'id': 'sub-2',
          'challengeId': 'ch-1',
          'challengeTitle': 'Psalm 23',
          'studentId': 's2',
          'studentName': 'John',
          'text': null,
          'mediaUrl': '',
          'status': 'pending',
          'createdAt': '2026-12-18T11:00:00Z',
        },
      ], hasNext: true));
      fake.json('GET', 'families/fam-1/gamification/submissions', _page([
        {'id': 'sub-3', 'challengeId': 'ch-2', 'challengeTitle': 'Fast', 'studentId': 's3', 'studentName': 'Mark', 'status': 'rejected', 'createdAt': '2026-12-18T12:00:00Z'},
        {'id': 'sub-4', 'challengeId': 'ch-2', 'challengeTitle': 'Fast', 'studentId': 's4', 'studentName': 'Luke', 'status': 'cancelled', 'createdAt': '2026-12-18T13:00:00Z'},
        {'id': 'sub-5', 'challengeId': 'ch-2', 'challengeTitle': 'Fast', 'studentId': 's5', 'studentName': 'Peter', 'status': 'something', 'createdAt': '2026-12-18T14:00:00Z'},
      ]));

      final list = (await repo.submissions(staffUser, 'fam-1')).valueOrNull!;

      expect(list.map((s) => s.submission.id), ['sub-1', 'sub-2', 'sub-3', 'sub-4', 'sub-5']);
      expect(list.map((s) => s.submission.status), [
        SubStatus.approved,
        SubStatus.submitted,
        SubStatus.rejected,
        SubStatus.cancelled,
        SubStatus.submitted,
      ]);
      final first = list.first;
      expect(first.submission.familyId, 'fam-1');
      expect(first.submission.challengeId, 'ch-1');
      expect(first.submission.studentId, 's1');
      expect(first.submission.note, 'Done');
      expect(first.submission.evidence, ['/proof.png']);
      expect(first.submission.submittedAt, DateTime.utc(2026, 12, 18, 10));
      expect(first.challenge.id, 'ch-1');
      expect(first.challenge.familyId, 'fam-1');
      expect(first.challenge.titleAr, 'Psalm 23');
      expect(first.challenge.points, 30);
      expect(first.student.id, 's1');
      expect(first.student.name, 'Mina');
      expect(first.reviewerName, '');
      expect(list[1].submission.note, '');
      expect(list[1].submission.evidence, isEmpty);
      expect(list[2].challenge.points, 0);
      expect(list[2].submission.evidence, isEmpty);
      expect(fake.sent('GET', 'families/fam-1/gamification/submissions').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('review posts approve with optional note and maps already_reviewed', () async {
      fake.noContent('POST', 'families/fam-1/gamification/submissions/sub-1/review');
      var changes = 0;
      void onChange() => changes++;
      repo.changes.addListener(onChange);
      addTearDown(() => repo.changes.removeListener(onChange));

      expect((await repo.review(staffUser, 'sub-1', approve: true)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/submissions/sub-1/review')), {'approve': true});

      expect((await repo.review(staffUser, 'sub-1', approve: false, reason: 'Not enough proof')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/submissions/sub-1/review')), {
        'approve': false,
        'note': 'Not enough proof',
      });
      expect(changes, 2);

      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/gamification/submissions/sub-1/review', 409, 'already_reviewed');
      expect((await repo.review(staffUser, 'sub-1', approve: true)).failureOrNull, const ValidationFailure('gami.err.alreadyReviewed'));
      expect(changes, 2);
    });

    test('achievement definitions, save, grant and counts map their endpoints', () async {
      fake.json('GET', 'families/fam-1/gamification/achievements', [
        {'id': 'ach-1', 'titleAr': 'نجم', 'titleEn': 'Star', 'icon': 'star'},
        {'id': 'ach-2', 'titleAr': 'بطل', 'titleEn': '', 'icon': ''},
      ]);
      fake.noContent('POST', 'families/fam-1/gamification/achievements');
      fake.noContent('PUT', 'families/fam-1/gamification/achievements/ach-1');
      fake.noContent('POST', 'families/fam-1/gamification/achievements/ach-1/grant/s1');
      fake.json('GET', 'families/fam-1/gamification/achievements/counts', {'ach-1': 3, 'ach-2': 0});

      final defs = (await repo.achievementDefs(staffUser, 'fam-1')).valueOrNull!;
      expect(defs.map((a) => a.id), ['ach-1', 'ach-2']);
      expect(defs.first.familyId, 'fam-1');
      expect(defs.first.nameEn, 'Star');
      expect(defs.first.icon, 'star');
      expect(defs.last.icon, 'emoji_events');

      const created = Achievement(id: '', familyId: 'fam-1', nameAr: 'بطل', icon: 'military_tech');
      expect((await repo.saveAchievement(staffUser, created)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/achievements')), {
        'titleAr': 'بطل',
        'titleEn': 'بطل',
        'icon': 'military_tech',
        'pointsThreshold': 0,
      });

      const existing = Achievement(id: 'ach-1', familyId: 'fam-1', nameAr: 'نجم', nameEn: 'Star', icon: 'star');
      expect((await repo.saveAchievement(staffUser, existing)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/gamification/achievements/ach-1')), {
        'titleAr': 'نجم',
        'titleEn': 'Star',
        'icon': 'star',
      });

      expect((await repo.grantAchievement(staffUser, 'fam-1', 's1', 'ach-1')).isOk, isTrue);
      expect(fake.sent('POST', 'families/fam-1/gamification/achievements/ach-1/grant/s1'), hasLength(1));

      final counts = (await repo.achievementCounts(staffUser, 'fam-1')).valueOrNull!;
      expect(counts, {'ach-1': 3, 'ach-2': 0});
    });
  });

  group('manager boards, points, stats and audit', () {
    test('board routes by group, competition, or family and maps rows', () async {
      fake.json('GET', 'families/fam-1/gamification/leaderboard', _boardJson(meId: staffUser.id));
      fake.json('GET', 'families/fam-1/gamification/competitions/comp-1/board', {'rows': _boardJson()['rows'], 'me': null});
      fake.json('GET', 'gamification/leaderboard', {'rows': _boardJson()['rows']});

      final grouped = (await repo.board(staffUser, 'fam-1', groupId: 'g1', period: Period.week)).valueOrNull!;
      expect(grouped.rows, hasLength(2));
      expect(grouped.me, isNotNull);
      expect(grouped.me!.isMe, isTrue);
      expect(fake.last('GET', 'families/fam-1/gamification/leaderboard').queryParameters, {
        'period': 'week',
        'limit': 50,
        'groupId': 'g1',
      });

      final comp = (await repo.board(staffUser, 'fam-1', period: Period.month, competitionId: 'comp-1')).valueOrNull!;
      expect(comp.rows, hasLength(2));
      expect(comp.me, isNull);
      expect(fake.last('GET', 'families/fam-1/gamification/competitions/comp-1/board').queryParameters, {'limit': 50});

      final global = (await repo.globalBoard(staffUser, period: Period.all)).valueOrNull!;
      expect(global.rows.map((r) => r.person.id), ['s1', 's2']);
      expect(global.me, isNull);
      expect(global.rows.every((r) => !r.isMe), isTrue);
      expect(fake.last('GET', 'gamification/leaderboard').queryParameters, {'period': 'all', 'limit': 50});
    });

    test('students lists people with their group name from the class', () async {
      fake.json('GET', 'students', _page([
        {'id': 's1', 'name': 'Mina', 'avatar': '/a.png', 'className': 'Grade 7 A'},
        {'id': 's2', 'name': 'John'},
      ]));

      final people = (await repo.students(staffUser, 'fam-1')).valueOrNull!;

      expect(people.map((p) => p.id), ['s1', 's2']);
      expect(people.first.name, 'Mina');
      expect(people.first.avatar, '/a.png');
      expect(people.first.groupName, 'Grade 7 A');
      expect(people.last.avatar, isNull);
      expect(people.last.groupName, '');
      expect(fake.last('GET', 'students').queryParameters, {'familyId': 'fam-1', 'page': 1, 'pageSize': 100});
    });

    test('distribute validates a positive amount, then posts and maps the transaction', () async {
      final zero = await repo.distribute(staffUser, 'fam-1', 's1', 0, 'Prize');
      final negative = await repo.distribute(staffUser, 'fam-1', 's1', -5, 'Prize');
      expect(zero.failureOrNull, const ValidationFailure('gami.v.amount'));
      expect(negative.failureOrNull, const ValidationFailure('gami.v.amount'));
      expect(fake.requests, isEmpty);

      fake.json('POST', 'families/fam-1/gamification/points', {
        'id': 'pt-1',
        'studentId': 's1',
        'amount': 20,
        'reason': 'Memory verse',
        'sourceType': 'challenge',
        'createdAt': '2026-12-19T09:00:00Z',
      });
      var changes = 0;
      void onChange() => changes++;
      repo.changes.addListener(onChange);
      addTearDown(() => repo.changes.removeListener(onChange));

      final tx = (await repo.distribute(staffUser, 'fam-1', 's1', 20, 'Memory verse')).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/points')), {
        'studentId': 's1',
        'amount': 20,
        'reason': 'Memory verse',
      });
      expect(tx.id, 'pt-1');
      expect(tx.familyId, 'fam-1');
      expect(tx.studentId, 's1');
      expect(tx.amount, 20);
      expect(tx.reason, 'Memory verse');
      expect(tx.kind, PointsKind.manual, reason: 'distribution is always a manual award');
      expect(tx.issuerId, staffUser.id);
      expect(tx.at, DateTime.utc(2026, 12, 19, 9));
      expect(changes, 1);
    });

    test('adjust accepts negative amounts but rejects zero', () async {
      expect((await repo.adjust(staffUser, 'fam-1', 's1', 0, 'Fix')).failureOrNull, const ValidationFailure('gami.v.amount'));
      expect(fake.requests, isEmpty);

      fake.json('POST', 'families/fam-1/gamification/points', {
        'id': 'pt-2',
        'studentId': 's1',
        'amount': -5,
        'reason': 'Correction',
        'createdAt': '2026-12-19T09:00:00Z',
      });

      final tx = (await repo.adjust(staffUser, 'fam-1', 's1', -5, 'Correction')).valueOrNull!;

      expect(tx.amount, -5);
      expect(tx.kind, PointsKind.manual);
      expect(tx.reason, 'Correction');
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/points'))['amount'], -5);
    });

    test('reverse needs an actor family, posts the reason and maps the source type', () async {
      expect((await repo.reverse(adminUser, 'pt-1', 'Mistake')).failureOrNull, const ValidationFailure('gami.v.family'));
      expect(fake.requests, isEmpty);

      fake.json('POST', 'families/fam-1/gamification/points/pt-1/reverse', {
        'id': 'pt-3',
        'studentId': 's1',
        'amount': -20,
        'reason': 'Mistake',
        'sourceType': 'reversal',
        'createdAt': '2026-12-19T10:00:00Z',
      });

      final tx = (await repo.reverse(staffUser, 'pt-1', 'Mistake')).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/points/pt-1/reverse')), {'reason': 'Mistake'});
      expect(tx.id, 'pt-3');
      expect(tx.familyId, 'fam-1');
      expect(tx.amount, -20);
      expect(tx.kind, PointsKind.reversal);
      expect(tx.issuerId, staffUser.id);
      expect(tx.reason, 'Mistake');
    });

    test('ledger walks every page and maps each source type', () async {
      fake.json('GET', 'families/fam-1/gamification/points', _page([
        {'id': 't1', 'studentId': 's1', 'amount': 10, 'reason': 'Challenge', 'sourceType': 'challenge', 'createdAt': '2026-12-19T09:00:00Z'},
        {'id': 't2', 'studentId': 's1', 'amount': 20, 'reason': 'Competition', 'sourceType': 'competition', 'createdAt': '2026-12-19T09:01:00Z'},
      ], hasNext: true));
      fake.json('GET', 'families/fam-1/gamification/points', _page([
        {'id': 't3', 'studentId': 's1', 'amount': 30, 'reason': 'Achievement', 'sourceType': 'achievement', 'createdAt': '2026-12-19T09:02:00Z'},
        {'id': 't4', 'studentId': 's1', 'amount': -5, 'reason': null, 'sourceType': 'reversal', 'createdAt': '2026-12-19T09:03:00Z'},
        {'id': 't5', 'studentId': 's1', 'amount': 7, 'reason': 'Manual', 'sourceType': 'manual', 'createdAt': '2026-12-19T09:04:00Z'},
        {'id': 't6', 'studentId': 's1', 'amount': 1, 'reason': 'Other', 'sourceType': 'other', 'createdAt': '2026-12-19T09:05:00Z'},
      ]));

      final txs = (await repo.ledger(staffUser, 'fam-1')).valueOrNull!;

      expect(txs.map((t) => t.kind), [
        PointsKind.challenge,
        PointsKind.competition,
        PointsKind.achievement,
        PointsKind.reversal,
        PointsKind.manual,
        PointsKind.manual,
      ]);
      expect(txs[3].reason, '');
      expect(txs.every((t) => t.issuerId == 'system'), isTrue);
      expect(txs.every((t) => t.familyId == 'fam-1'), isTrue);
      expect(fake.sent('GET', 'families/fam-1/gamification/points').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('stats maps all counters and optional collections', () async {
      fake.json('GET', 'families/fam-1/gamification/stats', {
        'competitions': 4,
        'activeCompetitions': 2,
        'challenges': 10,
        'activeChallenges': 6,
        'participants': 25,
        'students': 50,
        'pendingReviews': 3,
        'approved': 12,
        'rejected': 2,
        'pointsAwarded': 900,
        'achievementsGranted': 8,
        'byCategory': {'cat-1': 5, 'cat-2': 2},
        'topStudents': [
          {'studentId': 's1', 'name': 'Mina', 'avatar': '/a.png', 'points': 120, 'rank': 1},
        ],
      });

      final stats = (await repo.stats(staffUser, 'fam-1')).valueOrNull!;

      expect(stats.competitions, 4);
      expect(stats.activeCompetitions, 2);
      expect(stats.challenges, 10);
      expect(stats.activeChallenges, 6);
      expect(stats.participants, 25);
      expect(stats.students, 50);
      expect(stats.pendingReviews, 3);
      expect(stats.approved, 12);
      expect(stats.rejected, 2);
      expect(stats.pointsAwarded, 900);
      expect(stats.achievementsGranted, 8);
      expect(stats.byCategory, {'cat-1': 5, 'cat-2': 2});
      expect(stats.topStudents.single.person.name, 'Mina');
      expect(stats.topStudents.single.entry.points, 120);
      expect(stats.participationRate, 0.5);

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/gamification/stats', {
        'competitions': 0,
        'activeCompetitions': 0,
        'challenges': 0,
        'activeChallenges': 0,
        'participants': 0,
        'students': 0,
        'pendingReviews': 0,
        'approved': 0,
        'rejected': 0,
        'pointsAwarded': 0,
        'achievementsGranted': 0,
      });
      final empty = (await repo.stats(staffUser, 'fam-1')).valueOrNull!;
      expect(empty.byCategory, isEmpty);
      expect(empty.topStudents, isEmpty);
      expect(empty.participationRate, 0);
    });

    test('audit walks pages and maps entries', () async {
      fake.json('GET', 'families/fam-1/gamification/audit', _page([
        {'id': 'a1', 'at': '2026-12-19T09:00:00Z', 'actorId': 'staff-1', 'action': 'challenge.publish', 'target': 'ch-1', 'detail': 'published'},
      ], hasNext: true));
      fake.json('GET', 'families/fam-1/gamification/audit', _page([
        {'id': 'a2', 'at': 'bad', 'actorId': 'staff-1', 'action': 'points.award', 'target': 'pt-1', 'detail': '10 points'},
      ]));

      final audit = (await repo.audit(staffUser, 'fam-1')).valueOrNull!;

      expect(audit.map((a) => a.id), ['a1', 'a2']);
      expect(audit.first.familyId, 'fam-1');
      expect(audit.first.actorId, 'staff-1');
      expect(audit.first.action, 'challenge.publish');
      expect(audit.first.target, 'ch-1');
      expect(audit.first.detail, 'published');
      expect(audit.first.at, DateTime.utc(2026, 12, 19, 9));
      expect(audit.last.at, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
      expect(fake.sent('GET', 'families/fam-1/gamification/audit').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('server errors map to failures across manager calls', () async {
      fake.problem('GET', 'families/fam-1/gamification/stats', 403, 'forbidden');
      expect((await repo.stats(staffUser, 'fam-1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('POST', 'families/fam-1/gamification/points', 404, 'not_found', detail: 'Student not found');
      expect((await repo.distribute(staffUser, 'fam-1', 'missing', 5, 'Prize')).failureOrNull, isA<NotFoundFailure>());

      fake.problem('POST', 'families/fam-1/gamification/achievements/ach-1/grant/s1', 500, 'server_error');
      expect((await repo.grantAchievement(staffUser, 'fam-1', 's1', 'ach-1')).failureOrNull, isA<UnexpectedFailure>());
    });
  });
}


