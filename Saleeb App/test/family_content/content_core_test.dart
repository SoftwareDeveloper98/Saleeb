import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';

DailyVerse v(String id, String fam, DateTime start, {DateTime? end, ContentStatus status = ContentStatus.published}) => DailyVerse(id: id, familyId: fam, textAr: 'ن $id', textEn: 't $id', bookEn: 'Psalm', chapter: 1, verse: '1', startsAt: start, endsAt: end, status: status);

void main() {
  group('CairoTime', () {
    test('summer time starts on the last Friday of April and ends on the last Thursday of October', () {
      // 2026: last Friday of April = 24th; last Thursday of October = 29th.
      expect(CairoTime.dstStart(2026), DateTime.utc(2026, 4, 23, 22)); // 00:00 +02:00
      expect(CairoTime.dstEnd(2026), DateTime.utc(2026, 10, 29, 21)); // 24:00 +03:00
      expect(CairoTime.isSummer(DateTime.utc(2026, 7, 1)), isTrue);
      expect(CairoTime.isSummer(DateTime.utc(2026, 12, 1)), isFalse);
    });

    test('wall time round-trips and midnight is the Cairo midnight', () {
      final winter = CairoTime.fromWall(2026, 12, 12, 8, 30);
      expect(winter, DateTime.utc(2026, 12, 12, 6, 30));
      expect(CairoTime.wall(winter).hour, 8);
      final summer = CairoTime.fromWall(2026, 7, 1, 8, 30);
      expect(summer, DateTime.utc(2026, 7, 1, 5, 30));
      // 23:30 UTC on Dec 11 is already Dec 12 01:30 in Cairo.
      expect(CairoTime.startOfDay(DateTime.utc(2026, 12, 11, 23, 30)), DateTime.utc(2026, 12, 11, 22));
      expect(CairoTime.startOfNextDay(DateTime.utc(2026, 12, 11, 23, 30)), DateTime.utc(2026, 12, 12, 22));
    });

    test('a string without an offset is read as UTC and ISO output carries Z', () {
      expect(CairoTime.parse('2026-12-12T06:30:00'), DateTime.utc(2026, 12, 12, 6, 30));
      expect(CairoTime.iso(DateTime.utc(2026, 12, 12, 6, 30)).endsWith('Z'), isTrue);
    });
  });

  group('ContentWindow', () {
    final w = ContentWindow(startsAt: DateTime.utc(2026, 1, 1), endsAt: DateTime.utc(2026, 1, 2));

    test('start inclusive, end exclusive', () {
      expect(w.isActiveAt(DateTime.utc(2026, 1, 1)), isTrue);
      expect(w.isActiveAt(DateTime.utc(2026, 1, 2)), isFalse);
      expect(w.isActiveAt(DateTime.utc(2025, 12, 31)), isFalse);
    });

    test('back-to-back windows do not overlap, overlapping ones do', () {
      final next = ContentWindow(startsAt: DateTime.utc(2026, 1, 2), endsAt: DateTime.utc(2026, 1, 3));
      final clash = ContentWindow(startsAt: DateTime.utc(2026, 1, 1, 12), endsAt: DateTime.utc(2026, 1, 2, 12));
      expect(w.overlaps(next), isFalse);
      expect(w.overlaps(clash), isTrue);
    });
  });

  group('ContentWorkflow', () {
    const open = ApprovalPolicy();
    const strict = ApprovalPolicy(required: true, chain: ['assistant_secretary', 'secretary']);

    test('without an approval policy a draft publishes directly; with one it needs approval', () {
      expect(ContentWorkflow.apply(from: ContentStatus.draft, action: WorkflowAction.publish, policy: open).status, ContentStatus.published);
      final r = ContentWorkflow.apply(from: ContentStatus.draft, action: WorkflowAction.publish, policy: strict);
      expect(r.ok, isFalse);
      expect(r.errorKey, 'content.err.needsApproval');
    });

    test('the admin bypasses the chain', () {
      expect(ContentWorkflow.apply(from: ContentStatus.draft, action: WorkflowAction.publish, policy: strict, isAdmin: true).status, ContentStatus.published);
      expect(ContentWorkflow.apply(from: ContentStatus.submitted, action: WorkflowAction.approve, policy: strict, isAdmin: true).status, ContentStatus.approved);
    });

    test('a two step chain approves step by step, only by the right role', () {
      final s1 = ContentWorkflow.apply(from: ContentStatus.submitted, action: WorkflowAction.approve, policy: strict, step: 0);
      expect(s1.status, ContentStatus.underReview);
      expect(s1.step, 1);
      final s2 = ContentWorkflow.apply(from: ContentStatus.underReview, action: WorkflowAction.approve, policy: strict, step: 1);
      expect(s2.status, ContentStatus.approved);
      final wrong = ContentWorkflow.apply(from: ContentStatus.submitted, action: WorkflowAction.approve, policy: strict, reviewerMatchesStep: false);
      expect(wrong.errorKey, 'content.err.notYourStep');
    });

    test('a future start schedules, an immediate one publishes; rejected content restarts as draft', () {
      expect(ContentWorkflow.apply(from: ContentStatus.approved, action: WorkflowAction.publish, policy: strict, startsNow: false).status, ContentStatus.scheduled);
      expect(ContentWorkflow.apply(from: ContentStatus.submitted, action: WorkflowAction.requestChanges, policy: strict).status, ContentStatus.draft);
      expect(ContentWorkflow.apply(from: ContentStatus.published, action: WorkflowAction.submit, policy: strict).ok, isFalse);
    });

    test('a non-admin edit sends reviewed content back to draft only when approval is required', () {
      expect(ContentWorkflow.afterEdit(ContentStatus.published, strict, isAdmin: false), ContentStatus.draft);
      expect(ContentWorkflow.afterEdit(ContentStatus.published, open, isAdmin: false), ContentStatus.published);
      expect(ContentWorkflow.afterEdit(ContentStatus.published, strict, isAdmin: true), ContentStatus.published);
    });
  });

  group('ContentPolicy', () {
    test('add, edit, review and publish are separate: a servant can add but not publish', () {
      expect(ContentPolicy.defaultAllows(UserRole.servant, homeModule, 'add'), isTrue);
      expect(ContentPolicy.defaultAllows(UserRole.servant, homeModule, 'publish'), isFalse);
      expect(ContentPolicy.defaultAllows(UserRole.assistantSecretary, homeModule, 'review'), isTrue);
      expect(ContentPolicy.defaultAllows(UserRole.assistantSecretary, homeModule, 'publish'), isFalse);
      expect(ContentPolicy.defaultAllows(UserRole.secretary, homeModule, 'publish'), isTrue);
      expect(ContentPolicy.defaultAllows(UserRole.secretary, homeModule, 'manage_approval'), isFalse);
    });

    test('students are consumers; the admin has everything', () {
      for (final a in ContentPolicy.homeActions) {
        expect(ContentPolicy.defaultAllows(UserRole.student, homeModule, a), isFalse);
        expect(ContentPolicy.defaultAllows(UserRole.admin, homeModule, a), isTrue);
      }
    });
  });

  group('DailyVerseResolver', () {
    final day1 = DateTime.utc(2026, 12, 11, 22); // Cairo midnight Dec 12
    final day2 = day1.add(const Duration(days: 1));
    final day3 = day2.add(const Duration(days: 1));

    test('the verse rotates every 24 hours by the clock alone', () {
      final list = [v('a', 'F1', day1), v('b', 'F1', day2), v('c', 'F1', day3)];
      expect(DailyVerseResolver.resolve(list, day1.add(const Duration(hours: 5))).verse!.id, 'a');
      expect(DailyVerseResolver.resolve(list, day2.add(const Duration(minutes: 1))).verse!.id, 'b');
      expect(DailyVerseResolver.resolve(list, day3.add(const Duration(hours: 23))).verse!.id, 'c');
      // Same answer for every device asking at the same instant.
      final t = day2.add(const Duration(hours: 3));
      expect(DailyVerseResolver.resolve(list, t).verse!.id, DailyVerseResolver.resolve(list.reversed, t).verse!.id);
    });

    test('families are independent and a draft or an unpublished verse never shows', () {
      final list = [v('a', 'F1', day1), v('x', 'F2', day1), v('d', 'F1', day2, status: ContentStatus.draft)];
      final f1 = [for (final e in list) if (e.familyId == 'F1') e];
      expect(DailyVerseResolver.resolve(f1, day2.add(const Duration(hours: 1)), fallback: VerseFallback.empty).verse, isNull);
      expect(DailyVerseResolver.resolve(f1, day1.add(const Duration(hours: 1))).verse!.id, 'a');
    });

    test('a gap keeps the last verse or shows nothing, as configured, and an expired verse is never "active"', () {
      final list = [v('a', 'F1', day1)];
      final later = day3.add(const Duration(hours: 1));
      final keep = DailyVerseResolver.resolve(list, later);
      expect(keep.verse!.id, 'a');
      expect(keep.source, VerseSource.fallbackLast);
      expect(DailyVerseResolver.resolve(list, later, fallback: VerseFallback.empty).verse, isNull);
      expect(list.first.isActiveAt(later), isFalse);
      expect(list.first.stateAt(later), VerseState.expired);
    });

    test('expiry and the next verse are reported for caches', () {
      final list = [v('a', 'F1', day1), v('b', 'F1', day2)];
      final r = DailyVerseResolver.resolve(list, day1.add(const Duration(hours: 2)));
      expect(r.expiresAt, day2);
      expect(r.next!.id, 'b');
    });

    test('overlapping live verses of the same family are detected, other families are ignored', () {
      final a = v('a', 'F1', day1);
      expect(DailyVerseResolver.conflictFor(v('n', 'F1', day1.add(const Duration(hours: 12))), [a])!.id, 'a');
      expect(DailyVerseResolver.conflictFor(v('n', 'F1', day2), [a]), isNull);
      expect(DailyVerseResolver.conflictFor(v('n', 'F2', day1), [a]), isNull);
      expect(DailyVerseResolver.conflictFor(v('n', 'F1', day1), [v('d', 'F1', day1, status: ContentStatus.draft)]), isNull);
    });

    test('the next free slot follows the last scheduled verse at a Cairo midnight', () {
      final next = DailyVerseResolver.nextFreeStart([v('a', 'F1', day1), v('b', 'F1', day2)], day1.add(const Duration(hours: 3)));
      expect(next, day3);
    });

    test('JSON round trip keeps the family and the period', () {
      final x = v('a', 'F1', day1, end: day2);
      final y = DailyVerse.fromJson(x.toJson())!;
      expect(y.familyId, 'F1');
      expect(y.startsAt, day1);
      expect(y.endsAt, day2);
      expect(DailyVerse.fromJson({'id': 'z'}), isNull); // no familyId: rejected
    });
  });
}
