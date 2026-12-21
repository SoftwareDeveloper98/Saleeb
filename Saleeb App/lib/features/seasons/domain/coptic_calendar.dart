/// Coptic Orthodox calendar maths. Pure Dart (no Flutter): fully unit-testable.
///
/// Sources the rules follow (see docs/SEASONS.md):
///  * Coptic calendar: 13 months (12 × 30 days + Nasie of 5/6 days), epoch
///    29 Aug 284 (Julian); a Coptic year `y` is a leap year when `y % 4 == 3`
///    (its Nasie has 6 days, the year before a Julian/Gregorian leap year).
///  * Easter: the Julian-calendar computus (Meeus) converted to the
///    Gregorian calendar, as the Coptic Orthodox Church reckons it.
///  * Church practice: feasts that fall between September and February keep
///    their Julian-fixed Gregorian date (Nativity 7 January, Epiphany 19
///    January, Nativity Fast 25 November …) even in the Coptic year that
///    starts on 12 September — see [CopticCalendar.observedFixed].
library;

/// A date with no time of day, stored as UTC midnight so day arithmetic is
/// never affected by daylight-saving changes.
DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

DateTime addDays(DateTime d, int days) => DateTime.utc(d.year, d.month, d.day + days);

int daysBetween(DateTime a, DateTime b) => dateOnly(b).difference(dateOnly(a)).inDays;

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

class CopticDate {
  const CopticDate(this.year, this.month, this.day);

  final int year; // Anno Martyrum
  final int month; // 1..13
  final int day;

  @override
  bool operator ==(Object other) =>
      other is CopticDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$day ${CopticCalendar.monthNamesEn[month - 1]} $year';
}

abstract final class CopticCalendar {
  static const monthNamesEn = [
    'Thout', 'Paopi', 'Hathor', 'Koiak', 'Tobi', 'Amshir', 'Baramhat', 'Baramouda', 'Bashans', 'Paona', 'Epip',
    'Mesra', 'Nasie',
  ];

  static const monthNamesAr = [
    'توت', 'بابه', 'هاتور', 'كيهك', 'طوبة', 'أمشير', 'برمهات', 'برمودة', 'بشنس', 'بؤونة', 'أبيب', 'مسرى',
    'النسئ',
  ];

  /// Rata Die of the Coptic epoch (1 Thout 1 AM = 29 Aug 284 Julian).
  static const _copticEpochRd = 103605;

  static bool isLeapYear(int copticYear) => copticYear % 4 == 3;

  static int daysInMonth(int copticYear, int month) => month < 13 ? 30 : (isLeapYear(copticYear) ? 6 : 5);

  /// Rata Die (1 = 1 Jan 0001, proleptic Gregorian) of a Gregorian date.
  static int _rdOfGregorian(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(1, 1, 1)).inDays + 1;

  static DateTime _gregorianOfRd(int rd) => DateTime.utc(1, 1, 1).add(Duration(days: rd - 1));

  static int _rdOfCoptic(int y, int m, int d) =>
      _copticEpochRd - 1 + 365 * (y - 1) + (y ~/ 4) + 30 * (m - 1) + d;

  static CopticDate fromGregorian(DateTime g) {
    final rd = _rdOfGregorian(g);
    final year = (4 * (rd - _copticEpochRd) + 1463) ~/ 1461;
    final month = (rd - _rdOfCoptic(year, 1, 1)) ~/ 30 + 1;
    final day = rd + 1 - _rdOfCoptic(year, month, 1);
    return CopticDate(year, month, day);
  }

  static DateTime toGregorian(CopticDate c) => _gregorianOfRd(_rdOfCoptic(c.year, c.month, c.day));

  /// Coptic year that contains the Gregorian date [g].
  static int copticYearOf(DateTime g) => fromGregorian(g).year;

  /// The date the Church *observes* a fixed Coptic feast/fast date.
  ///
  /// By default this is the plain conversion. With [julianAnchored] (what
  /// calendars of the Church use for Hathor–Amshir feasts such as the Nativity
  /// Fast, Nativity, Epiphany) the date is kept on the same Gregorian day every
  /// year: in the Coptic year that begins on 12 September, until the leap day
  /// in February, the plain conversion is one day late, so one day is removed.
  /// Nayrouz (1 Thout) and the Feast of the Cross (17 Thout) use the plain
  /// conversion (11/12 September, 27/28 September).
  static DateTime observedFixed(int copticYear, int month, int day, {bool julianAnchored = true}) {
    final g = toGregorian(CopticDate(copticYear, month, day));
    final shifted = julianAnchored && copticYear % 4 == 0 && (g.month >= 9 || g.month <= 2) && !(g.month == 2 && g.day == 29);
    return shifted ? addDays(g, -1) : g;
  }

  /// Orthodox (Julian-computus) Easter Sunday as a Gregorian date.
  static DateTime orthodoxEaster(int year) {
    final a = year % 4;
    final b = year % 7;
    final c = year % 19;
    final d = (19 * c + 15) % 30;
    final e = (2 * a + 4 * b - d + 34) % 7;
    final month = (d + e + 114) ~/ 31;
    final day = (d + e + 114) % 31 + 1;
    // Julian → Gregorian offset in that year.
    final offset = year ~/ 100 - year ~/ 400 - 2;
    return addDays(DateTime.utc(year, month, day), offset);
  }

  /// "٢٩ كيهك ١٧٤٣" style label.
  static String labelAr(CopticDate c) => '${c.day} ${monthNamesAr[c.month - 1]} ${c.year}';
}
