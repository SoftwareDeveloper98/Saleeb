import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

// ======================================================================
// Events management
// ======================================================================

class ManagedEvent extends Equatable {
  const ManagedEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.startsAt,
    required this.capacity,
    required this.registered,
    required this.attended,
    required this.published,
    required this.archived,
    this.image,
    this.titleEn = '',
    this.descriptionEn = '',
    this.locationEn = '',
  });

  final String id;
  final String type;
  final String title;
  final String description;
  final String location;
  final DateTime startsAt;

  /// 0 = unlimited.
  final int capacity;
  final List<String> registered;
  final List<String> attended;
  final bool published;
  final bool archived;
  final String? image;
  final String titleEn;
  final String descriptionEn;
  final String locationEn;

  String get displayTitle => localizedText(title, titleEn);
  String get displayDescription => localizedText(description, descriptionEn);
  String get displayLocation => localizedText(location, locationEn);

  bool get isFull => capacity > 0 && registered.length >= capacity;

  /// `draft` | `published` | `archived`.
  String get status => archived ? 'archived' : (published ? 'published' : 'draft');

  @override
  List<Object?> get props => [id, title, startsAt, capacity, registered.length, attended.length, published, archived, image, location, description];
}

class EventDraft {
  const EventDraft({this.id, required this.title, this.description = '', this.location = '', required this.startsAt, this.capacity = 0, this.image, this.type = 'event', this.titleEn = '', this.descriptionEn = '', this.locationEn = ''});

  final String? id;
  final String title;
  final String description;
  final String location;
  final DateTime startsAt;
  final int capacity;
  final String? image;
  final String type;
  final String titleEn;
  final String descriptionEn;
  final String locationEn;
}

class EventRegistration extends Equatable {
  const EventRegistration({required this.userId, required this.name, required this.attended, this.familyId});

  final String userId;
  final String name;
  final String? familyId;
  final bool attended;

  @override
  List<Object?> get props => [userId, attended];
}

class EventLogEntry extends Equatable {
  const EventLogEntry({required this.at, required this.actorName, required this.action, this.detail = ''});

  final DateTime at;
  final String actorName;

  /// `created`, `edited`, `published`, `unpublished`, `archived`, `restored`,
  /// `registered`, `unregistered`, `attended`, `announced`.
  final String action;
  final String detail;

  @override
  List<Object?> get props => [at, action, detail];
}

/// One management surface for events, used by the web dashboard and the
/// phone's management tools alike. Every method re-checks the granular
/// `events.*` permission for the actor.
abstract interface class EventAdminRepository {
  Future<Result<List<ManagedEvent>>> events(AppUser actor);

  Future<Result<ManagedEvent>> save(AppUser actor, EventDraft draft);

  Future<Result<void>> setPublished(AppUser actor, String id, bool published);

  Future<Result<void>> setArchived(AppUser actor, String id, bool archived);

  Future<Result<void>> delete(AppUser actor, String id);

  Future<Result<List<EventRegistration>>> registrations(AppUser actor, String id);

  /// Students the actor may add to the event (not yet registered).
  Future<Result<List<EventRegistration>>> candidates(AppUser actor, String id);

  Future<Result<void>> addRegistration(AppUser actor, String id, String userId);

  Future<Result<void>> removeRegistration(AppUser actor, String id, String userId);

  Future<Result<void>> setAttended(AppUser actor, String id, String userId, bool attended);

  /// Notifies the registered people (or every student when nobody registered).
  Future<Result<int>> announce(AppUser actor, String id, String message);

  Future<Result<List<EventLogEntry>>> history(AppUser actor, String id);
}

// ======================================================================
// Store management
// ======================================================================

enum OrderStatus { pending, approved, rejected }

class ShopOrder extends Equatable {
  const ShopOrder({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.rewardId,
    required this.title,
    required this.price,
    required this.status,
    required this.createdAt,
    this.decidedBy,
    this.decidedAt,
    this.note = '',
  });

  final String id;
  final String studentId;
  final String studentName;
  final String rewardId;
  final String title;
  final int price;
  final OrderStatus status;
  final DateTime createdAt;
  final String? decidedBy;
  final DateTime? decidedAt;
  final String note;

  @override
  List<Object?> get props => [id, status, note];
}

class PointsTransaction extends Equatable {
  const PointsTransaction({required this.id, required this.studentId, required this.studentName, required this.title, required this.amount, required this.at});

  final String id;
  final String studentId;
  final String studentName;
  final String title;
  final int amount;
  final DateTime at;

  @override
  List<Object?> get props => [id];
}



// ======================================================================
// Reports and content review
// ======================================================================

enum ReportStatus { pending, actioned, dismissed }

/// `post`, `comment`, `profile` or `media`.
class ModerationReport extends Equatable {
  const ModerationReport({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.reporterName,
    required this.excerpt,
    required this.status,
    required this.createdAt,
    this.ownerId,
    this.ownerName,
    this.mediaUrl,
    this.reviewerName,
    this.reviewedAt,
    this.notes = const [],
    this.contentRemoved = false,
    this.userWarned = false,
    this.reasonEn = '',
  });

  final String id;
  final String targetType;
  final String targetId;
  final String reason;

  /// Additive English copy of [reason].
  final String reasonEn;
  final String reporterName;
  final String excerpt;
  final ReportStatus status;
  final DateTime createdAt;
  final String? ownerId;
  final String? ownerName;
  final String? mediaUrl;
  final String? reviewerName;
  final DateTime? reviewedAt;
  final List<ModerationNote> notes;
  final bool contentRemoved;
  final bool userWarned;

  String displayReason(bool ar) {
    final primary = ar ? reason : reasonEn;
    final fallback = ar ? reasonEn : reason;
    return primary.trim().isNotEmpty ? primary : fallback;
  }

  @override
  List<Object?> get props => [id, status, notes.length, contentRemoved, userWarned];
}

class ModerationNote extends Equatable {
  const ModerationNote({required this.at, required this.authorName, required this.text});

  final DateTime at;
  final String authorName;
  final String text;

  @override
  List<Object?> get props => [at, text];
}

class ModerationLogEntry extends Equatable {
  const ModerationLogEntry({required this.at, required this.actorName, required this.action, required this.reportId, this.detail = ''});

  final DateTime at;
  final String actorName;

  /// `approved`, `dismissed`, `removed`, `warned`, `noted`.
  final String action;
  final String reportId;
  final String detail;

  @override
  List<Object?> get props => [at, action, reportId];
}

abstract interface class ModerationRepository {
  Future<Result<List<ModerationReport>>> moderationReports(AppUser actor, {ReportStatus? status});

  /// Approve = the report is valid (optionally remove the content / warn the
  /// owner); dismiss = the report is rejected. Either closes the report.
  Future<Result<void>> review(
    AppUser actor,
    String reportId, {
    required bool approve,
    bool removeContent = false,
    bool warnOwner = false,
    String note = '',
  });

  Future<Result<void>> addNote(AppUser actor, String reportId, String text);

  Future<Result<List<ModerationLogEntry>>> history(AppUser actor);
}
