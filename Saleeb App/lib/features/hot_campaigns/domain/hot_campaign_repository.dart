import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

enum HotEvent { impression, click, visit }

/// Student-facing and management API of Hot Campaigns. The mock implements it
/// on the device; a real implementation calls the (PROPOSED) backend, which
/// must make the same decisions server-side.
abstract interface class HotCampaignRepository {
  /// Fires when campaigns, their configuration or their permissions change
  /// (so open screens refresh without a new app release).
  Listenable get changes;

  /// The trusted "now" (server time in production).
  DateTime now();

  // ---- users -------------------------------------------------------------

  /// What the Home Screen should float for [user] right now: the active
  /// campaign (highest priority among those the user is eligible for), an
  /// optional teaser, an optional "back to normal" shortcut, and the next
  /// instant at which any of that changes.
  Future<Result<HotFloating>> floatingFor(AppUser user);

  /// One campaign, for the campaign page. Not-eligible users get a failure.
  Future<Result<HotCampaignView>> viewFor(AppUser user, String id);

  Future<void> track(AppUser user, String campaignId, HotEvent event);

  // ---- management (`hot_campaigns.*`) ---------------------------------------

  /// Campaigns of the families [actor] may view (all of them for the admin);
  /// [familyId] narrows to one family.
  Future<Result<List<HotCampaignView>>> list(AppUser actor, {String? familyId});

  /// The normal wheels a campaign may borrow prizes/look from (needs
  /// `hot_campaigns.view`, not wheel permissions).
  Future<Result<List<LuckyWheel>>> baseWheels(AppUser actor, String familyId);

  /// Creates or updates; the granular actions needed are derived from what
  /// changed (schedule, audience, prizes, appearance, notifications, other).
  Future<Result<HotCampaign>> save(AppUser actor, HotCampaign campaign);

  Future<Result<void>> setLifecycle(AppUser actor, String id, HotLifecycle lifecycle);
  Future<Result<void>> setEnabled(AppUser actor, String id, bool enabled);
  Future<Result<void>> delete(AppUser actor, String id);
  Future<Result<HotAnalytics>> analytics(AppUser actor, String id);

  /// Sends the notifications that are due (and were not sent before).
  /// Returns how many were created. In production this is a backend job.
  Future<int> dispatchDue();

  String newId();
}

/// What the wheel repository needs to play a campaign on the **existing**
/// wheel engine: the effective wheel, whether the user may play now, and the
/// history that counts for this run's limits.
class HotAccess {
  const HotAccess({required this.campaign, required this.wheel, required this.window, required this.runHistory, this.denyKey, this.baseWheelId});

  final HotCampaign campaign;
  final LuckyWheel wheel;
  final HotWindow? window;

  /// The user's spins of this campaign inside the current run (per-run limits).
  final List<WheelSpin> runHistory;

  /// `hot.err.*` key when the user may not spin now (not started, expired,
  /// not eligible, cooldown, max wins, …). The wheel is still returned so the
  /// page can explain.
  final String? denyKey;

  /// The normal wheel whose stock a `normal`-source campaign shares.
  final String? baseWheelId;
}

abstract interface class HotWheelGateway {
  Future<Result<HotAccess>> access(AppUser user, String wheelId, List<WheelSpin> mine);

  /// Takes one unit of a campaign-owned prize from stock (no-op for `normal`).
  Future<void> consumeOwnPrize(String campaignId, String prizeId);

  /// The campaign record (used for names in the history).
  Future<HotCampaign?> campaign(String id);
}
