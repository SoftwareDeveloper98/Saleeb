import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/time/schedule_zone.dart';
import 'package:saleeb_app/core/time/trusted_clock.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_engine.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

WheelPrize prize(String id, {double w = 1, String cat = 'points'}) => WheelPrize(id: id, nameAr: id, nameEn: id, category: cat, weight: w, value: 5);

final base = LuckyWheel(id: 'W1', familyId: 'FAM-001', nameAr: 'عجلة', nameEn: 'Wheel', prizes: [prize('a'), prize('b', cat: 'none')]);

HotCampaign once(DateTime start, HotDuration d, {HotLifecycle life = HotLifecycle.published, int priority = 0, String id = 'c1'}) => HotCampaign(
  id: id,
  familyId: 'FAM-001',
  nameEn: 'T',
  lifecycle: life,
  priority: priority,
  schedule: HotSchedule(startAt: start, duration: d),
  prizes: const HotPrizeConfig(baseWheelId: 'W1'),
);

HotCampaign daily(List<String> times, HotDuration d, {HotRecurrenceKind kind = HotRecurrenceKind.daily, List<int> weekdays = const [], String? from, String? to}) => HotCampaign(
  id: 'r',
  familyId: 'FAM-001',
  nameEn: 'R',
  lifecycle: HotLifecycle.published,
  schedule: HotSchedule(duration: d, recurrence: HotRecurrence(kind: kind, times: times, weekdays: weekdays, from: from, to: to)),
  prizes: const HotPrizeConfig(baseWheelId: 'W1'),
);

void main() {
  const cairo = ScheduleZones.cairo;

  test('1-minute campaign lasts exactly 60 seconds (half-open window)', () {
    final start = DateTime.utc(2026, 12, 10, 18, 0); // 20:00 Cairo (UTC+2 in winter)
    expect(cairo.toUtc(2026, 12, 10, 20, 0), start);
    final c = once(start, const HotDuration.minutes(1));
    expect(HotCampaignEngine.phase(c, start.subtract(const Duration(seconds: 1))), HotPhase.scheduled);
    expect(HotCampaignEngine.phase(c, start), HotPhase.active);
    expect(HotCampaignEngine.phase(c, start.add(const Duration(seconds: 59, milliseconds: 999))), HotPhase.active);
    expect(HotCampaignEngine.phase(c, start.add(const Duration(minutes: 1))), HotPhase.ended);
    expect(HotCampaignEngine.nextBoundary(c, start.subtract(const Duration(minutes: 5))), start);
    expect(HotCampaignEngine.nextBoundary(c, start.add(const Duration(seconds: 10))), start.add(const Duration(minutes: 1)));
  });

  test('any duration: 5 min, 15 min, 1 h, 3 h, custom 7 min and 90 min', () {
    final s = DateTime.utc(2026, 1, 1, 10);
    for (final d in const [HotDuration.minutes(5), HotDuration.minutes(15), HotDuration.hours(1), HotDuration.hours(3), HotDuration.minutes(7), HotDuration.minutes(90)]) {
      final c = once(s, d);
      final w = HotCampaignEngine.current(c, s)!;
      expect(w.length, d.duration);
      expect(HotCampaignEngine.phase(c, s.add(d.duration - const Duration(seconds: 1))), HotPhase.active);
      expect(HotCampaignEngine.phase(c, s.add(d.duration)), HotPhase.ended);
    }
    expect(const HotDuration.minutes(0).valid, isFalse);
    expect(const HotDuration.hours(24 * 31).valid, isFalse);
  });

  test('explicit end time instead of a duration', () {
    final s = DateTime.utc(2026, 1, 1, 10);
    final c = once(s, const HotDuration.hours(1)).copyWith(schedule: HotSchedule(startAt: s, endAt: s.add(const Duration(minutes: 42)), useDuration: false));
    expect(HotCampaignEngine.current(c, s)!.length, const Duration(minutes: 42));
  });

  test('lifecycle: draft, paused, archived, disabled never become active', () {
    final s = DateTime.utc(2026, 1, 1, 10);
    final now = s.add(const Duration(minutes: 1));
    expect(HotCampaignEngine.phase(once(s, const HotDuration.hours(1), life: HotLifecycle.draft), now), HotPhase.draft);
    expect(HotCampaignEngine.phase(once(s, const HotDuration.hours(1), life: HotLifecycle.paused), now), HotPhase.paused);
    expect(HotCampaignEngine.phase(once(s, const HotDuration.hours(1), life: HotLifecycle.archived), now), HotPhase.archived);
    expect(HotCampaignEngine.phase(once(s, const HotDuration.hours(1)).copyWith(enabled: false), now), HotPhase.disabled);
    expect(HotCampaignEngine.phase(once(s, const HotDuration.hours(1)), now), HotPhase.active);
  });

  test('daily recurrence with several times; Cairo wall clock in winter', () {
    final c = daily(['09:00', '21:30'], const HotDuration.minutes(10));
    // 21:30 Cairo = 19:30 UTC in December
    final at = DateTime.utc(2026, 12, 12, 19, 35);
    expect(HotCampaignEngine.phase(c, at), HotPhase.active);
    expect(HotCampaignEngine.current(c, at)!.start, DateTime.utc(2026, 12, 12, 19, 30));
    expect(HotCampaignEngine.phase(c, DateTime.utc(2026, 12, 12, 19, 40)), HotPhase.scheduled);
    expect(HotCampaignEngine.next(c, DateTime.utc(2026, 12, 12, 19, 40))!.start, DateTime.utc(2026, 12, 13, 7, 0));
  });

  test('selected weekdays only (Thu=4, Fri=5)', () {
    final c = daily(['20:00'], const HotDuration.hours(1), kind: HotRecurrenceKind.weekdays, weekdays: [4, 5]);
    expect(HotCampaignEngine.phase(c, DateTime.utc(2026, 12, 10, 18, 30)), HotPhase.active); // Thursday
    expect(HotCampaignEngine.phase(c, DateTime.utc(2026, 12, 11, 18, 30)), HotPhase.active); // Friday
    expect(HotCampaignEngine.phase(c, DateTime.utc(2026, 12, 12, 18, 30)), HotPhase.scheduled); // Saturday
    expect(HotCampaignEngine.next(c, DateTime.utc(2026, 12, 12, 18, 30))!.start, DateTime.utc(2026, 12, 17, 18, 0));
  });

  test('specific dates, recurrence bounds, skip dates and pause', () {
    final dates = daily(['12:00'], const HotDuration.minutes(5), kind: HotRecurrenceKind.dates).copyWith(
      schedule: HotSchedule(duration: const HotDuration.minutes(5), recurrence: const HotRecurrence(kind: HotRecurrenceKind.dates, dates: ['2026-12-25'], times: ['12:00'])),
    );
    expect(HotCampaignEngine.phase(dates, DateTime.utc(2026, 12, 25, 10, 2)), HotPhase.active);
    expect(HotCampaignEngine.phase(dates, DateTime.utc(2026, 12, 24, 10, 2)), HotPhase.scheduled);
    expect(HotCampaignEngine.phase(dates, DateTime.utc(2026, 12, 26, 10, 2)), HotPhase.ended);

    final bounded = daily(['12:00'], const HotDuration.minutes(5), from: '2026-12-20', to: '2026-12-22');
    expect(HotCampaignEngine.phase(bounded, DateTime.utc(2026, 12, 19, 10, 2)), HotPhase.scheduled);
    expect(HotCampaignEngine.phase(bounded, DateTime.utc(2026, 12, 21, 10, 2)), HotPhase.active);
    expect(HotCampaignEngine.phase(bounded, DateTime.utc(2026, 12, 23, 10, 2)), HotPhase.ended);

    final skipped = bounded.copyWith(schedule: bounded.schedule.copyWith(recurrence: bounded.schedule.recurrence.copyWith(skipDates: ['2026-12-21'])));
    expect(HotCampaignEngine.phase(skipped, DateTime.utc(2026, 12, 21, 10, 2)), HotPhase.scheduled);

    final paused = bounded.copyWith(schedule: bounded.schedule.copyWith(recurrence: bounded.schedule.recurrence.copyWith(paused: true)));
    expect(HotCampaignEngine.phase(paused, DateTime.utc(2026, 12, 21, 10, 2)), HotPhase.paused);
  });

  test('a run that started yesterday and crosses midnight is found', () {
    final c = daily(['23:30'], const HotDuration.hours(2));
    // 23:30 Cairo Dec 10 = 21:30 UTC; ends 23:30 UTC; at 22:30 UTC still active
    expect(HotCampaignEngine.phase(c, DateTime.utc(2026, 12, 10, 22, 30)), HotPhase.active);
    expect(HotCampaignEngine.current(c, DateTime.utc(2026, 12, 10, 22, 30))!.start, DateTime.utc(2026, 12, 10, 21, 30));
  });

  test('Cairo daylight saving: offsets and exact durations across the change', () {
    // 2026: DST starts Fri 24 Apr 00:00 (UTC 22:00 Thu 23 Apr), ends Thu 29 Oct 24:00 (21:00 UTC)
    final r = CairoZone.dstRange(2026)!;
    expect(r.start, DateTime.utc(2026, 4, 23, 22));
    expect(r.end, DateTime.utc(2026, 10, 29, 21));
    expect(cairo.offsetAt(DateTime.utc(2026, 4, 23, 21, 59)), const Duration(hours: 2));
    expect(cairo.offsetAt(DateTime.utc(2026, 4, 23, 22)), const Duration(hours: 3));
    expect(cairo.offsetAt(DateTime.utc(2026, 7, 1)), const Duration(hours: 3));
    expect(cairo.offsetAt(DateTime.utc(2026, 10, 29, 21)), const Duration(hours: 2));
    // 20:00 wall time: 18:00 UTC in winter, 17:00 UTC in summer.
    expect(cairo.toUtc(2026, 1, 15, 20, 0), DateTime.utc(2026, 1, 15, 18));
    expect(cairo.toUtc(2026, 7, 15, 20, 0), DateTime.utc(2026, 7, 15, 17));
    final c = daily(['20:00'], const HotDuration.minutes(1));
    expect(HotCampaignEngine.current(c, DateTime.utc(2026, 7, 15, 17, 0, 30))!.length, const Duration(minutes: 1));
    expect(HotCampaignEngine.phase(c, DateTime.utc(2026, 7, 15, 18, 0, 30)), HotPhase.scheduled); // winter time no longer applies
    // a wall time that does not exist (00:30 on the DST-start Friday) lands just after the jump
    expect(cairo.toUtc(2026, 4, 24, 0, 30), DateTime.utc(2026, 4, 23, 22, 30));
    // the repeated hour (23:30 on the DST-end Thursday) resolves to its first occurrence
    expect(cairo.toUtc(2026, 10, 29, 23, 30), DateTime.utc(2026, 10, 29, 20, 30));
  });

  test('priority rule: highest priority, then ends soonest, then id', () {
    final s = DateTime.utc(2026, 1, 1, 10);
    final now = s.add(const Duration(minutes: 1));
    final a = once(s, const HotDuration.hours(2), id: 'a', priority: 1);
    final b = once(s, const HotDuration.hours(1), id: 'b', priority: 1);
    final c = once(s, const HotDuration.hours(5), id: 'c', priority: 5);
    final d = once(s, const HotDuration.hours(1), id: 'd', priority: 1, life: HotLifecycle.paused);
    List<HotCampaignView> views(List<HotCampaign> l) => [for (final x in l) HotCampaignEngine.view(x, now)];
    expect(HotCampaignEngine.best(views([a, b]))!.campaign.id, 'b');
    expect(HotCampaignEngine.best(views([a, b, c]))!.campaign.id, 'c');
    expect(HotCampaignEngine.best(views([d]))?.campaign.id, isNull);
    expect(HotCampaignEngine.conflicts(a, b, now), isTrue);
    expect(HotCampaignEngine.conflicts(a, c, now), isFalse);
    // The same schedule in ANOTHER family is independent, never a conflict.
    expect(HotCampaignEngine.conflicts(a, b.copyWith(familyId: 'FAM-002'), now), isFalse);
  });

  test('countdown text and view JSON round trip', () {
    expect(HotCampaignEngine.formatRemaining(const Duration(seconds: 59, milliseconds: 900)), '00:59');
    expect(HotCampaignEngine.formatRemaining(const Duration(minutes: 4, seconds: 59)), '04:59');
    expect(HotCampaignEngine.formatRemaining(const Duration(minutes: 14, seconds: 59)), '14:59');
    expect(HotCampaignEngine.formatRemaining(const Duration(hours: 1, minutes: 2, seconds: 3)), '01:02:03');
    expect(HotCampaignEngine.formatRemaining(const Duration(seconds: -4)), '00:00');
    final s = DateTime.utc(2026, 1, 1, 10);
    final v = HotCampaignEngine.view(once(s, const HotDuration.minutes(5)), s.add(const Duration(minutes: 1)));
    final back = HotCampaignView.fromJson(v.toJson());
    expect(back.phase, HotPhase.active);
    expect(back.window, v.window);
    expect(back.campaign.schedule.duration, const HotDuration.minutes(5));
    expect(back.activeAt(s.add(const Duration(minutes: 5))), isFalse);
    expect(back.activeAt(s.add(const Duration(minutes: 4, seconds: 59))), isTrue);
  });

  test('validation', () {
    final s = DateTime.utc(2026, 1, 1, 10);
    List<String> v(HotCampaign c) => HotCampaignEngine.validate(c, base: base);
    expect(v(once(s, const HotDuration.minutes(1))), isEmpty);
    expect(v(once(s, const HotDuration.minutes(0))), contains('hot.v.duration'));
    expect(v(once(s, const HotDuration.minutes(1)).copyWith(nameEn: '')), contains('hot.v.name'));
    final badEnd = once(s, const HotDuration.minutes(1)).copyWith(schedule: HotSchedule(startAt: s, endAt: s, useDuration: false));
    expect(v(badEnd), contains('hot.v.endBeforeStart'));
    expect(v(daily(['20:00', '20:30'], const HotDuration.hours(1))), contains('hot.v.overlap'));
    expect(v(daily(['20:00'], const HotDuration.hours(25))), contains('hot.v.overlap'));
    expect(v(daily(['25:00'], const HotDuration.hours(1))), contains('hot.v.timeFormat'));
    expect(v(daily([], const HotDuration.hours(1))), contains('hot.v.times'));
    expect(v(daily(['20:00'], const HotDuration.hours(1), kind: HotRecurrenceKind.weekdays)), contains('hot.v.weekdays'));
    expect(v(daily(['20:00'], const HotDuration.hours(1))), isEmpty);
    expect(HotCampaignEngine.validate(once(s, const HotDuration.minutes(1))), contains('hot.v.baseWheel'));
    // A campaign needs a family, and a borrowed wheel must be of the same family.
    expect(HotCampaignEngine.validate(once(s, const HotDuration.minutes(1)).copyWith(familyId: ''), base: base), contains('lw.v.family'));
    expect(HotCampaignEngine.validate(once(s, const HotDuration.minutes(1)).copyWith(familyId: 'FAM-002'), base: base), contains('lw.v.baseFamily'));
    final own = once(s, const HotDuration.minutes(1)).copyWith(prizes: const HotPrizeConfig(source: 'campaign'));
    expect(v(own), contains('hot.v.prizes'));
    expect(v(own.copyWith(prizes: HotPrizeConfig(source: 'campaign', prizes: [prize('x')]))), isEmpty);
    expect(v(once(s, const HotDuration.minutes(1)).copyWith(notifications: const [HotNotification(id: 'n', event: HotNotifyEvent.beforeStart)])), contains('hot.v.notifText'));
  });

  test('effective wheel reuses the existing wheel and keeps the normal wheel untouched', () {
    final s = DateTime.utc(2026, 1, 1, 10);
    final c = once(s, const HotDuration.minutes(1)).copyWith(eligibility: const HotEligibility(spinsPerRun: 2, extraSpins: 1, minPoints: 10));
    final w = HotCampaignEngine.effectiveWheel(c, base);
    expect(w.id, 'hot:c1');
    expect(isHotWheelId(w.id), isTrue);
    expect(hotCampaignIdOf(w.id), 'c1');
    expect(w.prizes.map((p) => p.id).join(','), 'a,b');
    expect(w.rules.spinsPerStudent, 3);
    expect(w.rules.minPoints, 10);
    expect(base.id, 'W1');
    final own = HotCampaignEngine.effectiveWheel(c.copyWith(prizes: HotPrizeConfig(source: 'campaign', prizes: [prize('z')])), base);
    expect(own.prizes.map((p) => p.id).join(','), 'z');
  });

  test('audience: empty = everyone, union of lists, exclusion wins', () {
    const all = HotAudience();
    expect(all.includes(userId: 'u1'), isTrue);
    const some = HotAudience(gradeIds: ['G1'], familyIds: ['F2'], userIds: ['u9'], excludeUserIds: ['u3']);
    expect(some.includes(userId: 'u1', gradeId: 'G1'), isTrue);
    expect(some.includes(userId: 'u1', familyId: 'F2'), isTrue);
    expect(some.includes(userId: 'u9'), isTrue);
    expect(some.includes(userId: 'u1', gradeId: 'G2', familyId: 'F1'), isFalse);
    expect(some.includes(userId: 'u3', gradeId: 'G1'), isFalse);
  });

  test('trusted clock ignores device clock changes and sleeping', () {
    var device = DateTime.utc(2026, 1, 1, 10);
    var mono = Duration.zero;
    final clock = TrustedClock(deviceNow: () => device, monotonic: () => mono);
    clock.sync(DateTime.utc(2026, 1, 1, 10)); // server says 10:00
    mono += const Duration(seconds: 30);
    expect(clock.now(), DateTime.utc(2026, 1, 1, 10, 0, 30));
    device = DateTime.utc(2026, 1, 1, 14); // user moves the device clock 4 hours ahead
    expect(clock.now(), DateTime.utc(2026, 1, 1, 10, 0, 30)); // unchanged
    expect(clock.deviceClockSuspicious, isTrue);
    clock.sync(DateTime.utc(2026, 1, 1, 10, 1)); // server re-sync
    expect(clock.now(), DateTime.utc(2026, 1, 1, 10, 1));
  });

  test('widget visibility follows the clock only: restart, background and tab changes recompute the same answer', () {
    final c = once(DateTime.utc(2026, 5, 1, 10), const HotDuration.minutes(5));
    HotCampaignView at(DateTime t) => HotCampaignEngine.view(c, t);
    // A fresh engine call (app restart / resume / tab switch) has no memory.
    expect(at(DateTime.utc(2026, 5, 1, 9, 59, 59)).activeAt(DateTime.utc(2026, 5, 1, 9, 59, 59)), isFalse);
    expect(at(DateTime.utc(2026, 5, 1, 10)).activeAt(DateTime.utc(2026, 5, 1, 10)), isTrue);
    expect(at(DateTime.utc(2026, 5, 1, 10, 4, 59)).activeAt(DateTime.utc(2026, 5, 1, 10, 4, 59)), isTrue);
    expect(at(DateTime.utc(2026, 5, 1, 10, 5)).activeAt(DateTime.utc(2026, 5, 1, 10, 5)), isFalse);
    // A view computed earlier is not trusted later: activeAt re-checks the end.
    final early = at(DateTime.utc(2026, 5, 1, 10, 1));
    expect(early.activeAt(DateTime.utc(2026, 5, 1, 10, 6)), isFalse);
  });

  test('backgrounded during a 1-minute campaign: back after it ended -> gone, back inside -> still there', () {
    final c = once(DateTime.utc(2026, 5, 1, 10), const HotDuration.minutes(1));
    expect(HotCampaignEngine.view(c, DateTime.utc(2026, 5, 1, 10, 0, 30)).phase, HotPhase.active);
    expect(HotCampaignEngine.view(c, DateTime.utc(2026, 5, 1, 10, 1, 30)).phase, HotPhase.ended);
    expect(HotCampaignEngine.nextBoundary(c, DateTime.utc(2026, 5, 1, 10, 0, 30)), DateTime.utc(2026, 5, 1, 10, 1));
  });

  test('next change is the exact boundary so no polling timer decides visibility', () {
    final c = once(DateTime.utc(2026, 5, 1, 10), const HotDuration.minutes(15));
    expect(HotCampaignEngine.nextBoundary(c, DateTime.utc(2026, 5, 1, 9)), DateTime.utc(2026, 5, 1, 10));
    expect(HotCampaignEngine.nextBoundary(c, DateTime.utc(2026, 5, 1, 10, 1)), DateTime.utc(2026, 5, 1, 10, 15));
    expect(HotCampaignEngine.nextBoundary(c, DateTime.utc(2026, 5, 1, 11)), isNull);
  });

  test('performance: 500 campaigns resolve in well under a second', () {
    final list = [for (var i = 0; i < 500; i++) daily(['09:00', '12:00', '21:00'], const HotDuration.minutes(5))];
    final t0 = DateTime.now();
    final now = DateTime.utc(2026, 5, 1, 10);
    final views = [for (final c in list) HotCampaignEngine.view(c, now)];
    HotCampaignEngine.best(views);
    expect(DateTime.now().difference(t0).inMilliseconds < 1000, isTrue);
  });
}
