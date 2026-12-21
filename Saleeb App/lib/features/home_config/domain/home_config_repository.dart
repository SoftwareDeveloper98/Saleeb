import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';

/// A thing the admin can feature (shown in the picker).
class HomeRefOption extends Equatable {
  const HomeRefOption({required this.id, required this.label, this.subtitle = ''});

  final String id;
  final String label;
  final String subtitle;

  @override
  List<Object?> get props => [id, label, subtitle];
}

/// A featured item resolved from live data (so renamed things stay current).
class HomeResolved extends Equatable {
  const HomeResolved({required this.title, this.subtitle = '', this.image, this.route});

  final String title;
  final String subtitle;
  final String? image;
  final String? route;

  @override
  List<Object?> get props => [title, subtitle, image, route];
}

class HomeDraft extends Equatable {
  const HomeDraft({required this.config, required this.hasChanges});

  final HomeConfig config;

  /// The draft differs from what users currently see.
  final bool hasChanges;

  @override
  List<Object?> get props => [config, hasChanges];
}

class HomeStats extends Equatable {
  const HomeStats({required this.activeSections, required this.totalSections, required this.status, this.scheduledAt});

  /// Enabled sections in the published layout.
  final int activeSections;
  final int totalSections;

  /// Workflow status of the draft.
  final ContentStatus status;
  final DateTime? scheduledAt;

  @override
  List<Object?> get props => [activeSections, totalSections, status, scheduledAt];
}

/// One layout that went live (kept so it can be reviewed and restored).
class HomePublication extends Equatable {
  const HomePublication({required this.id, required this.at, required this.byId, required this.config});

  final String id;
  final DateTime at;
  final String byId;
  final HomeConfig config;

  @override
  List<Object?> get props => [id, at, byId, config];
}

/// A family's home layout. Every call is scoped to one family: viewers get
/// their own family's layout (the admin may name any), managers must be in
/// the family they manage, and ownership is re-checked in the repository.
abstract interface class HomeConfigRepository {
  /// What [viewer]'s family sees. Always returns something usable (the
  /// shipped default when nothing was published or the data is broken).
  /// Non-admins always get their own family; [familyId] is honoured only for
  /// the admin (preview / management).
  Future<Result<HomeConfig>> published(AppUser viewer, {String? familyId});

  Future<Result<HomeDraft>> draft(AppUser actor, String familyId);

  Future<Result<void>> saveDraft(AppUser actor, String familyId, HomeConfig config);

  /// Approval workflow state of the family's layout draft.
  Future<Result<WorkflowState>> workflow(AppUser actor, String familyId);

  Future<Result<void>> submit(AppUser actor, String familyId);

  Future<Result<void>> review(AppUser actor, String familyId, ReviewDecision decision, {String comment = ''});

  /// Makes the draft live now, or at [at] (a future instant) when scheduled.
  Future<Result<void>> publish(AppUser actor, String familyId, {DateTime? at});

  /// The instant a scheduled publish will go live, if one is waiting.
  Future<Result<DateTime?>> scheduledAt(AppUser actor, String familyId);

  Future<Result<void>> cancelSchedule(AppUser actor, String familyId);

  /// Takes the family's published layout down (it falls back to the default).
  Future<Result<void>> unpublish(AppUser actor, String familyId);

  /// Throws the draft away (back to what is published).
  Future<Result<void>> discardDraft(AppUser actor, String familyId);

  /// Replaces the draft with the shipped default layout (not yet published).
  Future<Result<void>> resetToDefault(AppUser actor, String familyId);

  /// Admin only: copies [from]'s published layout into [to]'s *draft* as new,
  /// family-owned records. Nothing is shared and nothing goes live.
  Future<Result<void>> copyToFamily(AppUser actor, {required String from, required String to});

  /// Previously published layouts of the family, newest first (max 10).
  Future<Result<List<HomePublication>>> history(AppUser actor, String familyId);

  /// Copies a previously published layout into the *draft* (nothing goes
  /// live until it is published again). Needs `edit` and `manage_layout`.
  Future<Result<void>> restoreToDraft(AppUser actor, String familyId, String publicationId);

  /// Counts for the family hub cards.
  Future<Result<HomeStats>> stats(AppUser actor, String familyId);

  Future<Result<List<HomeRefOption>>> options(AppUser actor, FeaturedSource source);

  Future<Result<HomeResolved?>> resolve(FeaturedSource source, String refId);
}
