import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/performance/request_deduper.dart';
import 'package:saleeb_app/core/performance/session_scope.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/home/data/remote_home_repository.dart';
import 'package:saleeb_app/features/home_config/data/remote_home_config_repository.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';

import '../helpers/test_harness.dart';

List<Map<String, Object?>> _sections({bool bannerEnabled = false}) => [
  {'id': 'a', 'type': 'verse', 'enabled': true, 'titleEn': 'Verse'},
  {'id': 'b', 'type': 'banner', 'enabled': bannerEnabled, 'titleEn': 'Banner'},
];

Map<String, Object?> _page(List<Map<String, Object?>> items) => {'items': items, 'hasNext': false};

void main() {
  late FakeApi fake;

  setUp(() => fake = FakeApi());

  group('RemoteHomeConfigRepository scoping and reading', () {
    late RemoteHomeConfigRepository repo;
    setUp(() => repo = RemoteHomeConfigRepository(testDio(fake)));

    test('published always uses the non-admin viewer family, even if another is passed', () async {
      fake.json('GET', 'families/fam-1/home/me', {'sections': _sections()});

      final config = (await repo.published(studentUser, familyId: 'fam-2')).valueOrNull!;

      expect(config.sections.map((s) => s.id), ['a', 'b']);
      expect(config.sections.first.enabled, isTrue);
      expect(config.sections.last.enabled, isFalse);
      expect(fake.sent('GET', 'families/fam-2/home/me'), isEmpty);
      expect(fake.sent('GET', 'families/fam-1/home/me'), hasLength(1));
    });

    test('published lets the admin preview any named family', () async {
      fake.json('GET', 'families/fam-9/home/me', {'sections': _sections(bannerEnabled: true)});

      final config = (await repo.published(adminUser, familyId: 'fam-9')).valueOrNull!;

      expect(config.sections.last.enabled, isTrue);
      expect(fake.last('GET', 'families/fam-9/home/me').path, 'families/fam-9/home/me');
    });

    test('published returns an empty layout when the server has no sections', () async {
      fake.on('GET', 'families/fam-1/home/me', (_) => FakeApi.jsonBody({'sections': null}));
      expect((await repo.published(studentUser)).valueOrNull!.sections, isEmpty);
    });

    test('draft reports whether the draft differs from the published layout', () async {
      fake.json('GET', 'families/fam-1/home/draft', {'sections': _sections(bannerEnabled: true)});
      fake.json('GET', 'families/fam-1/home/me', {'sections': _sections()});

      final changed = (await repo.draft(staffUser, 'fam-1')).valueOrNull!;
      expect(changed.config.sections.last.enabled, isTrue);
      expect(changed.hasChanges, isTrue);

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/home/draft', {'sections': _sections()});
      fake.json('GET', 'families/fam-1/home/me', {'sections': _sections()});
      final same = (await repo.draft(staffUser, 'fam-1')).valueOrNull!;
      expect(same.hasChanges, isFalse);
    });

    test('workflow maps status, step, submitter and review notes', () async {
      fake.json('GET', 'families/fam-1/home/workflow', {
        'status': 'underReview',
        'step': 2,
        'submittedBy': 'u-1',
        'scheduledAt': '2026-12-25T10:00:00Z',
        'notes': [
          {'byId': 'u-2', 'at': '2026-12-19T09:00:00Z', 'decision': 'requestChanges', 'text': 'fix title'},
        ],
      });

      final state = (await repo.workflow(staffUser, 'fam-1')).valueOrNull!;

      expect(state.status, ContentStatus.underReview);
      expect(state.step, 2);
      expect(state.submittedBy, 'u-1');
      expect(state.notes.single.byId, 'u-2');
      expect(state.notes.single.decision, 'requestChanges');
      expect(state.notes.single.text, 'fix title');
      expect(state.notes.single.at, DateTime.utc(2026, 12, 19, 9));

      final scheduled = (await repo.scheduledAt(staffUser, 'fam-1')).valueOrNull;
      expect(scheduled, DateTime.utc(2026, 12, 25, 10));
    });

    test('scheduledAt returns null when no schedule is stored', () async {
      fake.json('GET', 'families/fam-1/home/workflow', {'status': 'published', 'scheduledAt': null});
      expect((await repo.scheduledAt(staffUser, 'fam-1')).valueOrNull, isNull);
    });

    test('history lists the latest publications and loads each full layout', () async {
      fake.json('GET', 'families/fam-1/home/history', _page([
        {'id': 'pub-2'},
        {'id': 'pub-1'},
      ]));
      fake.json('GET', 'families/fam-1/home/history/pub-2', {
        'publishedAt': '2026-12-19T12:00:00Z',
        'publishedBy': 'u-2',
        'sections': _sections(bannerEnabled: true),
      });
      fake.json('GET', 'families/fam-1/home/history/pub-1', {
        'publishedAt': '2026-12-18T12:00:00Z',
        'publishedBy': 'u-1',
        'sections': _sections(),
      });

      final history = (await repo.history(staffUser, 'fam-1')).valueOrNull!;

      expect(history.map((h) => h.id), ['pub-2', 'pub-1']);
      expect(history.first.byId, 'u-2');
      expect(history.first.at, DateTime.utc(2026, 12, 19, 12));
      expect(history.first.config.sections.last.enabled, isTrue);
      expect(history.last.config.sections.last.enabled, isFalse);
      expect(fake.last('GET', 'families/fam-1/home/history').queryParameters, {'pageSize': 10});
    });

    test('stats counts enabled sections in the published layout and reads draft status', () async {
      fake.json('GET', 'families/fam-1/home/me', {'sections': _sections()});
      fake.json('GET', 'families/fam-1/home/draft', {'sections': _sections(bannerEnabled: true), 'status': 'submitted'});

      final stats = (await repo.stats(staffUser, 'fam-1')).valueOrNull!;

      expect(stats.activeSections, 1);
      expect(stats.totalSections, 2);
      expect(stats.status, ContentStatus.submitted);
    });

    test('options and resolve map the featured content picker endpoints', () async {
      fake.json('GET', 'home/options', [
        {'id': 'e-1', 'label': 'Christmas Party', 'subtitle': 'Dec 25'},
      ]);
      fake.json('GET', 'home/resolve', {
        'title': 'Christmas Party',
        'subtitle': 'Dec 25',
        'image': '/party.png',
        'route': '/events/e-1',
      });

      final options = (await repo.options(staffUser, FeaturedSource.events)).valueOrNull!;
      expect(fake.last('GET', 'home/options').queryParameters, {'source': 'events'});
      expect(options.single.id, 'e-1');
      expect(options.single.label, 'Christmas Party');
      expect(options.single.subtitle, 'Dec 25');

      final resolved = (await repo.resolve(FeaturedSource.events, 'e-1')).valueOrNull;
      expect(fake.last('GET', 'home/resolve').queryParameters, {'source': 'events', 'refId': 'e-1'});
      expect(resolved, const HomeResolved(title: 'Christmas Party', subtitle: 'Dec 25', image: '/party.png', route: '/events/e-1'));
    });

    test('resolve returns null when the server answers null or empty', () async {
      fake.on('GET', 'home/resolve', (_) => FakeApi.jsonBody(null));
      final result = await repo.resolve(FeaturedSource.posts, 'gone');
      expect(result.isOk, isTrue);
      expect(result.valueOrNull, isNull);
    });

    test('server errors map to failures', () async {
      fake.problem('GET', 'families/fam-1/home/me', 403, 'forbidden');
      expect((await repo.published(studentUser)).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('GET', 'home/options', 404, 'not_found');
      expect((await repo.options(staffUser, FeaturedSource.posts)).failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('RemoteHomeConfigRepository workflow and mutations', () {
    late RemoteHomeConfigRepository repo;
    setUp(() => repo = RemoteHomeConfigRepository(testDio(fake)));

    test('saveDraft sends only the sections array', () async {
      fake.noContent('PUT', 'families/fam-1/home/draft');
      const config = HomeConfig([
        HomeSection(id: 'a', type: HomeSectionType.verse),
        HomeSection(id: 'b', type: HomeSectionType.banner, enabled: false),
      ]);

      final result = await repo.saveDraft(staffUser, 'fam-1', config);

      expect(result.isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/home/draft'));
      expect(body.keys, ['sections']);
      expect((body['sections'] as List).map((e) => (e as Map)['id']), ['a', 'b']);
    });

    test('submit, review, unpublish, cancelSchedule, reset and restore hit their endpoints', () async {
      fake.noContent('POST', 'families/fam-1/home/submit');
      fake.noContent('POST', 'families/fam-1/home/review');
      fake.noContent('POST', 'families/fam-1/home/unpublish');
      fake.noContent('DELETE', 'families/fam-1/home/schedule');
      fake.noContent('POST', 'families/fam-1/home/reset');
      fake.noContent('POST', 'families/fam-1/home/history/pub-1/restore');
      fake.noContent('POST', 'families/fam-2/home/copy-from/fam-1');

      expect((await repo.submit(staffUser, 'fam-1')).isOk, isTrue);
      expect((await repo.review(staffUser, 'fam-1', ReviewDecision.approve)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/home/review')), {'decision': 'approve'});

      await repo.review(staffUser, 'fam-1', ReviewDecision.reject, comment: 'needs work');
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/home/review')), {'decision': 'reject', 'comment': 'needs work'});

      expect((await repo.unpublish(staffUser, 'fam-1')).isOk, isTrue);
      expect((await repo.cancelSchedule(staffUser, 'fam-1')).isOk, isTrue);
      expect((await repo.resetToDefault(staffUser, 'fam-1')).isOk, isTrue);
      expect((await repo.restoreToDraft(staffUser, 'fam-1', 'pub-1')).isOk, isTrue);
      expect((await repo.copyToFamily(adminUser, from: 'fam-1', to: 'fam-2')).isOk, isTrue);
      expect(fake.sent('POST', 'families/fam-1/home/submit'), hasLength(1));
      expect(fake.sent('DELETE', 'families/fam-1/home/schedule'), hasLength(1));
    });

    test('publish goes live now by default or for a past time, and schedules only a future time', () async {
      fake.noContent('POST', 'families/fam-1/home/publish');
      fake.noContent('POST', 'families/fam-1/home/schedule');

      await repo.publish(staffUser, 'fam-1');
      expect(fake.sent('POST', 'families/fam-1/home/publish'), hasLength(1));
      expect(fake.sent('POST', 'families/fam-1/home/schedule'), isEmpty);

      await repo.publish(staffUser, 'fam-1', at: DateTime.now().subtract(const Duration(minutes: 1)));
      expect(fake.sent('POST', 'families/fam-1/home/publish'), hasLength(2));

      final future = DateTime.now().toUtc().add(const Duration(hours: 2));
      await repo.publish(staffUser, 'fam-1', at: future);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/home/schedule')), {'at': future.toIso8601String()});
    });

    test('discardDraft overwrites the draft with the published sections', () async {
      fake.json('GET', 'families/fam-1/home/me', {'sections': _sections(bannerEnabled: true)});
      fake.noContent('PUT', 'families/fam-1/home/draft');

      final result = await repo.discardDraft(staffUser, 'fam-1');

      expect(result.isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/home/draft'));
      final sections = body['sections'] as List;
      expect(sections, hasLength(2));
      expect((sections.last as Map)['enabled'], isTrue);
    });

    test('discardDraft falls back to an empty section list when published has none', () async {
      fake.on('GET', 'families/fam-1/home/me', (_) => FakeApi.jsonBody({'sections': null}));
      fake.noContent('PUT', 'families/fam-1/home/draft');

      expect((await repo.discardDraft(staffUser, 'fam-1')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/home/draft')), {'sections': []});
    });

    test('workflow errors map to failures', () async {
      fake.problem('POST', 'families/fam-1/home/submit', 409, 'conflict');
      expect((await repo.submit(staffUser, 'fam-1')).failureOrNull, isA<ValidationFailure>());

      fake.problem('POST', 'families/fam-1/home/publish', 403, 'forbidden');
      expect((await repo.publish(staffUser, 'fam-1')).failureOrNull, isA<UnauthorizedFailure>());
    });
  });

  group('RemoteHomeRepository', () {
    test('getStudentHome maps display name, next meeting and first upcoming event', () async {
      fake.json('GET', 'families/fam-1/home/me', {
        'sections': _sections(),
        'nextSessionAt': '2026-12-25T17:00:00Z',
        'upcomingEvents': [
          {
            'id': 'event-1',
            'title': 'Christmas Party',
            'description': 'Bring a friend',
            'startsAt': '2026-12-26T17:00:00Z',
            'location': 'Main hall',
          },
          {'title': 'Second'},
        ],
      });
      final repo = RemoteHomeRepository(testDio(fake), familyId: () => 'fam-1', displayName: () => 'Mina');

      final home = (await repo.getStudentHome('stu-1')).valueOrNull!;

      expect(home.displayName, 'Mina');
      expect(home.verseText, '');
      expect(home.verseReference, '');
      expect(home.nextMeeting, DateTime.utc(2026, 12, 25, 17).toLocal());
      expect(home.announcementTitle, 'Christmas Party');
      expect(home.announcementBody, 'Bring a friend');
      expect(home.upcomingEventId, 'event-1');
      expect(home.upcomingEventStartsAt, DateTime.utc(2026, 12, 26, 17).toLocal());
      expect(home.upcomingEventLocation, 'Main hall');
    });

    test('concurrent home reads share one in-flight API request', () async {
      fake.json('GET', 'families/fam-1/home/me', {'sections': []});
      final scope = SessionScope();
      await scope.begin('user-1');
      final deduper = RequestDeduper(scope);
      final repo = RemoteHomeRepository(testDio(fake), familyId: () => 'fam-1', displayName: () => 'Mina', deduper: deduper);

      final results = await Future.wait([
        repo.getStudentHome('stu-1'),
        repo.getStudentHome('stu-1'),
      ]);

      expect(results.every((r) => r.isOk), isTrue);
      expect(fake.sent('GET', 'families/fam-1/home/me'), hasLength(1));
      expect(deduper.shared, 1);
    });

    test('getStudentHome leaves the announcement empty when there are no events', () async {
      fake.json('GET', 'families/fam-1/home/me', {'sections': []});
      final repo = RemoteHomeRepository(testDio(fake), familyId: () => 'fam-1', displayName: () => 'Mina');

      final home = (await repo.getStudentHome('stu-1')).valueOrNull!;

      expect(home.nextMeeting, isNull);
      expect(home.announcementTitle, isNull);
      expect(home.announcementBody, isNull);
    });

    test('getStudentHome fails without a family and never calls the API', () async {
      final repo = RemoteHomeRepository(testDio(fake), familyId: () => null, displayName: () => 'Admin');
      expect((await repo.getStudentHome('u-1')).failureOrNull, isA<NotFoundFailure>());
      expect(fake.requests, isEmpty);
    });

    test('getStudentHome maps server errors', () async {
      fake.problem('GET', 'families/fam-1/home/me', 403, 'forbidden');
      final repo = RemoteHomeRepository(testDio(fake), familyId: () => 'fam-1', displayName: () => 'Mina');
      expect((await repo.getStudentHome('stu-1')).failureOrNull, isA<UnauthorizedFailure>());
    });
  });
}
