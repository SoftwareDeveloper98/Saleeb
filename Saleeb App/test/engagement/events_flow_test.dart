import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/engagement/data/remote_events_repository.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _event(
  String id, {
  String title = 'Event One',
  String? description = 'Description',
  String? location = 'Hall',
  String? startsAt = '2026-12-20T10:00:00Z',
  num? capacity = 10,
  num registered = 0,
  bool registeredByMe = false,
  num? attended = 0,
  bool? published = true,
  bool archived = false,
  String? image,
}) => {
  'id': id,
  'title': title,
  'description': description,
  'location': location,
  'startsAt': startsAt,
  'capacity': capacity,
  'registered': registered,
  'registeredByMe': registeredByMe,
  'attended': attended,
  'published': published,
  'archived': archived,
  'image': image,
};

Map<String, Object?> _reward(String id, {String status = 'active'}) => {
  'id': id,
  'nameAr': 'Reward AR',
  'nameEn': 'Reward EN',
  'description': 'Reward desc',
  'price': 50,
  'originalPrice': 70,
  'categoryId': 'cat-1',
  'image': '/r.png',
  'stock': 3,
  'status': status,
};

Map<String, Object?> _redemption(String id) => {
  'id': id,
  'reward': _reward('r1'),
  'code': 'ABC-123',
  'studentId': 's1',
};

void main() {
  late FakeApi fake;
  late RemoteEngagementRepository repo;
  late RemoteEventAdminRepository admin;

  setUp(() {
    fake = FakeApi();
    repo = RemoteEngagementRepository(testDio(fake), () => 'fam-1', () => 'me-1');
    admin = RemoteEventAdminRepository(testDio(fake), () => 'fam-1');
  });

  group('student events', () {
    test('events pages through rows and maps attendance placeholders', () async {
      fake.json('GET', 'families/fam-1/events', {
        'items': [
          _event('e1', registered: 3),
          _event('e2', registered: 2, registeredByMe: true, capacity: 2),
        ],
        'hasNext': true,
      });
      fake.json('GET', 'families/fam-1/events', {
        'items': [
          {'id': 'e3', 'title': 'Minimal', 'startsAt': '2026-12-21T10:00:00Z'},
        ],
        'hasNext': false,
      });

      final rows = (await repo.events()).valueOrNull!;
      expect(rows.map((e) => e.id), ['e1', 'e2', 'e3']);

      final e1 = rows[0];
      expect(e1.type, 'event');
      expect(e1.title, 'Event One');
      expect(e1.description, 'Description');
      expect(e1.location, 'Hall');
      expect(e1.startsAt, DateTime.utc(2026, 12, 20, 10));
      expect(e1.capacity, 10);
      expect(e1.attendeeIds, ['#0', '#1', '#2']);
      expect(e1.allDay, isFalse);
      expect(e1.isGoing('me-1'), isFalse);
      expect(e1.isFull, isFalse);

      final e2 = rows[1];
      expect(e2.attendeeIds, ['me-1', '#1']);
      expect(e2.isGoing('me-1'), isTrue);
      expect(e2.isFull, isTrue);

      final e3 = rows[2];
      expect(e3.description, '');
      expect(e3.location, '');
      expect(e3.capacity, 0);
      expect(e3.attendeeIds, isEmpty);
      expect(e3.isFull, isFalse);

      expect(fake.sent('GET', 'families/fam-1/events').map((r) => r.queryParameters['page']), [1, 2]);
      expect(fake.sent('GET', 'families/fam-1/events').every((r) => r.queryParameters['pageSize'] == 100), isTrue);
    });

    test('attendee list handles a registered viewer without an id and a not-registered viewer', () async {
      fake.json('GET', 'families/fam-1/events', {
        'items': [_event('e1', registered: 2, registeredByMe: true)],
        'hasNext': false,
      });
      final anon = RemoteEngagementRepository(testDio(fake), () => 'fam-1', () => null);
      final item = (await anon.event('e1')).valueOrNull!;
      expect(item.attendeeIds, ['#1'], reason: 'the viewer occupies one of the 2 registrations but has no id');

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/events', {
        'items': [_event('e1', registered: 2, registeredByMe: false)],
        'hasNext': false,
      });
      final notGoing = (await repo.event('e1')).valueOrNull!;
      expect(notGoing.attendeeIds, ['#0', '#1']);
    });

    test('event returns NotFound for an unknown id and missing family', () async {
      fake.json('GET', 'families/fam-1/events', {'items': [_event('e1')], 'hasNext': false});
      final found = (await repo.event('e1')).valueOrNull!;
      expect(found.id, 'e1');
      expect((await repo.event('missing')).failureOrNull, const NotFoundFailure('event'));

      final noFam = RemoteEngagementRepository(testDio(fake), () => null, () => 'me-1');
      expect((await noFam.events()).failureOrNull, const NotFoundFailure('family'));
      expect((await noFam.event('e1')).failureOrNull, const NotFoundFailure('family'));
    });

    test('toggleRsvp registers an unregistered student', () async {
      fake.json('GET', 'families/fam-1/events', {
        'items': [_event('e1', registered: 1)],
        'hasNext': false,
      });
      fake.json('POST', 'families/fam-1/events/e1/register', _event('e1', registered: 2, registeredByMe: true));

      final item = (await repo.toggleRsvp('me-1', 'e1')).valueOrNull!;
      expect(item.attendeeIds, ['me-1', '#1']);
      expect(item.isGoing('me-1'), isTrue);
      expect(fake.sent('POST', 'families/fam-1/events/e1/register'), hasLength(1));
      expect(fake.sent('DELETE', 'families/fam-1/events/e1/register'), isEmpty);
    });

    test('toggleRsvp unregisters a registered student and clamps at zero', () async {
      fake.json('GET', 'families/fam-1/events', {
        'items': [_event('e1', registered: 3, registeredByMe: true)],
        'hasNext': false,
      });
      fake.noContent('DELETE', 'families/fam-1/events/e1/register');
      final item = (await repo.toggleRsvp('me-1', 'e1')).valueOrNull!;
      expect(item.attendeeIds, ['#0', '#1'], reason: '3 registrations including me become 2 anonymous placeholders');
      expect(item.isGoing('me-1'), isFalse);
      expect(fake.sent('DELETE', 'families/fam-1/events/e1/register'), hasLength(1));

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/events', {
        'items': [_event('e2', registered: 0, registeredByMe: true)],
        'hasNext': false,
      });
      fake.noContent('DELETE', 'families/fam-1/events/e2/register');
      final zero = (await repo.toggleRsvp('me-1', 'e2')).valueOrNull!;
      expect(zero.attendeeIds, isEmpty);
    });

    test('toggleRsvp maps full/already/archived errors', () async {
      Future<void> setup() async {
        fake.routes.clear();
        fake.json('GET', 'families/fam-1/events', {
          'items': [_event('e1')],
          'hasNext': false,
        });
      }

      await setup();
      fake.problem('POST', 'families/fam-1/events/e1/register', 409, 'event_full');
      expect((await repo.toggleRsvp('me-1', 'e1')).failureOrNull, const ValidationFailure('events.err.full'));

      await setup();
      fake.problem('POST', 'families/fam-1/events/e1/register', 409, 'already_registered');
      expect((await repo.toggleRsvp('me-1', 'e1')).failureOrNull, const ValidationFailure('events.err.already'));

      await setup();
      fake.problem('POST', 'families/fam-1/events/e1/register', 409, 'event_archived');
      expect((await repo.toggleRsvp('me-1', 'e1')).failureOrNull, const ValidationFailure('events.err.archived'));
    });

    test('saveEvent creates/updates/deletes through the admin endpoints', () async {
      final created = _event('new-1', title: 'New', description: null, location: null, capacity: null, startsAt: '2026-12-22T09:00:00Z');
      fake.json('POST', 'families/fam-1/events', created);
      fake.json('PUT', 'families/fam-1/events/e1', _event('e1'));
      fake.noContent('DELETE', 'families/fam-1/events/e1');

      final r = await repo.saveEvent(
        actorId: 'a1',
        title: 'New',
        description: '',
        location: '',
        startsAt: DateTime.utc(2026, 12, 22, 9),
        capacity: 0,
      );
      expect(r.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/events')), {
        'title': 'New',
        'description': null,
        'location': null,
        'image': null,
        'startsAt': '2026-12-22T09:00:00.000Z',
        'capacity': null,
      });

      final r2 = await repo.saveEvent(
        actorId: 'a1',
        id: 'e1',
        title: 'Edited',
        description: 'D',
        location: 'L',
        startsAt: DateTime.utc(2026, 12, 22, 9),
        capacity: 25,
      );
      expect(r2.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/events/e1')), {
        'title': 'Edited',
        'description': 'D',
        'location': 'L',
        'image': null,
        'startsAt': '2026-12-22T09:00:00.000Z',
        'capacity': 25,
      });

      expect((await repo.deleteEvent('a1', 'e1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/events/e1'), hasLength(1));

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/events', {'items': [_event('e1')], 'hasNext': false});
      fake.problem('PUT', 'families/fam-1/events/e1', 409, 'capacity_too_low');
      final full = await repo.saveEvent(
        actorId: 'a1',
        id: 'e1',
        title: 'T',
        description: 'D',
        location: 'L',
        startsAt: DateTime.utc(2026, 12, 22, 9),
        capacity: 1,
      );
      expect(full.failureOrNull, const ValidationFailure('events.err.capacityLow'));
    });

    test('event endpoints fail locally without a family', () async {
      final noFam = RemoteEngagementRepository(testDio(fake), () => null, () => 'me-1');
      expect(
        (await noFam.saveEvent(actorId: 'a', title: 'T', description: '', location: '', startsAt: DateTime.utc(2026), capacity: 0)).failureOrNull,
        const NotFoundFailure('family'),
      );
      expect((await noFam.deleteEvent('a', 'e1')).failureOrNull, const NotFoundFailure('family'));
      expect(fake.requests, isEmpty);
    });
  });

  group('legacy engagement endpoints', () {
    test('query carries familyId only when non-empty', () async {
      fake.json('GET', 'engagement/achievements', []);
      await repo.achievements('u1');
      expect(fake.last('GET', 'engagement/achievements').queryParameters, {'familyId': 'fam-1'});

      fake.json('GET', 'engagement/achievements', []);
      final empty = RemoteEngagementRepository(testDio(fake), () => '', () => 'me-1');
      await empty.achievements('u1');
      expect(fake.last('GET', 'engagement/achievements').queryParameters, isEmpty);

      final none = RemoteEngagementRepository(testDio(fake), () => null, () => 'me-1');
      await none.challenges('u1');
      expect(fake.last('GET', 'engagement/challenges').queryParameters, isEmpty);
    });

    test('achievements and challenges map rows with defaults', () async {
      fake.json('GET', 'engagement/achievements', [
        {'id': 'a1', 'title': 'Star', 'description': 'Did well', 'icon': 'star', 'stafro': 15, 'unlocked': true},
        {'id': 'a2'},
      ]);
      fake.json('GET', 'engagement/challenges', [
        {'id': 'c1', 'title': 'Read', 'description': 'Daily', 'rewardStafro': 20, 'endsAt': '2026-12-25T10:00:00Z', 'joined': true, 'completed': false},
        {'id': 'c2'},
      ]);

      final achievements = (await repo.achievements('u1')).valueOrNull!;
      expect(achievements.first.id, 'a1');
      expect(achievements.first.title, 'Star');
      expect(achievements.first.description, 'Did well');
      expect(achievements.first.icon, 'star');
      expect(achievements.first.stafro, 15);
      expect(achievements.first.unlocked, isTrue);
      expect(achievements.last.title, '');
      expect(achievements.last.stafro, 0);

      final challenges = (await repo.challenges('u1')).valueOrNull!;
      expect(challenges.first.id, 'c1');
      expect(challenges.first.rewardStafro, 20);
      expect(challenges.first.endsAt, DateTime.utc(2026, 12, 25, 10));
      expect(challenges.first.joined, isTrue);
      expect(challenges.first.completed, isFalse);
      expect(challenges.last.endsAt, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
      expect(challenges.last.joined, isFalse);
    });

    test('join and complete challenge call their endpoints and map business errors', () async {
      fake.noContent('POST', 'engagement/challenges/c1/join');
      fake.noContent('POST', 'engagement/challenges/c1/complete');
      expect((await repo.joinChallenge('u1', 'c1')).isOk, isTrue);
      expect((await repo.completeChallenge('u1', 'c1')).isOk, isTrue);
      expect(fake.sent('POST', 'engagement/challenges/c1/join'), hasLength(1));
      expect(fake.sent('POST', 'engagement/challenges/c1/complete'), hasLength(1));

      fake.routes.clear();
      fake.problem('POST', 'engagement/challenges/c1/join', 409, 'challenge_ended');
      expect((await repo.joinChallenge('u1', 'c1')).failureOrNull, const ValidationFailure('challenges.ended'));

      fake.routes.clear();
      fake.problem('POST', 'engagement/challenges/c1/complete', 409, 'not_joined');
      expect((await repo.completeChallenge('u1', 'c1')).failureOrNull, const ValidationFailure('challenges.notJoined'));

      fake.routes.clear();
      fake.problem('POST', 'engagement/challenges/c1/complete', 409, 'already_completed');
      expect((await repo.completeChallenge('u1', 'c1')).failureOrNull, const ValidationFailure('challenge.already'));
    });

    test('spinStatus and spin map fields and already_spun', () async {
      fake.json('GET', 'engagement/spin/status', {
        'segments': [5, 10, 0, 20],
        'canSpin': true,
        'nextAt': '2026-12-20T00:00:00Z',
      });
      fake.json('POST', 'engagement/spin', {'segmentIndex': 2, 'points': 10});

      final status = (await repo.spinStatus('u1')).valueOrNull!;
      expect(status.segments, [5, 10, 0, 20]);
      expect(status.canSpin, isTrue);
      expect(status.nextAt, DateTime.utc(2026, 12, 20));

      final result = (await repo.spin('u1')).valueOrNull!;
      expect(result.segmentIndex, 2);
      expect(result.points, 10);
      expect(fake.last('POST', 'engagement/spin').queryParameters, {'familyId': 'fam-1'});

      fake.routes.clear();
      fake.json('GET', 'engagement/spin/status', {'segments': [], 'canSpin': false});
      final empty = (await repo.spinStatus('u1')).valueOrNull!;
      expect(empty.segments, isEmpty);
      expect(empty.nextAt, isNull);

      fake.problem('POST', 'engagement/spin', 409, 'already_spun');
      expect((await repo.spin('u1')).failureOrNull, const ValidationFailure('spin.already'));
    });

    test('offers, reward, redemptions and redemption map shop data', () async {
      fake.json('GET', 'engagement/offers', [
        {
          'id': 'o1',
          'title': 'Special',
          'reward': _reward('r1', status: 'archived'),
          'discountPercent': 25,
          'endsAt': '2026-12-30T10:00:00Z',
        },
        {'id': 'o2', 'reward': {'id': 'r2', 'nameEn': 'Only EN', 'price': null}, 'discountPercent': null},
      ]);
      fake.json('GET', 'engagement/rewards/r1', _reward('r1'));
      fake.json('GET', 'engagement/redemptions', [_redemption('red-1')]);
      fake.json('GET', 'engagement/redemptions/red-1', _redemption('red-1'));

      final offers = (await repo.offers()).valueOrNull!;
      expect(offers.first.id, 'o1');
      expect(offers.first.title, 'Special');
      expect(offers.first.discountPercent, 25);
      expect(offers.first.endsAt, DateTime.utc(2026, 12, 30, 10));
      expect(offers.first.reward.id, 'r1');
      expect(offers.first.reward.title, 'Reward AR');
      expect(offers.first.reward.subtitle, 'Reward desc');
      expect(offers.first.reward.price, 50);
      expect(offers.first.reward.oldPrice, 70);
      expect(offers.first.reward.category, 'cat-1');
      expect(offers.first.reward.image, '/r.png');
      expect(offers.first.reward.stock, 3);
      expect(offers.first.reward.enabled, isFalse);
      expect(offers.first.reward.archived, isTrue);
      expect(offers.last.title, '');
      expect(offers.last.discountPercent, 0);
      expect(offers.last.reward.title, 'Only EN');
      expect(offers.last.reward.price, 0);
      expect(offers.last.reward.oldPrice, isNull);
      expect(offers.last.reward.category, '');
      expect(offers.last.reward.image, '');
      expect(offers.last.reward.enabled, isFalse);

      final reward = (await repo.reward('r1')).valueOrNull!;
      expect(reward.id, 'r1');
      expect(reward.enabled, isTrue);
      expect(reward.archived, isFalse);

      final list = (await repo.redemptions('u1')).valueOrNull!;
      expect(list.single.id, 'red-1');
      expect(list.single.code, 'ABC-123');
      expect(list.single.studentId, 's1');
      expect(list.single.reward.title, 'Reward AR');

      final one = (await repo.redemption('red-1')).valueOrNull!;
      expect(one.id, 'red-1');
      expect(one.code, 'ABC-123');
    });

    test('legacy failures map generic problems', () async {
      fake.problem('GET', 'engagement/achievements', 403, 'forbidden');
      expect((await repo.achievements('u1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('GET', 'engagement/rewards/missing', 404, 'not_found');
      expect((await repo.reward('missing')).failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('event admin', () {
    test('events pages and maps managed rows', () async {
      fake.json('GET', 'families/fam-1/events', {
        'items': [
          _event(
            'e1',
            registered: 2,
            registeredByMe: false,
            attended: 2,
            published: true,
            archived: false,
            image: '/e.png',
          ),
          _event('e2', published: false, archived: true, attended: null),
        ],
        'hasNext': true,
      });
      fake.json('GET', 'families/fam-1/events', {
        'items': [_event('e3', published: null)],
        'hasNext': false,
      });

      final rows = (await admin.events(adminUser)).valueOrNull!;
      expect(rows.map((e) => e.id), ['e1', 'e2', 'e3']);
      final e1 = rows[0];
      expect(e1.type, 'event');
      expect(e1.title, 'Event One');
      expect(e1.description, 'Description');
      expect(e1.location, 'Hall');
      expect(e1.startsAt, DateTime.utc(2026, 12, 20, 10));
      expect(e1.capacity, 10);
      expect(e1.registered, ['#0', '#1']);
      expect(e1.attended, ['#a0', '#a1']);
      expect(e1.published, isTrue);
      expect(e1.archived, isFalse);
      expect(e1.image, '/e.png');
      expect(e1.status, 'published');
      expect(e1.isFull, isFalse);

      final e2 = rows[1];
      expect(e2.attended, isEmpty);
      expect(e2.archived, isTrue);
      expect(e2.status, 'archived');
      expect(e2.image, isNull);

      final e3 = rows[2];
      expect(e3.published, isFalse);
      expect(e3.status, 'draft');
    });

    test('save posts new and puts existing with mapped body and managed result', () async {
      fake.json('POST', 'families/fam-1/events', _event('new-1', title: 'New', capacity: 5));
      final created = (await admin.save(
        adminUser,
        EventDraft(
          title: 'New',
          image: '/cover.png',
          startsAt: DateTime.utc(2026, 12, 22, 9),
          capacity: 5,
        ),
      ))
          .valueOrNull!;
      expect(created.id, 'new-1');
      expect(created.published, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/events')), {
        'title': 'New',
        'description': null,
        'location': null,
        'image': '/cover.png',
        'startsAt': '2026-12-22T09:00:00.000Z',
        'capacity': 5,
      });

      fake.json('PUT', 'families/fam-1/events/e1', _event('e1', title: 'Edited'));
      final updated = (await admin.save(
        adminUser,
        EventDraft(
          id: 'e1',
          title: 'Edited',
          description: 'D',
          location: 'L',
          startsAt: DateTime.utc(2026, 12, 22, 9),
        ),
      ))
          .valueOrNull!;
      expect(updated.id, 'e1');
      expect(updated.title, 'Edited');
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/events/e1'))['capacity'], isNull);
    });

    test('publish, archive, delete and registration actions hit documented endpoints', () async {
      fake.noContent('POST', 'families/fam-1/events/e1/publish');
      fake.noContent('POST', 'families/fam-1/events/e1/unpublish');
      fake.noContent('POST', 'families/fam-1/events/e1/archive');
      fake.noContent('POST', 'families/fam-1/events/e1/restore');
      fake.noContent('DELETE', 'families/fam-1/events/e1');
      fake.noContent('POST', 'families/fam-1/events/e1/registrations');
      fake.noContent('DELETE', 'families/fam-1/events/e1/registrations/u2');
      fake.noContent('PUT', 'families/fam-1/events/e1/registrations/u2/attended');

      expect((await admin.setPublished(adminUser, 'e1', true)).isOk, isTrue);
      expect((await admin.setPublished(adminUser, 'e1', false)).isOk, isTrue);
      expect((await admin.setArchived(adminUser, 'e1', true)).isOk, isTrue);
      expect((await admin.setArchived(adminUser, 'e1', false)).isOk, isTrue);
      expect((await admin.delete(adminUser, 'e1')).isOk, isTrue);
      expect((await admin.addRegistration(adminUser, 'e1', 'u2')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/events/e1/registrations')), {'userId': 'u2'});
      expect((await admin.removeRegistration(adminUser, 'e1', 'u2')).isOk, isTrue);
      expect((await admin.setAttended(adminUser, 'e1', 'u2', true)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/events/e1/registrations/u2/attended')), {'attended': true});
    });

    test('registrations page, candidates, announce and history map rows', () async {
      fake.json('GET', 'families/fam-1/events/e1/registrations', {
        'items': [
          {'userId': 'u1', 'name': 'Mina', 'attended': true},
          {'userId': 'u2', 'name': 'John'},
        ],
        'hasNext': false,
      });
      fake.json('GET', 'families/fam-1/events/e1/candidates', [
        {'userId': 'u3', 'name': 'Cand'},
      ]);
      fake.json('POST', 'families/fam-1/events/e1/announce', {'reached': 4});
      fake.json('GET', 'families/fam-1/events/e1/history', [
        {'at': '2026-12-19T10:00:00Z', 'actorName': 'Admin', 'action': 'published', 'detail': 'ok'},
        {'at': 'bad', 'actorName': 'Admin', 'action': 'edited'},
      ]);

      final regs = (await admin.registrations(adminUser, 'e1')).valueOrNull!;
      expect(regs.map((r) => r.userId), ['u1', 'u2']);
      expect(regs.first.name, 'Mina');
      expect(regs.first.attended, isTrue);
      expect(regs.last.attended, isFalse);

      final cands = (await admin.candidates(adminUser, 'e1')).valueOrNull!;
      expect(cands.single.userId, 'u3');
      expect(cands.single.name, 'Cand');
      expect(cands.single.attended, isFalse);

      expect((await admin.announce(adminUser, 'e1', 'Come early')).valueOrNull, 4);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/events/e1/announce')), {'message': 'Come early'});

      final history = (await admin.history(adminUser, 'e1')).valueOrNull!;
      expect(history, hasLength(2));
      expect(history.first.at, DateTime.utc(2026, 12, 19, 10));
      expect(history.first.actorName, 'Admin');
      expect(history.first.action, 'published');
      expect(history.first.detail, 'ok');
      expect(history.last.at, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
      expect(history.last.detail, '');

      fake.routes.clear();
      fake.json('POST', 'families/fam-1/events/e2/announce', <String, Object?>{});
      expect((await admin.announce(adminUser, 'e2', 'Hi')).valueOrNull, 0);
    });

    test('admin needs a family and maps server errors', () async {
      final noFam = RemoteEventAdminRepository(testDio(fake), () => null);
      expect((await noFam.events(adminUser)).failureOrNull, const NotFoundFailure('family'));
      expect(
        (await noFam.save(adminUser, EventDraft(title: 'T', startsAt: DateTime.utc(2026)))).failureOrNull,
        const NotFoundFailure('family'),
      );
      expect((await noFam.delete(adminUser, 'e1')).failureOrNull, const NotFoundFailure('family'));
      expect(fake.requests, isEmpty);

      fake.problem('GET', 'families/fam-1/events', 403, 'forbidden');
      expect((await admin.events(adminUser)).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('GET', 'families/fam-1/events/e1/history', 404, 'not_found');
      expect((await admin.history(adminUser, 'e1')).failureOrNull, isA<NotFoundFailure>());
    });
  });
}
