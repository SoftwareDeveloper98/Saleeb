import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';

/// How long a verse stays up when no end is set.
const defaultVerseSpan = Duration(hours: 24);

/// What a verse looks like to a manager, derived from the stored status and
/// the schedule at a given moment. `expired` is never stored.
enum VerseState { draft, pending, approved, rejected, scheduled, active, expired, archived }

class DailyVerse {
  const DailyVerse({
    required this.id,
    required this.familyId,
    this.textAr = '',
    this.textEn = '',
    this.bookAr = '',
    this.bookEn = '',
    this.chapter = 0,
    this.verse = '',
    this.reflectionAr = '',
    this.reflectionEn = '',
    this.attributionAr = '',
    this.attributionEn = '',
    this.image,
    this.startsAt,
    this.endsAt,
    this.status = ContentStatus.draft,
    this.step = 0,
    this.createdBy = '',
    this.submittedBy,
    this.notes = const [],
    this.updatedAt,
  });

  final String id;

  /// Owner family. Never inferred from the author or the text.
  final String familyId;
  final String textAr;
  final String textEn;
  final String bookAr;
  final String bookEn;
  final int chapter;

  /// `1` or `1-3`.
  final String verse;
  final String reflectionAr;
  final String reflectionEn;
  final String attributionAr;
  final String attributionEn;
  final String? image;

  /// UTC instants. A verse without a start is never live.
  final DateTime? startsAt;
  final DateTime? endsAt;
  final ContentStatus status;
  final int step;
  final String createdBy;
  final String? submittedBy;
  final List<ReviewNote> notes;
  final DateTime? updatedAt;

  String text(bool ar) => _pick(ar, textAr, textEn);
  String book(bool ar) => _pick(ar, bookAr, bookEn);
  String reflection(bool ar) => _pick(ar, reflectionAr, reflectionEn);
  String attribution(bool ar) => _pick(ar, attributionAr, attributionEn);

  /// `مزمور ٢٣:١` / `Psalm 23:1`.
  String reference(bool ar) {
    final b = book(ar);
    final cv = chapter > 0 ? (verse.isEmpty ? '$chapter' : '$chapter:$verse') : verse;
    return [b, cv].where((e) => e.isNotEmpty).join(' ');
  }

  /// The period the verse is up: its end, or [defaultVerseSpan] after its start.
  DateTime? get effectiveEnd => endsAt ?? (startsAt?.add(defaultVerseSpan));

  ContentWindow get window => ContentWindow(startsAt: startsAt, endsAt: effectiveEnd);

  /// Live to members right now.
  bool isActiveAt(DateTime now) => status.isLive && startsAt != null && window.isActiveAt(now);

  VerseState stateAt(DateTime now) {
    switch (status) {
      case ContentStatus.draft:
        return VerseState.draft;
      case ContentStatus.submitted:
      case ContentStatus.underReview:
        return VerseState.pending;
      case ContentStatus.approved:
        return VerseState.approved;
      case ContentStatus.rejected:
        return VerseState.rejected;
      case ContentStatus.archived:
        return VerseState.archived;
      case ContentStatus.scheduled:
      case ContentStatus.published:
        if (startsAt == null) return VerseState.approved;
        if (window.hasEndedBy(now)) return VerseState.expired;
        return window.hasStartedBy(now) ? VerseState.active : VerseState.scheduled;
    }
  }

  DailyVerse copyWith({
    String? familyId,
    String? textAr,
    String? textEn,
    String? bookAr,
    String? bookEn,
    int? chapter,
    String? verse,
    String? reflectionAr,
    String? reflectionEn,
    String? attributionAr,
    String? attributionEn,
    Object? image = _keep,
    Object? startsAt = _keep,
    Object? endsAt = _keep,
    ContentStatus? status,
    int? step,
    Object? submittedBy = _keep,
    List<ReviewNote>? notes,
    DateTime? updatedAt,
  }) => DailyVerse(
    id: id,
    familyId: familyId ?? this.familyId,
    textAr: textAr ?? this.textAr,
    textEn: textEn ?? this.textEn,
    bookAr: bookAr ?? this.bookAr,
    bookEn: bookEn ?? this.bookEn,
    chapter: chapter ?? this.chapter,
    verse: verse ?? this.verse,
    reflectionAr: reflectionAr ?? this.reflectionAr,
    reflectionEn: reflectionEn ?? this.reflectionEn,
    attributionAr: attributionAr ?? this.attributionAr,
    attributionEn: attributionEn ?? this.attributionEn,
    image: identical(image, _keep) ? this.image : image as String?,
    startsAt: identical(startsAt, _keep) ? this.startsAt : startsAt as DateTime?,
    endsAt: identical(endsAt, _keep) ? this.endsAt : endsAt as DateTime?,
    status: status ?? this.status,
    step: step ?? this.step,
    createdBy: createdBy,
    submittedBy: identical(submittedBy, _keep) ? this.submittedBy : submittedBy as String?,
    notes: notes ?? this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'familyId': familyId,
    'textAr': textAr,
    'textEn': textEn,
    'bookAr': bookAr,
    'bookEn': bookEn,
    'chapter': chapter,
    'verse': verse,
    'reflectionAr': reflectionAr,
    'reflectionEn': reflectionEn,
    'attributionAr': attributionAr,
    'attributionEn': attributionEn,
    'image': image,
    'startsAt': startsAt == null ? null : CairoTime.iso(startsAt!),
    'endsAt': endsAt == null ? null : CairoTime.iso(endsAt!),
    'status': status.name,
    'step': step,
    'createdBy': createdBy,
    'submittedBy': submittedBy,
    'notes': [for (final n in notes) n.toJson()],
    'updatedAt': updatedAt == null ? null : CairoTime.iso(updatedAt!),
  };

  static DailyVerse? fromJson(Object? j) {
    if (j is! Map || j['id'] == null || j['familyId'] == null) return null;
    String s(String k) => (j[k] as String?) ?? '';
    return DailyVerse(
      id: '${j['id']}',
      familyId: '${j['familyId']}',
      textAr: s('textAr'),
      textEn: s('textEn'),
      bookAr: s('bookAr'),
      bookEn: s('bookEn'),
      chapter: (j['chapter'] as num?)?.toInt() ?? 0,
      verse: '${j['verse'] ?? ''}',
      reflectionAr: s('reflectionAr'),
      reflectionEn: s('reflectionEn'),
      attributionAr: s('attributionAr'),
      attributionEn: s('attributionEn'),
      image: (j['image'] as String?)?.isEmpty ?? true ? null : j['image'] as String?,
      startsAt: CairoTime.parse(j['startsAt']),
      endsAt: CairoTime.parse(j['endsAt']),
      status: ContentStatus.parse(j['status']),
      step: (j['step'] as num?)?.toInt() ?? 0,
      createdBy: s('createdBy'),
      submittedBy: j['submittedBy'] as String?,
      notes: [for (final n in (j['notes'] as List? ?? const [])) ?ReviewNote.fromJson(n)],
      updatedAt: CairoTime.parse(j['updatedAt']),
    );
  }
}

const Object _keep = Object();

String _pick(bool ar, String a, String e) => ar ? (a.trim().isNotEmpty ? a : e) : (e.trim().isNotEmpty ? e : a);

/// What happens when the schedule has a gap (no verse covers "now").
enum VerseFallback {
  /// Keep showing the most recent verse that has already ended.
  keepLast,

  /// Show nothing.
  empty;

  static VerseFallback parse(Object? v) => VerseFallback.values.firstWhere((e) => e.name == '$v', orElse: () => VerseFallback.keepLast);
}

enum VerseSource { active, fallbackLast, none }

class VerseResolution {
  const VerseResolution({this.verse, required this.source, this.expiresAt, this.next});

  final DailyVerse? verse;
  final VerseSource source;

  /// When the shown verse stops being current (for caches and refresh).
  final DateTime? expiresAt;

  /// The next verse that will take over, if one is scheduled.
  final DailyVerse? next;
}

/// The one place that decides which verse a family shows *now*. A pure
/// function of (that family's verses, the instant), so every device and user
/// of the family gets the same answer and nothing depends on a running timer.
abstract final class DailyVerseResolver {
  static VerseResolution resolve(Iterable<DailyVerse> verses, DateTime now, {VerseFallback fallback = VerseFallback.keepLast}) {
    final live = [for (final v in verses) if (v.status.isLive && v.startsAt != null) v];
    final active = [for (final v in live) if (v.window.isActiveAt(now)) v]..sort((a, b) => b.startsAt!.compareTo(a.startsAt!));
    final upcoming = [for (final v in live) if (v.startsAt!.isAfter(now)) v]..sort((a, b) => a.startsAt!.compareTo(b.startsAt!));
    final next = upcoming.firstOrNull;
    if (active.isNotEmpty) {
      final v = active.first;
      final end = v.effectiveEnd!;
      return VerseResolution(verse: v, source: VerseSource.active, expiresAt: next != null && next.startsAt!.isBefore(end) ? next.startsAt : end, next: next);
    }
    if (fallback == VerseFallback.keepLast) {
      final past = [for (final v in live) if (v.window.hasEndedBy(now)) v]..sort((a, b) => b.effectiveEnd!.compareTo(a.effectiveEnd!));
      if (past.isNotEmpty) return VerseResolution(verse: past.first, source: VerseSource.fallbackLast, expiresAt: next?.startsAt, next: next);
    }
    return VerseResolution(source: VerseSource.none, expiresAt: next?.startsAt, next: next);
  }

  /// The first free daily slot after everything already scheduled: the Cairo
  /// midnight following the latest end (or the next midnight when empty).
  static DateTime nextFreeStart(Iterable<DailyVerse> verses, DateTime now) {
    var from = now;
    for (final v in verses) {
      if (!v.status.isLive && v.status != ContentStatus.approved) continue;
      final e = v.effectiveEnd;
      if (e != null && e.isAfter(from)) from = e;
    }
    final day = CairoTime.startOfDay(from);
    return day.isBefore(from) ? CairoTime.startOfNextDay(from) : day;
  }

  /// A verse whose period overlaps another live one of the same family.
  static DailyVerse? conflictFor(DailyVerse v, Iterable<DailyVerse> others) {
    if (v.startsAt == null) return null;
    for (final o in others) {
      if (o.id == v.id || o.familyId != v.familyId) continue;
      if ((o.status.isLive) && o.startsAt != null && o.window.overlaps(v.window)) return o;
    }
    return null;
  }
}

class VerseDraft {
  const VerseDraft({required this.verse});

  final DailyVerse verse;
}

/// Daily Verse management and resolution. Management methods take the
/// content id (or the family for lists) and re-derive the family from the
/// stored record; resolution derives the family from the *viewer*.
abstract interface class DailyVerseRepository {
  Future<Result<List<DailyVerse>>> list(AppUser actor, String familyId);

  Future<Result<DailyVerse>> save(AppUser actor, DailyVerse verse);

  Future<Result<void>> delete(AppUser actor, String id);

  Future<Result<DailyVerse>> submit(AppUser actor, String id);

  Future<Result<DailyVerse>> review(AppUser actor, String id, ReviewDecision decision, {String comment = ''});

  /// Publishes now (when the period has begun) or schedules it.
  Future<Result<DailyVerse>> publish(AppUser actor, String id);

  Future<Result<DailyVerse>> unpublish(AppUser actor, String id);

  Future<Result<DailyVerse>> archive(AppUser actor, String id);

  Future<Result<DailyVerse>> restore(AppUser actor, String id);

  /// Re-assigns the start times of the upcoming scheduled verses in [orderedIds] order.
  Future<Result<void>> reorderUpcoming(AppUser actor, String familyId, List<String> orderedIds);

  /// Admin only: an explicit copy into another family as a new draft.
  Future<Result<DailyVerse>> copyToFamily(AppUser actor, String id, String toFamilyId);

  /// What [viewer]'s family shows now. Non-admins always get their own
  /// family; only the admin may name another one (preview).
  Future<Result<VerseResolution>> current(AppUser viewer, {String? familyId});

  /// What the family of student [studentId] shows now. The family is read
  /// from the student's own record, never passed in by the caller.
  Future<Result<VerseResolution>> currentForStudent(String studentId);

  Future<Result<DateTime>> nextFreeStart(AppUser actor, String familyId);

  Future<Result<VerseFallback>> fallbackOf(AppUser actor, String familyId);

  Future<Result<void>> setFallback(AppUser actor, String familyId, VerseFallback f);
}
