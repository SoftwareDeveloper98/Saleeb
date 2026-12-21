import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/result/result.dart';

class AgpeyaHour extends Equatable {
  const AgpeyaHour({
    required this.id,
    required this.order,
    required this.nameAr,
    required this.nameEn,
    required this.time,
    required this.hasText,
    this.titleAr = '',
    this.titleEn = '',
    this.subtitleAr = '',
    this.subtitleEn = '',
    this.services = 1,
  });

  final String id;
  final int order;

  /// Short names (`باكر` / `Prime`).
  final String nameAr;
  final String nameEn;

  /// Full titles (`صلاة باكر` / `Morning Prayer`).
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;

  /// Traditional time `HH:mm` (24h, empty when the prayer has no fixed time).
  final String time;

  /// Number of services inside the hour (3 for the midnight prayer).
  final int services;

  /// `true` when `assets/content/agpeya/<id>.json` has been added.
  final bool hasText;

  String name(bool arabic) => arabic ? nameAr : nameEn;

  String title(bool arabic) => (arabic ? titleAr : titleEn).isEmpty
      ? name(arabic)
      : (arabic ? titleAr : titleEn);

  String subtitle(bool arabic) => arabic ? subtitleAr : subtitleEn;

  @override
  List<Object?> get props => [id, hasText];
}

class AgpeyaSection extends Equatable {
  const AgpeyaSection({
    required this.title,
    required this.paragraphs,
    this.service,
    this.titleEn = '',
    this.lang = 'ar',
    this.paragraphsEn = const [],
  });

  final String title;

  /// English title shown under the Arabic one (empty when the source has none).
  final String titleEn;
  final List<String> paragraphs;

  /// Language of [paragraphs]: `ar` (default) or `en` for the few passages the
  /// source only publishes in English (shown left-to-right, never translated).
  final String lang;

  bool get isArabic => lang == 'ar';

  /// The source's English version of [paragraphs] (empty when it has none).
  final List<String> paragraphsEn;

  /// Section title in the UI language. English-only passages carry their English title in [title].
  String titleFor(bool arabicUi) =>
      (!arabicUi && titleEn.isNotEmpty) ? titleEn : title;

  /// Paragraphs to show for the UI language, or `null` when the source has nothing
  /// for an untitled fragment in that language (it is hidden, never replaced by invented text).
  /// Titled prayers always show: English-only passages stay English in the Arabic UI.
  List<String>? textFor(bool arabicUi) {
    if (arabicUi || !isArabic) return paragraphs;
    if (paragraphsEn.isNotEmpty) return paragraphsEn;
    return title.trim().isEmpty ? null : paragraphs;
  }

  /// Whether the text [textFor] returns is Arabic (right-to-left).
  bool isRtlFor(bool arabicUi) =>
      isArabic && (arabicUi || paragraphsEn.isEmpty);

  /// 1-based service number for hours with several services (midnight);
  /// `null` = shown in every service.
  final int? service;

  @override
  List<Object?> get props => [
    title,
    titleEn,
    paragraphs,
    paragraphsEn,
    service,
    lang,
  ];
}

class AgpeyaPrayer extends Equatable {
  const AgpeyaPrayer({
    required this.hour,
    required this.source,
    required this.sections,
  });

  final AgpeyaHour hour;

  /// Attribution shown under the prayer (required by the content schema).
  final String source;
  final List<AgpeyaSection> sections;

  @override
  List<Object?> get props => [hour, source];
}

abstract interface class AgpeyaRepository {
  Future<Result<List<AgpeyaHour>>> hours();

  Future<Result<AgpeyaPrayer>> prayer(String hourId);

  Future<Result<AgpeyaSchedule>> schedule();
}

// ───────────────────────── time-aware suggestion ─────────────────────────

/// One entry of the configurable day plan: [hourId] starts at [startMinute]
/// (minutes after local midnight, inclusive).
class PrayerSlot extends Equatable {
  const PrayerSlot(this.hourId, this.startMinute);

  final String hourId;
  final int startMinute;

  @override
  List<Object?> get props => [hourId, startMinute];
}

/// Which hour to suggest at a given Cairo wall-clock time. The mapping is data
/// (`assets/content/agpeya/agpeya_schedule.json`), not code. A slot lasts until the
/// next one starts, and the last slot of the day wraps over midnight into the
/// first one, so every minute of the day maps to exactly one hour.
class AgpeyaSchedule extends Equatable {
  AgpeyaSchedule(Iterable<PrayerSlot> slots)
    : slots = ([...slots]
        ..sort((a, b) => a.startMinute.compareTo(b.startMinute)));

  /// Default plan used when the schedule file is missing.
  factory AgpeyaSchedule.standard() => AgpeyaSchedule(const [
    PrayerSlot('midnight', 0),
    PrayerSlot('prime', 5 * 60),
    PrayerSlot('terce', 9 * 60),
    PrayerSlot('sext', 12 * 60),
    PrayerSlot('none', 15 * 60),
    PrayerSlot('vespers', 17 * 60),
    PrayerSlot('compline', 21 * 60),
  ]);

  factory AgpeyaSchedule.fromJson(Map<String, dynamic> json) => AgpeyaSchedule([
    for (final s
        in (json['slots'] as List<dynamic>).cast<Map<String, dynamic>>())
      PrayerSlot(s['hour'] as String, parseMinutes(s['start'] as String)),
  ]);

  final List<PrayerSlot> slots;

  /// `HH:mm` -> minutes after midnight.
  static int parseMinutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  /// The hour for the wall-clock [hour]:[minute]. Falls back to `null` only for an empty plan.
  String? suggestedHourId(int hour, int minute) {
    if (slots.isEmpty) return null;
    final now = hour * 60 + minute;
    PrayerSlot? best;
    for (final s in slots) {
      if (s.startMinute <= now) best = s;
    }
    return (best ?? slots.last)
        .hourId; // before the first slot: still the previous day's last one
  }

  @override
  List<Object?> get props => [slots];
}

/// Africa/Cairo wall-clock time for a UTC instant, without a timezone package.
///
/// Egypt is UTC+2, and UTC+3 in summer time: from the last Friday of April
/// 00:00 until the last Thursday of October 24:00 (rule in force since 2023).
/// If Egypt changes the rule, update [_cairoDstStart] / [_cairoDstEnd].
/// The result is a UTC-flagged [DateTime] used only for its wall-clock fields.
DateTime cairoWallClock(DateTime instant) {
  final utc = instant.toUtc();
  final inDst =
      !utc.isBefore(_cairoDstStart(utc.year)) &&
      utc.isBefore(_cairoDstEnd(utc.year));
  return utc.add(Duration(hours: inDst ? 3 : 2));
}

DateTime _lastWeekday(int year, int month, int weekday) {
  var d = DateTime.utc(year, month + 1, 0); // last day of the month
  while (d.weekday != weekday) {
    d = d.subtract(const Duration(days: 1));
  }
  return d;
}

/// Last Friday of April 00:00 Cairo time (UTC+2) = Thursday 22:00 UTC.
DateTime _cairoDstStart(int year) =>
    _lastWeekday(year, 4, DateTime.friday).subtract(const Duration(hours: 2));

/// Last Thursday of October 24:00 Cairo time (UTC+3) = that Thursday 21:00 UTC.
DateTime _cairoDstEnd(int year) =>
    _lastWeekday(year, 10, DateTime.thursday).add(const Duration(hours: 21));

/// `HH:mm` as a 12-hour clock: `9:00 AM` / `٩:٠٠ ص`. Empty input gives ''.
String clockLabel(String hhmm, {required bool arabic}) {
  if (hhmm.isEmpty) return '';
  final p = hhmm.split(':');
  final h = int.parse(p[0]);
  final m = p[1];
  final h12 = h % 12 == 0 ? 12 : h % 12;
  final pm = h >= 12;
  final text = '$h12:$m';
  if (!arabic) return '$text ${pm ? 'PM' : 'AM'}';
  const digits = '٠١٢٣٤٥٦٧٨٩';
  final ar = text
      .split('')
      .map((c) => RegExp(r'\d').hasMatch(c) ? digits[int.parse(c)] : c)
      .join();
  return '$ar ${pm ? 'م' : 'ص'}';
}

/// Previous / next hour in the traditional order, or `null` at the ends.
({AgpeyaHour? previous, AgpeyaHour? next}) neighbours(
  List<AgpeyaHour> hours,
  String hourId,
) {
  final i = hours.indexWhere((h) => h.id == hourId);
  if (i < 0) return (previous: null, next: null);
  return (
    previous: i > 0 ? hours[i - 1] : null,
    next: i < hours.length - 1 ? hours[i + 1] : null,
  );
}

// ───────────────────────── reader navigation ─────────────────────────

/// Main parts of an hour, in the order the first dropdown lists them.
enum AgpeyaGroup { intro, lords, thanks, psalms, epistle, gospel, prayers }

String _norm(String s) => s
    .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
    .replaceAll(RegExp('[\u0623\u0625\u0622]'), '\u0627')
    .replaceAll('\u0629', '\u0647')
    .toLowerCase()
    .trim();

/// Which main part a titled section belongs to. Only the existing titles are read;
/// nothing is renamed or reordered.
AgpeyaGroup agpeyaGroupOf(AgpeyaSection s) {
  final ar = _norm(s.title);
  final en = s.titleEn.toLowerCase();
  final t = '$ar $en';
  if (ar.startsWith('\u0645\u0642\u062F\u0645\u0647') ||
      ar.startsWith('introduction to every hour') ||
      en.startsWith('introduction to every hour')) {
    return AgpeyaGroup.intro;
  }
  if (t.contains('\u0627\u0644\u0631\u0628\u0627\u0646\u064A\u0647') ||
      t.contains("lord's prayer")) {
    return AgpeyaGroup.lords;
  }
  if (t.contains('\u0627\u0644\u0634\u0643\u0631') ||
      t.contains('thanksgiving')) {
    return AgpeyaGroup.thanks;
  }
  if (t.contains('\u0645\u0632\u0645\u0648\u0631') ||
      t.contains('psalm') ||
      t.contains('\u0647\u0644\u0645 \u0646\u0633\u062C\u062F') ||
      t.contains('come let us')) {
    return AgpeyaGroup.psalms;
  }
  if (t.contains('\u0627\u0646\u062C\u064A\u0644') || t.contains('gospel')) {
    return AgpeyaGroup.gospel;
  }
  if (t.contains('\u0627\u0644\u0628\u0648\u0644\u0633') ||
      t.contains(
        '\u0627\u0644\u0643\u0627\u062B\u0648\u0644\u064A\u0643\u0648\u0646',
      ) ||
      t.contains('\u0627\u0644\u0627\u0628\u0631\u0643\u0633\u064A\u0633') ||
      t.contains('epistle') ||
      t.contains('pauline') ||
      t.contains('catholic') ||
      t.contains('acts of')) {
    return AgpeyaGroup.epistle;
  }
  return AgpeyaGroup.prayers;
}

/// One row of the single dropdown: either a group heading (not selectable) or a
/// prayer ([index] into the visible sections), indented when it sits under a heading.
class AgpeyaMenuEntry extends Equatable {
  const AgpeyaMenuEntry.heading(this.kind) : index = null, indented = false;
  const AgpeyaMenuEntry.item(this.kind, this.index, {this.indented = false});

  final AgpeyaGroup kind;
  final int? index;
  final bool indented;

  bool get isHeading => index == null;

  @override
  List<Object?> get props => [kind, index, indented];
}

/// Builds the one menu of [sections] in the order of the prayer itself. Runs of
/// two or more neighbouring prayers of one kind (the psalms...) get a heading and
/// are indented; a lone prayer is a plain row. Untitled sections continue the
/// prayer before them and are not rows.
List<AgpeyaMenuEntry> buildAgpeyaMenu(List<AgpeyaSection> sections) {
  final runs = <(AgpeyaGroup, List<int>)>[];
  for (var i = 0; i < sections.length; i++) {
    if (sections[i].title.trim().isEmpty) continue;
    final k = agpeyaGroupOf(sections[i]);
    if (runs.isNotEmpty && runs.last.$1 == k) {
      runs.last.$2.add(i);
    } else {
      runs.add((k, [i]));
    }
  }
  return [
    for (final (k, idx) in runs) ...[
      if (idx.length > 1) AgpeyaMenuEntry.heading(k),
      for (final i in idx) AgpeyaMenuEntry.item(k, i, indented: idx.length > 1),
    ],
  ];
}
