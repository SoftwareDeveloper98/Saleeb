import 'package:saleeb_app/core/time/schedule_zone.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_engine.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

/// Pure scheduling / state rules. No I/O, no clock of its own: every function
/// takes `now`, so the same code runs in tests, the mock repository and (as
/// the specification) on the backend.
abstract final class HotCampaignEngine {
  static const _searchDays = 400;

  static String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static bool _dayMatches(HotRecurrence r, DateTime day) {
    final key = ymd(day);
    if (r.skipDates.contains(key)) return false;
    if (r.from != null && key.compareTo(r.from!) < 0) return false;
    if (r.to != null && key.compareTo(r.to!) > 0) return false;
    return switch (r.kind) {
      HotRecurrenceKind.none => false,
      HotRecurrenceKind.daily => true,
      HotRecurrenceKind.weekdays => r.weekdays.contains(day.weekday),
      HotRecurrenceKind.dates => r.dates.contains(key),
    };
  }

  /// Every run whose `[start, end)` intersects `[from, to)`, in order.
  /// One-off campaigns have at most one run.
  static Iterable<HotWindow> windows(HotCampaign c, DateTime from, DateTime to) sync* {
    final s = c.schedule;
    final len = s.runLength;
    if (len <= Duration.zero) return;
    final f = from.toUtc();
    final t = to.toUtc();
    if (!s.recurrence.isRecurring) {
      final start = s.startAt;
      if (start == null) return;
      final w = HotWindow(start, start.add(len));
      if (w.end.isAfter(f) && w.start.isBefore(t)) yield w;
      return;
    }
    final zone = ScheduleZones.byId(s.zoneId);
    final times = <({int h, int m})>[
      for (final x in s.recurrence.times) ?HotRecurrence.parseTime(x),
    ]..sort((a, b) => (a.h * 60 + a.m).compareTo(b.h * 60 + b.m));
    if (times.isEmpty) return;
    // Start one run-length (rounded up to whole days) + 1 day earlier so a run
    // that began yesterday and is still going is found.
    final back = Duration(days: len.inDays + 1);
    var day = zone.toWall(f.subtract(back));
    day = DateTime.utc(day.year, day.month, day.day);
    final last = zone.toWall(t);
    final lastDay = DateTime.utc(last.year, last.month, last.day);
    final out = <HotWindow>[];
    while (!day.isAfter(lastDay)) {
      if (_dayMatches(s.recurrence, day)) {
        for (final tm in times) {
          final start = zone.toUtc(day.year, day.month, day.day, tm.h, tm.m);
          final w = HotWindow(start, start.add(len));
          if (w.end.isAfter(f) && w.start.isBefore(t)) out.add(w);
        }
      }
      day = DateTime.utc(day.year, day.month, day.day + 1);
    }
    out.sort((a, b) => a.start.compareTo(b.start));
    yield* out;
  }

  /// The run active at [now] (half-open), if any. With overlapping runs the
  /// one that started last wins.
  static HotWindow? current(HotCampaign c, DateTime now) {
    final n = now.toUtc();
    HotWindow? best;
    for (final w in windows(c, n, n.add(const Duration(seconds: 1)))) {
      if (w.contains(n) && (best == null || w.start.isAfter(best.start))) best = w;
    }
    return best;
  }

  /// The first run that starts after [now].
  static HotWindow? next(HotCampaign c, DateTime now) {
    final n = now.toUtc();
    final s = c.schedule;
    if (!s.recurrence.isRecurring) {
      final st = s.startAt;
      if (st == null || !st.isAfter(n)) return null;
      return windows(c, n, st.add(const Duration(seconds: 1))).firstOrNull;
    }
    // Look ahead in chunks so a daily campaign costs one small query.
    var from = n;
    for (var i = 0; i < 1 + _searchDays ~/ 30; i++) {
      final to = from.add(const Duration(days: 30));
      for (final w in windows(c, from, to)) {
        if (w.start.isAfter(n)) return w;
      }
      from = to;
    }
    return null;
  }

  /// The most recent run that has finished.
  static HotWindow? lastEnded(HotCampaign c, DateTime now, {int lookbackDays = 60}) {
    final n = now.toUtc();
    HotWindow? best;
    for (final w in windows(c, n.subtract(Duration(days: lookbackDays)), n)) {
      if (!w.end.isAfter(n) && (best == null || w.end.isAfter(best.end))) best = w;
    }
    return best;
  }

  static HotPhase phase(HotCampaign c, DateTime now) {
    if (c.lifecycle == HotLifecycle.archived) return HotPhase.archived;
    if (c.lifecycle == HotLifecycle.draft) return HotPhase.draft;
    if (!c.enabled) return HotPhase.disabled;
    if (c.lifecycle == HotLifecycle.paused || c.schedule.recurrence.paused) return HotPhase.paused;
    if (current(c, now) != null) return HotPhase.active;
    if (next(c, now) != null) return HotPhase.scheduled;
    return HotPhase.ended;
  }

  /// The view a user-facing screen shows at [now] (also the shape a backend
  /// returns).
  static HotCampaignView view(HotCampaign c, DateTime now) {
    final p = phase(c, now);
    final w = switch (p) {
      HotPhase.active => current(c, now),
      HotPhase.scheduled || HotPhase.paused => next(c, now),
      _ => null,
    };
    return HotCampaignView(campaign: c, phase: p, window: w, serverTime: now.toUtc());
  }

  /// The next instant at which [c]'s state changes, so a UI can wake up
  /// exactly then instead of polling.
  static DateTime? nextBoundary(HotCampaign c, DateTime now) {
    final v = view(c, now);
    return switch (v.phase) {
      HotPhase.active => v.window?.end,
      HotPhase.scheduled => v.window?.start,
      _ => null,
    };
  }

  /// Priority rule when several campaigns are active: highest `priority`;
  /// then the one that ends soonest; then lowest id.
  static HotCampaignView? best(Iterable<HotCampaignView> views) {
    final active = [for (final v in views) if (v.isActive && v.window != null) v];
    if (active.isEmpty) return null;
    active.sort((a, b) {
      final p = b.campaign.priority.compareTo(a.campaign.priority);
      if (p != 0) return p;
      final e = a.window!.end.compareTo(b.window!.end);
      if (e != 0) return e;
      return a.campaign.id.compareTo(b.campaign.id);
    });
    return active.first;
  }

  /// After a run of a campaign configured with `endBehavior: normal`, the
  /// widget stays for this long as a plain (not HOT) wheel shortcut.
  static const normalLinger = Duration(minutes: 30);

  /// End of the linger period when [c] ended recently and wants a normal
  /// shortcut; null otherwise.
  static DateTime? lingerUntil(HotCampaign c, DateTime now) {
    if (c.appearance.endBehavior != 'normal' || c.lifecycle != HotLifecycle.published || !c.enabled) return null;
    final last = lastEnded(c, now, lookbackDays: 1);
    if (last == null || current(c, now) != null) return null;
    final until = last.end.add(normalLinger);
    return until.isAfter(now) ? until : null;
  }

  /// "Coming soon" teaser: the scheduled campaign that starts first, among
  /// those that allow a teaser.
  static HotCampaignView? teaser(Iterable<HotCampaignView> views) {
    final l = [for (final v in views) if (v.phase == HotPhase.scheduled && v.window != null && v.campaign.appearance.showTeaser) v];
    if (l.isEmpty) return null;
    l.sort((a, b) => a.window!.start.compareTo(b.window!.start));
    return l.first;
  }

  /// `hh:mm:ss` (or `mm:ss` under an hour). Floors, so a 1-minute run reads
  /// `00:59` on its first second and `00:00` is shown only at the very end.
  static String formatRemaining(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '${two(h)}:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
  }

  /// The wheel a campaign plays on, built from the **existing** wheel model
  /// so the existing engine (validation, draw, eligibility) does the work.
  static LuckyWheel effectiveWheel(HotCampaign c, LuckyWheel? base) => LuckyWheel(
    id: hotWheelId(c.id),
    familyId: c.familyId,
    nameAr: c.titleAr.isNotEmpty ? c.titleAr : c.nameAr,
    nameEn: c.titleEn.isNotEmpty ? c.titleEn : c.nameEn,
    descriptionAr: c.descriptionAr,
    descriptionEn: c.descriptionEn,
    enabled: true,
    published: true,
    rules: WheelRules(spinsPerStudent: c.eligibility.spinsAllowed, minPoints: c.eligibility.minPoints),
    style: base?.style ?? const WheelStyle(),
    seasonSkins: base?.seasonSkins ?? const {},
    prizes: c.prizes.ownPrizes ? c.prizes.prizes : (base?.prizes ?? const []),
  );

  /// Validation error keys (`hot.v.*` translation keys). Empty = valid.
  static List<String> validate(HotCampaign c, {LuckyWheel? base}) {
    final e = <String>[];
    if (c.nameAr.trim().isEmpty && c.nameEn.trim().isEmpty) e.add('hot.v.name');
    if (c.familyId.isEmpty) e.add('lw.v.family');
    if (base != null && !c.prizes.ownPrizes && base.familyId != c.familyId) e.add('lw.v.baseFamily');
    final s = c.schedule;
    final rec = s.recurrence;
    if (!ScheduleZones.all.any((z) => z.id == s.zoneId)) e.add('hot.v.zone');
    final needsDuration = rec.isRecurring || s.useDuration;
    if (needsDuration && !s.duration.valid) e.add('hot.v.duration');
    if (!rec.isRecurring) {
      if (s.startAt == null) {
        e.add('hot.v.start');
      } else if (!s.useDuration) {
        if (s.endAt == null) {
          e.add('hot.v.endMissing');
        } else if (!s.endAt!.isAfter(s.startAt!)) {
          e.add('hot.v.endBeforeStart');
        } else if (s.endAt!.difference(s.startAt!) > HotDuration.maxDuration) {
          e.add('hot.v.duration');
        }
      }
    } else {
      final times = [for (final t in rec.times) HotRecurrence.parseTime(t)];
      if (rec.times.isEmpty) e.add('hot.v.times');
      if (times.any((t) => t == null)) e.add('hot.v.timeFormat');
      if (rec.kind == HotRecurrenceKind.weekdays && rec.weekdays.isEmpty) e.add('hot.v.weekdays');
      if (rec.kind == HotRecurrenceKind.dates && rec.dates.isEmpty) e.add('hot.v.dates');
      if (rec.from != null && rec.to != null && rec.from!.compareTo(rec.to!) > 0) e.add('hot.v.recRange');
      if (s.duration.valid && times.every((t) => t != null) && times.isNotEmpty) {
        final mins = [for (final t in times) t!.h * 60 + t.m]..sort();
        final run = s.duration.duration.inMinutes;
        var bad = false;
        for (var i = 1; i < mins.length; i++) {
          if (mins[i] - mins[i - 1] < run) bad = true;
        }
        if (rec.kind == HotRecurrenceKind.daily) {
          final wrap = 1440 - mins.last + mins.first;
          if (wrap < run) bad = true;
        } else if (run > 1440) {
          bad = true;
        }
        if (bad) e.add('hot.v.overlap');
      }
    }
    final el = c.eligibility;
    if (el.spinsAllowed < 1 || el.spinsPerRun < 0 || el.extraSpins < 0) e.add('hot.v.spins');
    if (el.minPoints < 0 || el.cooldownMinutes < 0 || (el.maxWinsPerUser != null && el.maxWinsPerUser! < 1)) e.add('hot.v.limits');
    if (c.prizes.ownPrizes) {
      final w = effectiveWheel(c, base);
      if (c.prizes.prizes.isEmpty || !WheelEngine.validate(w).valid) e.add('hot.v.prizes');
    } else if (base == null) {
      e.add('hot.v.baseWheel');
    } else if (!WheelEngine.validate(base).valid) {
      e.add('hot.v.prizes');
    }
    if (c.appearance.badgeText.length > 12) e.add('hot.v.badge');
    for (final n in c.notifications) {
      if (!n.enabled) continue;
      if (n.titleAr.trim().isEmpty && n.titleEn.trim().isEmpty) e.add('hot.v.notifText');
      if ((n.event == HotNotifyEvent.beforeStart || n.event == HotNotifyEvent.beforeEnd) && n.offsetMinutes <= 0) e.add('hot.v.notifOffset');
    }
    return e.toSet().toList();
  }

  /// Two campaigns conflict when they belong to the SAME family, would be
  /// active together within [horizon] and have the same priority (so "which
  /// one shows" would be decided by the tie-breaker alone). Different
  /// priorities are the explicit rule that allows overlapping. Campaigns of
  /// different families never conflict: they are independent.
  static bool conflicts(HotCampaign a, HotCampaign b, DateTime now, {Duration horizon = const Duration(days: 14)}) {
    if (a.id == b.id || a.familyId != b.familyId || a.priority != b.priority) return false;
    if (!(a.audience.everyone || b.audience.everyone || _intersect(a.audience, b.audience))) return false;
    final end = now.add(horizon);
    final wa = windows(a, now, end).toList();
    for (final y in windows(b, now, end)) {
      if (wa.any((x) => x.overlaps(y))) return true;
    }
    return false;
  }

  static bool _intersect(HotAudience a, HotAudience b) => a.gradeIds.any(b.gradeIds.contains) || a.userIds.any(b.userIds.contains);
}
