/// Shared, pure building blocks for every family-owned content feature
/// (Home Page layout, Daily Verse, In-App Introduction). No Flutter imports,
/// so all of it is unit-testable and can move to a backend unchanged.
library;

/// Where a piece of content is in its life. `expired` is *derived* from the
/// schedule (see [ContentWindow]), never stored.
enum ContentStatus {
  draft,
  submitted,
  underReview,
  approved,
  rejected,
  scheduled,
  published,
  archived;

  static ContentStatus parse(Object? v) => ContentStatus.values.firstWhere((e) => e.name == '$v', orElse: () => ContentStatus.draft);

  /// Visible to members (subject to the schedule window).
  bool get isLive => this == scheduled || this == published;
}

/// The independent content features that share this infrastructure.
enum ContentKind {
  homeLayout,
  dailyVerse,
  introduction;

  static ContentKind parse(Object? v) => ContentKind.values.firstWhere((e) => e.name == '$v', orElse: () => ContentKind.homeLayout);
}

// ───────────────────────────── time (Africa/Cairo)

/// Africa/Cairo wall-clock helpers. Egypt uses UTC+2 and, since 2023, summer
/// time (UTC+3) from the last Friday of April to the last Thursday of
/// October. All stored instants are UTC; only *display* and *day
/// boundaries* use Cairo time. A real backend should use the tz database.
abstract final class CairoTime {
  static const standard = Duration(hours: 2);
  static const summer = Duration(hours: 3);

  static DateTime _lastWeekday(int year, int month, int weekday) {
    var d = DateTime.utc(year, month + 1, 0); // last day of month
    while (d.weekday != weekday) {
      d = d.subtract(const Duration(days: 1));
    }
    return d;
  }

  /// First UTC instant of summer time in [year] (last Friday of April, 00:00 +02:00).
  static DateTime dstStart(int year) => _lastWeekday(year, 4, DateTime.friday).subtract(standard);

  /// First UTC instant after summer time (last Thursday of October, 24:00 +03:00).
  static DateTime dstEnd(int year) => _lastWeekday(year, 10, DateTime.thursday).add(const Duration(days: 1)).subtract(summer);

  static bool isSummer(DateTime instant) {
    final u = instant.toUtc();
    if (u.year < 2023) return false;
    return !u.isBefore(dstStart(u.year)) && u.isBefore(dstEnd(u.year));
  }

  static Duration offsetAt(DateTime instant) => isSummer(instant) ? summer : standard;

  /// The Cairo wall clock for [instant], as a UTC-flagged `DateTime` (read its fields only).
  static DateTime wall(DateTime instant) => instant.toUtc().add(offsetAt(instant));

  /// The instant at which Cairo shows this wall-clock time.
  static DateTime fromWall(int y, int m, int d, [int h = 0, int min = 0]) {
    final asUtc = DateTime.utc(y, m, d, h, min);
    // Try both offsets; the one that round-trips is right (the skipped hour maps to summer time).
    final a = asUtc.subtract(summer);
    if (wall(a).isAtSameMomentAs(asUtc)) return a;
    return asUtc.subtract(standard);
  }

  /// 00:00 Cairo of the day [instant] falls on.
  static DateTime startOfDay(DateTime instant) {
    final w = wall(instant);
    return fromWall(w.year, w.month, w.day);
  }

  /// 00:00 Cairo of the day after the one [instant] falls on.
  static DateTime startOfNextDay(DateTime instant) {
    final w = wall(instant).add(const Duration(days: 1));
    return fromWall(w.year, w.month, w.day);
  }

  /// `2026-12-12 22:30` in Cairo time.
  static String format(DateTime instant) {
    final w = wall(instant);
    String p(int n) => n.toString().padLeft(2, '0');
    return '${w.year}-${p(w.month)}-${p(w.day)} ${p(w.hour)}:${p(w.minute)}';
  }

  /// UTC ISO-8601 with `Z` (what is stored and exchanged).
  static String iso(DateTime instant) => instant.toUtc().toIso8601String();

  /// Parses a stored instant; a value without an offset is read as UTC so the
  /// result never depends on the device's own time zone.
  static DateTime? parse(Object? v) {
    if (v is! String || v.isEmpty) return null;
    final hasZone = v.endsWith('Z') || RegExp(r'[+-]\d\d:?\d\d$').hasMatch(v);
    final d = DateTime.tryParse(hasZone ? v : '${v}Z');
    return d?.toUtc();
  }
}

/// A half-open display period `[startsAt, endsAt)`. Missing ends are open.
class ContentWindow {
  const ContentWindow({this.startsAt, this.endsAt});

  final DateTime? startsAt;
  final DateTime? endsAt;

  bool get isValid => startsAt == null || endsAt == null || endsAt!.isAfter(startsAt!);

  bool isActiveAt(DateTime now) => (startsAt == null || !now.isBefore(startsAt!)) && (endsAt == null || now.isBefore(endsAt!));

  bool hasStartedBy(DateTime now) => startsAt == null || !now.isBefore(startsAt!);

  bool hasEndedBy(DateTime now) => endsAt != null && !now.isBefore(endsAt!);

  /// True when both periods share any instant (open ends reach infinity).
  bool overlaps(ContentWindow o) {
    final aStart = startsAt?.millisecondsSinceEpoch ?? -(1 << 62);
    final bStart = o.startsAt?.millisecondsSinceEpoch ?? -(1 << 62);
    final aEnd = endsAt?.millisecondsSinceEpoch ?? (1 << 62);
    final bEnd = o.endsAt?.millisecondsSinceEpoch ?? (1 << 62);
    return aStart < bEnd && bStart < aEnd;
  }
}

// ───────────────────────────── workflow

enum WorkflowAction { submit, startReview, approve, reject, requestChanges, publish, unpublish, archive, restore }

/// What a reviewer decides.
enum ReviewDecision { approve, reject, requestChanges }

/// Who must approve before content can go live. Configured by the admin per family.
class ApprovalPolicy {
  const ApprovalPolicy({this.required = false, this.chain = const []});

  /// When true, everyone but the admin needs an approved item to publish.
  final bool required;

  /// Role ids, in order (`assistant_secretary`, `secretary`). Empty = any reviewer, one step.
  final List<String> chain;

  int get steps => chain.isEmpty ? 1 : chain.length;

  /// The role that must review at [step] (`null` = any reviewer).
  String? roleAt(int step) => chain.isEmpty || step >= chain.length ? null : chain[step];

  ApprovalPolicy copyWith({bool? required, List<String>? chain}) => ApprovalPolicy(required: required ?? this.required, chain: chain ?? this.chain);

  Map<String, Object?> toJson() => {'required': required, 'chain': chain};

  static ApprovalPolicy fromJson(Object? j) {
    if (j is! Map) return const ApprovalPolicy();
    return ApprovalPolicy(required: j['required'] == true, chain: [for (final c in (j['chain'] as List? ?? const [])) '$c']);
  }
}

class WorkflowResult {
  const WorkflowResult.ok(this.status, {this.step = 0}) : errorKey = null;
  const WorkflowResult.err(this.errorKey) : status = null, step = 0;

  final ContentStatus? status;
  final int step;
  final String? errorKey;

  bool get ok => errorKey == null;
}

/// The one state machine for every kind of content. Permissions are checked
/// by the callers; this decides only whether a transition is *legal*.
abstract final class ContentWorkflow {
  static WorkflowResult apply({
    required ContentStatus from,
    required WorkflowAction action,
    required ApprovalPolicy policy,
    int step = 0,
    bool isAdmin = false,

    /// For [WorkflowAction.publish]: the display period has already begun.
    bool startsNow = true,
    bool reviewerMatchesStep = true,
  }) {
    const bad = WorkflowResult.err('content.err.transition');
    switch (action) {
      case WorkflowAction.submit:
        return from == ContentStatus.draft || from == ContentStatus.rejected ? const WorkflowResult.ok(ContentStatus.submitted) : bad;
      case WorkflowAction.startReview:
        return from == ContentStatus.submitted ? WorkflowResult.ok(ContentStatus.underReview, step: step) : bad;
      case WorkflowAction.approve:
        if (from != ContentStatus.submitted && from != ContentStatus.underReview) return bad;
        if (!isAdmin && !reviewerMatchesStep) return const WorkflowResult.err('content.err.notYourStep');
        final next = step + 1;
        // The admin may complete the chain in one go.
        if (isAdmin || next >= policy.steps) return const WorkflowResult.ok(ContentStatus.approved);
        return WorkflowResult.ok(ContentStatus.underReview, step: next);
      case WorkflowAction.reject:
        if (from != ContentStatus.submitted && from != ContentStatus.underReview) return bad;
        if (!isAdmin && !reviewerMatchesStep) return const WorkflowResult.err('content.err.notYourStep');
        return const WorkflowResult.ok(ContentStatus.rejected);
      case WorkflowAction.requestChanges:
        if (from != ContentStatus.submitted && from != ContentStatus.underReview) return bad;
        if (!isAdmin && !reviewerMatchesStep) return const WorkflowResult.err('content.err.notYourStep');
        return const WorkflowResult.ok(ContentStatus.draft);
      case WorkflowAction.publish:
        final needsApproval = policy.required && !isAdmin;
        final allowedFrom = from == ContentStatus.approved || (from == ContentStatus.draft && !needsApproval) || (isAdmin && (from == ContentStatus.submitted || from == ContentStatus.underReview || from == ContentStatus.rejected));
        if (!allowedFrom) return WorkflowResult.err(needsApproval && from == ContentStatus.draft ? 'content.err.needsApproval' : 'content.err.transition');
        return WorkflowResult.ok(startsNow ? ContentStatus.published : ContentStatus.scheduled);
      case WorkflowAction.unpublish:
        return from.isLive ? const WorkflowResult.ok(ContentStatus.approved) : bad;
      case WorkflowAction.archive:
        return from == ContentStatus.archived ? bad : const WorkflowResult.ok(ContentStatus.archived);
      case WorkflowAction.restore:
        return from == ContentStatus.archived ? const WorkflowResult.ok(ContentStatus.draft) : bad;
    }
  }

  /// A scheduled item whose period has begun is `published`; keeps the
  /// stored status honest without a background job.
  static ContentStatus settle(ContentStatus s, ContentWindow w, DateTime now) => s == ContentStatus.scheduled && w.hasStartedBy(now) ? ContentStatus.published : s;

  /// What an *edit* does to the status. An approval-required family sends
  /// submitted / approved / live content back to draft when a non-admin edits
  /// it (so it is reviewed again); the admin's edits keep the status.
  static ContentStatus afterEdit(ContentStatus s, ApprovalPolicy policy, {required bool isAdmin}) {
    if (isAdmin) return s;
    if (s == ContentStatus.rejected) return ContentStatus.draft;
    if (!policy.required) return s;
    return switch (s) {
      ContentStatus.submitted || ContentStatus.underReview || ContentStatus.approved || ContentStatus.scheduled || ContentStatus.published => ContentStatus.draft,
      _ => s,
    };
  }
}

// ───────────────────────────── audit

/// Who did what to which content. Ids and statuses only: never personal data.
class ContentAuditEntry {
  const ContentAuditEntry({required this.id, required this.at, required this.actorId, required this.action, required this.kind, required this.contentId, required this.familyId, this.from, this.to, this.detail = ''});

  final String id;
  final DateTime at;
  final String actorId;
  final String action;
  final ContentKind kind;
  final String contentId;
  final String familyId;
  final String? from;
  final String? to;
  final String detail;

  Map<String, Object?> toJson() => {'id': id, 'at': CairoTime.iso(at), 'actorId': actorId, 'action': action, 'kind': kind.name, 'contentId': contentId, 'familyId': familyId, 'from': from, 'to': to, 'detail': detail};

  static ContentAuditEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final at = CairoTime.parse(j['at']);
    if (at == null) return null;
    return ContentAuditEntry(id: '${j['id']}', at: at, actorId: '${j['actorId']}', action: '${j['action']}', kind: ContentKind.parse(j['kind']), contentId: '${j['contentId']}', familyId: '${j['familyId']}', from: j['from'] as String?, to: j['to'] as String?, detail: (j['detail'] as String?) ?? '');
  }
}

/// One reviewer comment on an item.
class ReviewNote {
  const ReviewNote({required this.byId, required this.at, required this.decision, this.text = ''});

  final String byId;
  final DateTime at;
  final String decision;
  final String text;

  Map<String, Object?> toJson() => {'byId': byId, 'at': CairoTime.iso(at), 'decision': decision, 'text': text};

  static ReviewNote? fromJson(Object? j) {
    if (j is! Map) return null;
    final at = CairoTime.parse(j['at']);
    return at == null ? null : ReviewNote(byId: '${j['byId']}', at: at, decision: '${j['decision']}', text: (j['text'] as String?) ?? '');
  }
}

/// Workflow state of one family-level item (a layout draft, an intro draft, a verse).
class WorkflowState {
  const WorkflowState({this.status = ContentStatus.draft, this.step = 0, this.submittedBy, this.notes = const []});

  final ContentStatus status;
  final int step;
  final String? submittedBy;
  final List<ReviewNote> notes;

  WorkflowState copyWith({ContentStatus? status, int? step, Object? submittedBy = _keep, List<ReviewNote>? notes}) => WorkflowState(
    status: status ?? this.status,
    step: step ?? this.step,
    submittedBy: identical(submittedBy, _keep) ? this.submittedBy : submittedBy as String?,
    notes: notes ?? this.notes,
  );

  Map<String, Object?> toJson() => {'status': status.name, 'step': step, 'submittedBy': submittedBy, 'notes': [for (final n in notes) n.toJson()]};

  static WorkflowState fromJson(Object? j) {
    if (j is! Map) return const WorkflowState();
    return WorkflowState(
      status: ContentStatus.parse(j['status']),
      step: (j['step'] as num?)?.toInt() ?? 0,
      submittedBy: j['submittedBy'] as String?,
      notes: [for (final n in (j['notes'] as List? ?? const [])) ?ReviewNote.fromJson(n)],
    );
  }
}

const Object _keep = Object();
