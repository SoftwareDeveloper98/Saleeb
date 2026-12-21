import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/seasons/domain/coptic_calendar.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_resolver.dart';

void eq(Object? a, Object? b, String what) => expect('$a', '$b', reason: what);

String d(DateTime x) => fmtDate(x);

List<SeasonDefinition> loadSeasons() => [
  for (final j in jsonDecode(File('test/fixtures/seasons/seasons.json').readAsStringSync()) as List)
    SeasonDefinition.fromJson(Map<String, dynamic>.from(j as Map)),
];

/// Pure calendar maths: no Flutter, no UI.
void main() {
  group('Coptic calendar', () {
    test('Orthodox Easter dates', () {
  // Easter (Orthodox, Gregorian date)
  for (final e in {2024: '2024-05-05', 2025: '2025-04-20', 2026: '2026-04-12', 2027: '2027-05-02', 2028: '2028-04-16', 2029: '2029-04-08', 2030: '2030-04-28', 2023: '2023-04-16'}.entries) {
    eq(d(CopticCalendar.orthodoxEaster(e.key)), e.value, 'easter ${e.key}');
  }
    });
    test('Coptic <-> Gregorian conversion', () {
  // Coptic <-> Gregorian
  eq(CopticCalendar.fromGregorian(DateTime.utc(2026, 9, 11)), const CopticDate(1743, 1, 1), '1 Thout 1743');
  eq(CopticCalendar.fromGregorian(DateTime.utc(2027, 9, 12)), const CopticDate(1744, 1, 1), '1 Thout 1744');
  eq(CopticCalendar.fromGregorian(DateTime.utc(2025, 9, 11)), const CopticDate(1742, 1, 1), '1 Thout 1742');
  eq(CopticCalendar.fromGregorian(DateTime.utc(2027, 1, 7)), const CopticDate(1743, 4, 29), '7 Jan 2027');
  eq(CopticCalendar.fromGregorian(DateTime.utc(2028, 1, 7)), const CopticDate(1744, 4, 28), '7 Jan 2028 = 28 Koiak');
  eq(d(CopticCalendar.toGregorian(const CopticDate(1742, 4, 29))), '2026-01-07', '29 Koiak 1742');
  for (var i = 0; i < 3000; i++) {
    final g = DateTime.utc(2020, 1, 1).add(Duration(days: i));
    eq(d(CopticCalendar.toGregorian(CopticCalendar.fromGregorian(g))), d(g), 'roundtrip');
  }
  eq(CopticCalendar.isLeapYear(1743), true, 'leap 1743');
  eq(CopticCalendar.daysInMonth(1743, 13), 6, 'nasie 1743');
    });
    test('Julian-anchored fixed feasts keep their Gregorian date', () {
  // Julian-anchored fixed feasts keep their Gregorian dates
  for (final y in [1742, 1743, 1744, 1745, 1746, 1747, 1748]) {
    final nativity = CopticCalendar.observedFixed(y, 4, 29);
    eq('${nativity.month}-${nativity.day}', '1-7', 'nativity $y -> $nativity');
    final fast = CopticCalendar.observedFixed(y, 3, 16);
    eq('${fast.month}-${fast.day}', '11-25', 'nat fast $y -> $fast');
    final epi = CopticCalendar.observedFixed(y, 5, 11);
    eq('${epi.month}-${epi.day}', '1-19', 'epiphany $y -> $epi');
    final ann = CopticCalendar.observedFixed(y, 7, 29);
    eq('${ann.month}-${ann.day}', '4-7', 'annunciation $y -> $ann');
    final pres = CopticCalendar.observedFixed(y, 6, 8);
    eq('${pres.month}-${pres.day}', '2-15', 'presentation $y -> $pres');
    final mary = CopticCalendar.observedFixed(y, 12, 1);
    eq('${mary.month}-${mary.day}', '8-7', 'st mary fast start $y -> $mary');
    final cross = CopticCalendar.observedFixed(y, 7, 10);
    eq('${cross.month}-${cross.day}', '3-19', 'cross $y -> $cross');
  }
  eq(d(CopticCalendar.observedFixed(1743, 1, 1, julianAnchored: false)), '2026-09-11', 'nayrouz 2026');
  eq(d(CopticCalendar.observedFixed(1744, 1, 1, julianAnchored: false)), '2027-09-12', 'nayrouz 2027');

    });
  });

  group('Season resolver', () {
    final seasons = loadSeasons();
    const none = SeasonSettings();
    final r = SeasonResolver(seasons: seasons, settings: none);
    String at(String date) => r.resolve(DateTime.parse(date)).season.id;

    test('2026-2028 calendar', () {
  // 2026 (Easter Apr 12): Lent Feb16-Apr3, Nineveh Feb2-4
  eq(at('2026-02-02'), 'nineveh_fast', '2026-02-02');
  eq(at('2026-02-04'), 'nineveh_fast', '2026-02-04');
  eq(at('2026-02-05'), 'nineveh_feast', '2026-02-05');
  eq(at('2026-02-10'), 'regular', '2026-02-10');
  eq(at('2026-02-15'), 'presentation', '2026-02-15 presentation');
  eq(at('2026-02-16'), 'great_lent', '2026-02-16');
  eq(at('2026-03-19'), 'cross_discovery', '2026-03-19');
  eq(at('2026-04-03'), 'great_lent', '2026-04-03');
  eq(at('2026-04-04'), 'palm_week', '2026-04-04');
  eq(at('2026-04-05'), 'palm_week', '2026-04-05');
  eq(at('2026-04-06'), 'holy_week', '2026-04-06');
  eq(at('2026-04-07'), 'holy_week', '2026-04-07 (annunciation inside Holy Week)');
  eq(at('2026-04-11'), 'holy_week', '2026-04-11');
  eq(at('2026-04-12'), 'easter', '2026-04-12');
  eq(at('2026-04-19'), 'easter', '2026-04-19');
  eq(at('2026-05-01'), 'resurrection_season', '2026-05-01');
  eq(at('2026-05-21'), 'ascension', '2026-05-21');
  eq(at('2026-05-31'), 'pentecost', '2026-05-31');
  eq(at('2026-06-01'), 'entry_egypt', '2026-06-01 (24 Bashans feast beats the fast)');
  eq(at('2026-06-02'), 'apostles_fast', '2026-06-02');
  eq(at('2026-07-11'), 'apostles_fast', '2026-07-11');
  eq(at('2026-07-12'), 'apostles_feast', '2026-07-12');
  eq(at('2026-08-07'), 'st_mary_fast', '2026-08-07');
  eq(at('2026-08-19'), 'transfiguration', '2026-08-19');
  eq(at('2026-08-21'), 'st_mary_fast', '2026-08-21');
  eq(at('2026-08-22'), 'assumption', '2026-08-22');
  eq(at('2026-09-11'), 'nayrouz', '2026-09-11');
  eq(at('2026-09-27'), 'cross_feast', '2026-09-27');
  eq(at('2026-11-24'), 'regular', '2026-11-24');
  eq(at('2026-11-25'), 'nativity_fast', '2026-11-25');
  eq(at('2026-12-11'), 'nativity_fast', '2026-12-11 (today)');
  eq(at('2027-01-06'), 'nativity_fast', '2027-01-06');
  eq(at('2027-01-07'), 'nativity_feast', '2027-01-07');
  eq(at('2027-01-18'), 'nativity_feast', '2027-01-18');
  eq(at('2027-01-19'), 'epiphany', '2027-01-19');
  eq(at('2027-01-21'), 'epiphany', '2027-01-21');
  eq(at('2027-01-22'), 'regular', '2027-01-22');
  // 2027: Easter May 2 -> Lent start Mar 8; Annunciation Apr 7 falls in Lent
  eq(at('2027-03-08'), 'great_lent', '2027-03-08');
  eq(at('2027-04-07'), 'annunciation', '2027-04-07 annunciation beats lent');
  // 2028 (Coptic leap shift): Nativity Jan 7, Nov 25 fast start
  eq(at('2028-01-07'), 'nativity_feast', '2028-01-07');
  eq(at('2027-11-25'), 'nativity_fast', '2027-11-25');
  eq(at('2027-11-24'), 'regular', '2027-11-24');
  // Year boundary: Dec 31 / Jan 1 inside Nativity Fast
  eq(at('2026-12-31'), 'nativity_fast', 'new year eve');
  eq(at('2027-01-01'), 'nativity_fast', 'new year');
    });

    test('overrides, schedules, auto off, Easter correction, disabled seasons', () {
  // Overrides / schedules / disable
  final ov = SeasonResolver(seasons: seasons, settings: SeasonSettings(override: SeasonOverride(seasonId: 'easter', until: DateTime.utc(2026, 12, 20))));
  eq(ov.resolve(DateTime.utc(2026, 12, 11)).season.id, 'easter', 'override active');
  eq(ov.resolve(DateTime.utc(2026, 12, 11)).source, SeasonSource.override, 'override src');
  eq(ov.resolve(DateTime.utc(2026, 12, 20)).season.id, 'easter', 'override last day');
  eq(ov.resolve(DateTime.utc(2026, 12, 21)).season.id, 'nativity_fast', 'override expired');
  final sch = SeasonResolver(seasons: seasons, settings: SeasonSettings(schedules: [SeasonSchedule(id: 's1', seasonId: 'epiphany', start: DateTime.utc(2026, 12, 1), end: DateTime.utc(2026, 12, 5))]));
  eq(sch.resolve(DateTime.utc(2026, 12, 3)).season.id, 'epiphany', 'schedule');
  eq(sch.resolve(DateTime.utc(2026, 12, 6)).season.id, 'nativity_fast', 'schedule ended');
  final off = SeasonResolver(seasons: seasons, settings: const SeasonSettings(autoEnabled: false));
  eq(off.resolve(DateTime.utc(2026, 12, 11)).season.id, 'regular', 'auto off');
  final ee = SeasonResolver(seasons: seasons, settings: SeasonSettings(easterOverrides: {2027: DateTime.utc(2027, 5, 9)}));
  eq(ee.resolve(DateTime.utc(2027, 5, 9)).season.id, 'easter', 'easter correction');
  eq(ee.resolve(DateTime.utc(2027, 3, 15)).season.id, 'great_lent', 'lent moved with easter');
  final disabled = SeasonResolver(seasons: [for (final s in seasons) s.id == 'great_lent' ? s.copyWith(enabled: false) : s], settings: none);
  eq(disabled.resolve(DateTime.utc(2026, 3, 1)).season.id, 'regular', 'disabled season');
  // alsoToday
  eq(r.resolve(DateTime.utc(2026, 4, 7)).alsoToday.map((e) => e.id).toList(), '[annunciation]', 'alsoToday');
    });

    test('every day of four years resolves', () {
      for (var i = 0; i < 365 * 4 + 1; i++) {
        final day = DateTime.utc(2026, 1, 1).add(Duration(days: i));
        expect(r.resolve(day).season.id, isNotEmpty);
      }
    });
  });
}
