import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/ranking.dart';

void main() {
  // Sunday 2026-12-13 12:00 Cairo.
  final now = CairoTime.fromWall(2026, 12, 13, 12);
  PointsTx tx(String id, String stu, int amt, DateTime at, {String fam = 'F1'}) => PointsTx(id: id, familyId: fam, studentId: stu, amount: amt, reason: 'r', at: at);

  group('period ranges (Cairo)', () {
    test('week starting Saturday contains Sunday and starts on the previous Saturday', () {
      final r = RankingEngine.range(Period.week, now, weekStartDay: DateTime.saturday);
      expect(r.start, CairoTime.fromWall(2026, 12, 12));
      expect(r.end, CairoTime.fromWall(2026, 12, 19));
    });
    test('week starting Sunday starts today', () {
      final r = RankingEngine.range(Period.week, now, weekStartDay: DateTime.sunday);
      expect(r.start, CairoTime.fromWall(2026, 12, 13));
    });
    test('month and previous month', () {
      final r = RankingEngine.range(Period.month, now);
      expect(r.start, CairoTime.fromWall(2026, 12, 1));
      expect(r.end, CairoTime.fromWall(2027, 1, 1));
      final p = RankingEngine.range(Period.month, now, back: 1);
      expect(p.start, CairoTime.fromWall(2026, 11, 1));
    });
    test('all time has no limits', () {
      expect(RankingEngine.range(Period.all, now).contains(DateTime.utc(2001)), true);
    });
  });

  group('ranking', () {
    final all = PeriodRange.allTime;
    test('orders by points and shares positions on a full tie', () {
      final t = DateTime.utc(2026, 12, 1);
      final b = RankingEngine.rank(studentIds: ['a', 'b', 'c', 'd'], range: all, txs: [tx('1', 'a', 50, t), tx('2', 'b', 30, t), tx('3', 'c', 30, t), tx('4', 'd', 10, t)]);
      expect([for (final e in b) e.studentId], ['a', 'b', 'c', 'd']);
      expect([for (final e in b) e.rank], [1, 2, 2, 4]);
    });
    test('tie on points: whoever reached it earlier ranks first', () {
      final b = RankingEngine.rank(studentIds: ['a', 'b'], range: all, txs: [tx('1', 'a', 40, DateTime.utc(2026, 12, 5)), tx('2', 'b', 40, DateTime.utc(2026, 12, 2))]);
      expect([for (final e in b) e.studentId], ['b', 'a']);
      expect([for (final e in b) e.rank], [1, 2]);
    });
    test('reversal lines net out', () {
      final t = DateTime.utc(2026, 12, 1);
      final b = RankingEngine.rank(studentIds: ['a', 'b'], range: all, txs: [tx('1', 'a', 50, t), tx('2', 'a', -50, t), tx('3', 'b', 5, t)]);
      expect(b.first.studentId, 'b');
    });
    test('students outside the list never appear (family isolation by input)', () {
      final t = DateTime.utc(2026, 12, 1);
      final b = RankingEngine.rank(studentIds: ['a'], range: all, txs: [tx('1', 'a', 5, t), tx('2', 'x', 500, t, fam: 'F2')]);
      expect(b.length, 1);
      expect(b.single.points, 5);
    });
    test('rank change against the previous period', () {
      final cur = RankingEngine.range(Period.week, now, weekStartDay: DateTime.saturday);
      final prev = RankingEngine.range(Period.week, now, weekStartDay: DateTime.saturday, back: 1);
      final inPrev = prev.start!.add(const Duration(hours: 5));
      final inCur = cur.start!.add(const Duration(hours: 5));
      final b = RankingEngine.rank(
        studentIds: ['a', 'b'],
        range: cur,
        previous: prev,
        txs: [tx('1', 'a', 30, inPrev), tx('2', 'b', 10, inPrev), tx('3', 'a', 5, inCur), tx('4', 'b', 40, inCur)],
      );
      expect(b.first.studentId, 'b');
      expect(b.first.change, 1); // 2nd → 1st
      expect(b.last.change, -1);
    });
    test('winners are the shared first places with points', () {
      final t = DateTime.utc(2026, 12, 1);
      final b = RankingEngine.rank(studentIds: ['a', 'b', 'c'], range: all, txs: [tx('1', 'a', 9, t), tx('2', 'b', 9, t)]);
      expect(RankingEngine.winners(b).length, 2);
    });
  });

  group('permissions defaults', () {
    test('student never manages', () {
      for (final a in GamiPerm.all) {
        expect(GamiPerm.defaultAllows('student', a), false);
      }
    });
    test('servant cannot delete or touch cross-family; assistant-secretary id works', () {
      expect(GamiPerm.defaultAllows('servant', GamiPerm.compDelete), false);
      expect(GamiPerm.defaultAllows('servant', GamiPerm.crossFamily), false);
      expect(GamiPerm.defaultAllows('assistant_secretary', GamiPerm.chApprove), true);
      expect(GamiPerm.defaultAllows('secretary', GamiPerm.lbGlobal), false);
      expect(GamiPerm.defaultAllows('admin', GamiPerm.crossFamily), true);
    });
    test('first action is view (catalog rule)', () {
      expect(GamiPerm.all.first, 'view');
    });
  });

  group('lifecycle', () {
    final start = DateTime.utc(2026, 12, 10);
    final end = DateTime.utc(2026, 12, 20);
    Competition comp(GStatus s) => Competition(id: 'C', familyId: 'F1', titleAr: 'م', start: start, end: end, status: s, createdAt: start);
    test('scheduled becomes active then completed', () {
      expect(comp(GStatus.scheduled).effectiveStatus(DateTime.utc(2026, 12, 9)), GStatus.scheduled);
      expect(comp(GStatus.scheduled).effectiveStatus(DateTime.utc(2026, 12, 11)), GStatus.active);
      expect(comp(GStatus.active).effectiveStatus(DateTime.utc(2026, 12, 21)), GStatus.completed);
    });
    test('paused / draft never auto-activate', () {
      expect(comp(GStatus.paused).effectiveStatus(DateTime.utc(2026, 12, 11)), GStatus.paused);
      expect(comp(GStatus.draft).effectiveStatus(DateTime.utc(2026, 12, 11)), GStatus.draft);
    });
    test('json round trip', () {
      final c = comp(GStatus.active);
      final back = Competition.fromJson(c.toJson());
      expect(back.id, 'C');
      expect(back.start, start);
      expect(back.status, GStatus.active);
      expect(back.familyId, 'F1');
    });
  });
}
