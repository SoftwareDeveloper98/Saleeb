import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/family_content/data/remote_content_policy_repository.dart';
import 'package:saleeb_app/features/family_content/data/remote_daily_verse_repository.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _verseJson(
  String id, {
  String familyId = 'fam-1',
  String status = 'draft',
  String textEn = 'The Lord is my shepherd',
  String? image,
}) => {
  'id': id,
  'familyId': familyId,
  'textAr': 'الرب راعي',
  'textEn': textEn,
  'bookAr': '',
  'bookEn': 'Psalm',
  'chapter': 23,
  'verse': '1',
  'reflectionAr': '',
  'reflectionEn': 'Trust',
  'attributionAr': '',
  'attributionEn': 'David',
  'image': image,
  'startsAt': '2026-12-20T08:00:00Z',
  'endsAt': '2026-12-21T08:00:00Z',
  'status': status,
  'step': 1,
  'createdBy': 'u-1',
  'submittedBy': 'u-1',
  'notes': [
    {'at': '2026-12-19T09:00:00Z', 'by': 'Secretary', 'text': 'Looks good'},
  ],
  'updatedAt': '2026-12-19T10:00:00Z',
};

Map<String, Object?> _resolutionJson({String source = 'active', String? verseId = 'v1', String? nextId}) => {
  'verse': verseId == null ? null : _verseJson(verseId, status: 'published'),
  'source': source,
  'expiresAt': '2026-12-21T08:00:00Z',
  'next': nextId == null ? null : _verseJson(nextId, status: 'scheduled'),
};

void main() {
  late FakeApi fake;

  setUp(() => fake = FakeApi());

  group('RemoteContentPolicyRepository', () {
    late RemoteContentPolicyRepository repo;
    setUp(() => repo = RemoteContentPolicyRepository(testDio(fake)));

    test('policy reads the family approval policy', () async {
      fake.json('GET', 'families/fam-1/content-policy', {
        'required': true,
        'chain': ['assistant_secretary', 'secretary'],
      });

      final policy = (await repo.policy('fam-1')).valueOrNull!;

      expect(policy.required, isTrue);
      expect(policy.chain, ['assistant_secretary', 'secretary']);
      expect(policy.steps, 2);
      expect(policy.roleAt(0), 'assistant_secretary');
      expect(policy.roleAt(1), 'secretary');
    });

    test('setPolicy PUTs the serialized policy and parses the reply', () async {
      fake.json('PUT', 'families/fam-1/content-policy', {
        'required': true,
        'chain': ['secretary'],
      });

      final saved = (await repo.setPolicy('fam-1', const ApprovalPolicy(required: true, chain: ['secretary']))).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/content-policy')), {
        'required': true,
        'chain': ['secretary'],
      });
      expect(saved.required, isTrue);
      expect(saved.chain, ['secretary']);
    });

    test('audit sends the optional kind with limit 30 and maps the entries', () async {
      fake.json('GET', 'families/fam-1/content-policy/audit', [
        {
          'kind': 'dailyVerse',
          'at': '2026-12-19T09:00:00Z',
          'actorId': 'u-9',
          'action': 'approve',
          'contentId': 'v-1',
          'from': 'underReview',
          'to': 'approved',
        },
      ]);

      final entries = (await repo.audit('fam-1', kind: ContentKind.dailyVerse)).valueOrNull!;

      expect(fake.last('GET', 'families/fam-1/content-policy/audit').queryParameters, {'kind': 'dailyVerse', 'limit': 30});
      final e = entries.single;
      expect(e.id, 'dailyVerse-2026-12-19T09:00:00Z-approve');
      expect(e.actorId, 'u-9');
      expect(e.action, 'approve');
      expect(e.kind, ContentKind.dailyVerse);
      expect(e.contentId, 'v-1');
      expect(e.familyId, 'fam-1');
      expect(e.from, 'underReview');
      expect(e.to, 'approved');
      expect(e.detail, '');
    });

    test('audit omits kind when not filtered', () async {
      fake.json('GET', 'families/fam-1/content-policy/audit', []);
      final entries = (await repo.audit('fam-1')).valueOrNull!;
      expect(entries, isEmpty);
      expect(fake.last('GET', 'families/fam-1/content-policy/audit').queryParameters, {'limit': 30});
    });

    test('errors map to failures', () async {
      fake.problem('GET', 'families/fam-1/content-policy', 403, 'forbidden');
      expect((await repo.policy('fam-1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('PUT', 'families/fam-1/content-policy', 400, 'validation_failed');
      expect((await repo.setPolicy('fam-1', const ApprovalPolicy())).failureOrNull, isA<ValidationFailure>());

      fake.problem('GET', 'families/fam-1/content-policy/audit', 404, 'not_found');
      expect((await repo.audit('fam-1')).failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('RemoteDailyVerseRepository', () {
    late RemoteDailyVerseRepository repo;
    setUp(() => repo = RemoteDailyVerseRepository(testDio(fake)));

    const verse = DailyVerse(
      id: '',
      familyId: 'fam-1',
      textAr: 'آية',
      textEn: 'A verse',
      bookEn: 'John',
      chapter: 3,
      verse: '16',
      status: ContentStatus.draft,
    );

    test('list maps the family verses and tolerates optional fields', () async {
      fake.json('GET', 'content/verses/families/fam-1', [
        _verseJson('v1', status: 'published', image: '/v.png'),
        {'id': 'v2', 'familyId': 'fam-1'},
      ]);

      final verses = (await repo.list(staffUser, 'fam-1')).valueOrNull!;

      expect(verses, hasLength(2));
      final first = verses.first;
      expect(first.id, 'v1');
      expect(first.textEn, 'The Lord is my shepherd');
      expect(first.image, '/v.png');
      expect(first.status, ContentStatus.published);
      expect(first.startsAt, DateTime.utc(2026, 12, 20, 8));
      expect(first.endsAt, DateTime.utc(2026, 12, 21, 8));
      expect(first.notes.single.text, 'Looks good');
      expect(first.updatedAt, DateTime.utc(2026, 12, 19, 10));
      final second = verses.last;
      expect(second.textEn, '');
      expect(second.image, isNull);
      expect(second.status, ContentStatus.draft);
      expect(second.chapter, 0);
      expect(second.notes, isEmpty);
    });

    test('save POSTs a new verse without the id and PUTs an existing one', () async {
      fake.json('POST', 'content/verses', _verseJson('v-new'));
      fake.json('PUT', 'content/verses/v-1', _verseJson('v-1', textEn: 'Edited'));

      final created = (await repo.save(staffUser, verse)).valueOrNull!;
      expect(created.id, 'v-new');
      final postBody = FakeApi.bodyOf(fake.last('POST', 'content/verses'));
      expect(postBody.containsKey('id'), isFalse);
      expect(postBody['familyId'], 'fam-1');
      expect(postBody['textEn'], 'A verse');
      expect(postBody['status'], 'draft');

      const existing = DailyVerse(id: 'v-1', familyId: 'fam-1', textEn: 'Edited');
      final edited = (await repo.save(staffUser, existing)).valueOrNull!;
      expect(edited.textEn, 'Edited');
      final putBody = FakeApi.bodyOf(fake.last('PUT', 'content/verses/v-1'));
      expect(putBody.containsKey('id'), isFalse);
      expect(putBody['textEn'], 'Edited');
    });

    test('a save response missing id or familyId becomes a failure', () async {
      fake.on('POST', 'content/verses', (_) => FakeApi.jsonBody({'textEn': 'No id'}));
      final result = await repo.save(staffUser, verse);
      expect(result.failureOrNull, isA<UnexpectedFailure>());
    });

    test('delete removes a verse by id', () async {
      fake.noContent('DELETE', 'content/verses/v-1');
      expect((await repo.delete(staffUser, 'v-1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'content/verses/v-1'), hasLength(1));
    });

    test('workflow transitions post to their action endpoints', () async {
      fake.json('POST', 'content/verses/v1/submit', _verseJson('v1', status: 'submitted'));
      fake.json('POST', 'content/verses/v1/review', _verseJson('v1', status: 'approved'));
      fake.json('POST', 'content/verses/v1/publish', _verseJson('v1', status: 'published'));
      fake.json('POST', 'content/verses/v1/unpublish', _verseJson('v1', status: 'approved'));
      fake.json('POST', 'content/verses/v1/archive', _verseJson('v1', status: 'archived'));
      fake.json('POST', 'content/verses/v1/restore', _verseJson('v1', status: 'draft'));

      expect((await repo.submit(staffUser, 'v1')).valueOrNull!.status, ContentStatus.submitted);
      expect((await repo.review(staffUser, 'v1', ReviewDecision.approve, comment: 'ok')).valueOrNull!.status, ContentStatus.approved);
      expect(FakeApi.bodyOf(fake.last('POST', 'content/verses/v1/review')), {'decision': 'approve', 'comment': 'ok'});
      expect((await repo.publish(staffUser, 'v1')).valueOrNull!.status, ContentStatus.published);
      expect((await repo.unpublish(staffUser, 'v1')).valueOrNull!.status, ContentStatus.approved);
      expect((await repo.archive(staffUser, 'v1')).valueOrNull!.status, ContentStatus.archived);
      expect((await repo.restore(staffUser, 'v1')).valueOrNull!.status, ContentStatus.draft);

      await repo.review(staffUser, 'v1', ReviewDecision.requestChanges);
      expect(FakeApi.bodyOf(fake.last('POST', 'content/verses/v1/review')), {'decision': 'requestChanges', 'comment': ''});
    });

    test('reorderUpcoming sends the ordered ids and copyToFamily the target family', () async {
      fake.noContent('PUT', 'content/verses/families/fam-1/order');
      fake.json('POST', 'content/verses/v1/copy', _verseJson('v-copy', familyId: 'fam-2'));

      expect((await repo.reorderUpcoming(staffUser, 'fam-1', ['v2', 'v1'])).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'content/verses/families/fam-1/order')), {
        'ids': ['v2', 'v1'],
      });

      final copied = (await repo.copyToFamily(staffUser, 'v1', 'fam-2')).valueOrNull!;
      expect(copied.familyId, 'fam-2');
      expect(FakeApi.bodyOf(fake.last('POST', 'content/verses/v1/copy')), {'toFamilyId': 'fam-2'});
    });

    test('current resolves active, fallback and none states and only sends familyId when given', () async {
      fake.json('GET', 'content/verses/current', _resolutionJson(source: 'active', verseId: 'v1', nextId: 'v2'));
      final active = (await repo.current(studentUser)).valueOrNull!;
      expect(active.source, VerseSource.active);
      expect(active.verse!.id, 'v1');
      expect(active.next!.id, 'v2');
      expect(active.expiresAt, DateTime.utc(2026, 12, 21, 8));
      expect(fake.last('GET', 'content/verses/current').queryParameters, isEmpty);

      fake.routes.clear();
      fake.json('GET', 'content/verses/current', _resolutionJson(source: 'fallbackLast', verseId: 'v0'));
      final fallback = (await repo.current(studentUser, familyId: 'fam-1')).valueOrNull!;
      expect(fallback.source, VerseSource.fallbackLast);
      expect(fallback.next, isNull);
      expect(fake.last('GET', 'content/verses/current').queryParameters, {'familyId': 'fam-1'});

      fake.routes.clear();
      fake.json('GET', 'content/verses/current', {'verse': null, 'source': 'none', 'expiresAt': null, 'next': null});
      final none = (await repo.current(studentUser)).valueOrNull!;
      expect(none.source, VerseSource.none);
      expect(none.verse, isNull);
      expect(none.expiresAt, isNull);
    });

    test('currentForStudent resolves the verse for a student', () async {
      fake.json('GET', 'content/verses/students/stu-1/current', _resolutionJson(source: 'active', verseId: 'v9'));

      final res = (await repo.currentForStudent('stu-1')).valueOrNull!;

      expect(res.verse!.id, 'v9');
      expect(res.source, VerseSource.active);
    });

    test('nextFreeStart, fallbackOf and setFallback map their endpoints', () async {
      fake.json('GET', 'content/verses/families/fam-1/next-free-start', {'at': '2026-12-22T08:00:00Z'});
      fake.json('GET', 'content/verses/families/fam-1/fallback', {'value': 'empty'});
      fake.noContent('PUT', 'content/verses/families/fam-1/fallback');

      expect((await repo.nextFreeStart(staffUser, 'fam-1')).valueOrNull, DateTime.utc(2026, 12, 22, 8));
      expect((await repo.fallbackOf(staffUser, 'fam-1')).valueOrNull, VerseFallback.empty);
      expect((await repo.setFallback(staffUser, 'fam-1', VerseFallback.keepLast)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'content/verses/families/fam-1/fallback')), {'value': 'keepLast'});
    });

    test('nextFreeStart fails when the payload has no usable timestamp', () async {
      fake.json('GET', 'content/verses/families/fam-1/next-free-start', {'at': 'not-a-date'});
      expect((await repo.nextFreeStart(staffUser, 'fam-1')).failureOrNull, isA<UnexpectedFailure>());
    });

    test('server failures map onto domain failures across calls', () async {
      fake.problem('GET', 'content/verses/families/fam-1', 403, 'forbidden');
      expect((await repo.list(staffUser, 'fam-1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('POST', 'content/verses/v1/review', 409, 'conflict');
      expect((await repo.review(staffUser, 'v1', ReviewDecision.approve)).failureOrNull, isA<ValidationFailure>());

      fake.problem('DELETE', 'content/verses/v1', 404, 'not_found');
      expect((await repo.delete(staffUser, 'v1')).failureOrNull, isA<NotFoundFailure>());
    });
  });
}
