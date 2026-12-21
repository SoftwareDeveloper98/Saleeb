import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';

class TourDraft {
  const TourDraft({required this.config, required this.hasChanges});

  final TourConfig config;
  final bool hasChanges;
}

/// Counts for the family hub cards.
class TourFamilyStats {
  const TourFamilyStats({required this.activePages, required this.activeCampaigns, required this.totalCampaigns, required this.status, this.scheduledAt});

  /// Slides of the enabled campaigns in the published config.
  final int activePages;
  final int activeCampaigns;
  final int totalCampaigns;
  final ContentStatus status;
  final DateTime? scheduledAt;
}

/// Internal (after-login) onboarding, the "In-App Introduction". Independent
/// from the first-install onboarding: own config, own drafts, own per-user
/// completion tracking, and **one config per family**.
///
/// End-user methods derive the family from the *user*. Management methods
/// take the family being managed and re-check that the actor may manage it.
abstract interface class InternalOnboardingRepository {
  /// The family's published config. Non-admins always get their own family;
  /// [familyId] is honoured only for the admin.
  Future<Result<TourConfig>> published(AppUser viewer, {String? familyId});

  // ---- management (`onboarding_internal.*`)
  Future<Result<TourDraft>> draft(AppUser actor, String familyId);

  Future<Result<void>> saveDraft(AppUser actor, String familyId, TourConfig config);

  Future<Result<WorkflowState>> workflow(AppUser actor, String familyId);

  Future<Result<void>> submit(AppUser actor, String familyId);

  Future<Result<void>> review(AppUser actor, String familyId, ReviewDecision decision, {String comment = ''});

  /// Makes the draft live now or at [at]. Campaigns in [reshow] get a new
  /// revision so people who already finished them see them again; every other
  /// campaign keeps its revision (and so its completion state).
  Future<Result<void>> publish(AppUser actor, String familyId, {DateTime? at, Set<String> reshow = const {}});

  Future<Result<DateTime?>> scheduledAt(AppUser actor, String familyId);

  Future<Result<void>> cancelSchedule(AppUser actor, String familyId);

  Future<Result<void>> unpublish(AppUser actor, String familyId);

  Future<Result<void>> discardDraft(AppUser actor, String familyId);

  Future<Result<void>> resetToDefault(AppUser actor, String familyId);

  /// Admin only: copies [from]'s published config into [to]'s draft as new records.
  Future<Result<void>> copyToFamily(AppUser actor, {required String from, required String to});

  Future<Result<Map<String, TourStats>>> stats(AppUser actor, String familyId);

  Future<Result<TourFamilyStats>> familyStats(AppUser actor, String familyId);

  /// Groups of a family a campaign can target, filtered to what [actor] may use.
  Future<Result<List<TourGroupOption>>> targetableGroups(AppUser actor, String familyId);

  // ---- end users (family = the user's own)
  /// The campaign to show [user] now, or `null`. [route] is the screen the
  /// user just opened (`featureOpen` campaigns), `null` for the home page.
  Future<Result<TourPlan?>> pending(AppUser user, {String? route, String? seasonId});

  Future<Result<void>> markShown(AppUser user, String campaignId);

  Future<Result<void>> markCompleted(AppUser user, String campaignId);

  Future<Result<void>> markSkipped(AppUser user, String campaignId);

  /// Finished campaigns the user may watch again.
  Future<Result<List<TourCampaign>>> replayable(AppUser user);

  /// A campaign's plan for replay or preview, ignoring every rule.
  /// Staff who may view the module see the draft of [familyId] (admin) or of
  /// their own family; everyone else gets the published config of their own family.
  Future<Result<TourPlan?>> planFor(AppUser user, String campaignId, {String? seasonId, String? familyId});
}

class TourGroupOption {
  const TourGroupOption({required this.id, required this.name});

  final String id;
  final String name;
}
