import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_redemption.dart' show PrizeRedemption, WheelAuditEntry;
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_engine.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

/// What the student screen needs to render one wheel.
class WheelStatus {
  const WheelStatus({
    required this.wheel,
    required this.eligibility,
    required this.history,
    required this.report,
    this.mode = WheelMode.regular,
    this.config,
    this.allowance,
    this.extraCost = 0,
    this.balance = 0,
    this.buyBlock,
    this.campaignId,
    this.campaignEnd,
  });

  final LuckyWheel wheel;
  final Eligibility eligibility;

  /// This user's spins on this wheel / campaign (newest first).
  final List<WheelSpin> history;
  final WeightReport report;

  /// `regular` or `hot`: the two operating modes of the one engine.
  final WheelMode mode;

  /// The family's configuration (limits, reset policy, points rules).
  final FamilyWheelConfig? config;

  /// Free + extra spins left and the next free-spin time.
  final SpinAllowance? allowance;

  /// Points one extra spin costs here (campaign override or family default).
  final int extraCost;

  /// The user's points balance.
  final int balance;

  /// Why an extra spin cannot be bought now (`lw.err.*`), `null` = can buy.
  final String? buyBlock;
  final String? campaignId;

  /// Hot mode: the end of the running campaign window (for the countdown).
  final DateTime? campaignEnd;
}

class SpinOutcome {
  const SpinOutcome({required this.spin, required this.prize, required this.segmentIndex, required this.remaining, required this.fallback});

  final WheelSpin spin;
  final WheelPrize prize;
  final int segmentIndex;
  final int? remaining;
  final bool fallback;
}

class SpinFilter {
  const SpinFilter({this.from, this.to, this.prizeId, this.userId, this.gradeId, this.familyId, this.wheelId});

  final DateTime? from;
  final DateTime? to;
  final String? prizeId;
  final String? userId;
  final String? gradeId;
  final String? familyId;
  final String? wheelId;

  bool matches(WheelSpin s) {
    if (from != null && s.at.isBefore(DateTime(from!.year, from!.month, from!.day))) return false;
    if (to != null && !s.at.isBefore(DateTime(to!.year, to!.month, to!.day).add(const Duration(days: 1)))) return false;
    if (prizeId != null && s.prizeId != prizeId) return false;
    if (userId != null && s.userId != userId) return false;
    if (gradeId != null && s.gradeId != gradeId) return false;
    if (familyId != null && s.familyId != familyId) return false;
    if (wheelId != null && s.wheelId != wheelId) return false;
    return true;
  }

  SpinFilter copyWith({
    DateTime? from,
    DateTime? to,
    String? prizeId,
    String? userId,
    String? gradeId,
    String? familyId,
    String? wheelId,
    bool clearFrom = false,
    bool clearTo = false,
    bool clearPrize = false,
    bool clearUser = false,
    bool clearGrade = false,
    bool clearFamily = false,
    bool clearWheel = false,
  }) => SpinFilter(
    from: clearFrom ? null : (from ?? this.from),
    to: clearTo ? null : (to ?? this.to),
    prizeId: clearPrize ? null : (prizeId ?? this.prizeId),
    userId: clearUser ? null : (userId ?? this.userId),
    gradeId: clearGrade ? null : (gradeId ?? this.gradeId),
    familyId: clearFamily ? null : (familyId ?? this.familyId),
    wheelId: clearWheel ? null : (wheelId ?? this.wheelId),
  );
}

/// Aggregates for the admin analytics page (pure; computed from spins).
class WheelAnalytics {
  const WheelAnalytics({
    required this.totalSpins,
    required this.winners,
    required this.uniqueStudents,
    required this.byPrize,
    required this.byDay,
    required this.byGrade,
    required this.byFamily,
  });

  final int totalSpins;

  /// Spins that won something (not "try again").
  final int winners;
  final int uniqueStudents;

  /// prize name -> count (sorted by count desc).
  final List<MapEntry<String, int>> byPrize;

  /// yyyy-MM-dd -> count (ascending).
  final List<MapEntry<String, int>> byDay;
  final List<MapEntry<String, int>> byGrade;
  final List<MapEntry<String, int>> byFamily;

  factory WheelAnalytics.from(List<WheelSpin> spins, {required bool arabic}) {
    List<MapEntry<String, int>> tally(String Function(WheelSpin) key, {bool sortByCount = true}) {
      final m = <String, int>{};
      for (final s in spins) {
        final k = key(s);
        m[k] = (m[k] ?? 0) + 1;
      }
      final l = m.entries.toList();
      l.sort(sortByCount ? (a, b) => b.value.compareTo(a.value) : (a, b) => a.key.compareTo(b.key));
      return l;
    }

    String day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return WheelAnalytics(
      totalSpins: spins.length,
      winners: spins.where((s) => s.isWin).length,
      uniqueStudents: spins.map((s) => s.userId).toSet().length,
      byPrize: tally((s) => arabic ? s.prizeNameAr : s.prizeNameEn),
      byDay: tally((s) => day(s.at), sortByCount: false),
      byGrade: tally((s) => s.gradeId ?? '—'),
      byFamily: tally((s) => s.familyId ?? '—'),
    );
  }
}

/// Backend seam. The mock implementation runs on the device; the production
/// implementation must make [spin] a SERVER-SIDE operation (selection,
/// inventory decrement and recording in one transaction): never trust the
/// client with valuable prizes.
abstract interface class WheelRepository {
  Future<Result<WheelSettings>> settings();

  Future<Result<void>> saveSettings(AppUser actor, WheelSettings settings);

  /// Every wheel including drafts and archived (admin).
  Future<Result<List<LuckyWheel>>> allWheels(AppUser actor);

  /// Published, enabled wheels for the student screen.
  Future<Result<List<LuckyWheel>>> liveWheels(AppUser user);

  Future<Result<WheelStatus>> status(AppUser user, String wheelId);

  /// The effective wheel of a Hot Campaign (`hot:<campaignId>`), built on this
  /// same wheel model. Fails when the user may not see the campaign.
  Future<Result<LuckyWheel>> hotWheel(AppUser user, String campaignId);

  /// [key] makes the call idempotent (double taps / retries return the first
  /// outcome instead of spinning twice).
  Future<Result<SpinOutcome>> spin(AppUser user, String wheelId, String key);

  Future<Result<void>> collect(AppUser user, String spinId);

  Future<Result<void>> saveWheel(AppUser actor, LuckyWheel wheel);

  Future<Result<void>> archiveWheel(AppUser actor, String id, {bool archived = true});

  /// Only wheels that were never spun can be deleted; others are archived.
  Future<Result<void>> deleteWheel(AppUser actor, String id);

  Future<Result<List<WheelSpin>>> history(AppUser actor, SpinFilter filter);

  // ---- family scope ---------------------------------------------------------

  /// The wheels of ONE family (needs `view` in that family).
  Future<Result<List<LuckyWheel>>> familyWheels(AppUser actor, String familyId);

  /// The family's limits, reset policy and points rules (needs `view`).
  Future<Result<FamilyWheelConfig>> familyConfig(AppUser actor, String familyId);

  /// The granular action needed is derived from what changed: limits and
  /// reset policy = `manage_daily_limits`, points rules = `manage_points_spins`,
  /// anything else = `manage_settings`.
  Future<Result<void>> saveFamilyConfig(AppUser actor, FamilyWheelConfig config);

  /// Buys ONE extra spin with points. Atomic and idempotent per [key]: a retry
  /// returns the first purchase and never deducts twice.
  Future<Result<ExtraSpin>> buyExtraSpin(AppUser user, String wheelId, String key);

  /// This user's own spins with the wheel/campaign names and redemption.
  Future<Result<List<MySpin>>> myHistory(AppUser user);

  Future<Result<List<PrizeRedemption>>> redemptions(AppUser actor, String familyId);

  Future<Result<void>> setRedemption(AppUser actor, String id, RedemptionStatus status, {String note = ''});

  Future<Result<FamilyWheelStats>> familyStats(AppUser actor, String familyId);

  Future<Result<List<WheelAuditEntry>>> audit(AppUser actor, String familyId);

  /// Extra-spin purchases of one family (the points transactions).
  Future<Result<List<ExtraSpin>>> pointsTransactions(AppUser actor, String familyId);
}

/// A row of "my history": date, family wheel, campaign, prize, free or paid,
/// redemption status.
class MySpin {
  const MySpin({required this.spin, required this.wheelNameAr, required this.wheelNameEn, this.campaignNameAr, this.campaignNameEn, this.redemption});

  final WheelSpin spin;
  final String wheelNameAr;
  final String wheelNameEn;
  final String? campaignNameAr;
  final String? campaignNameEn;
  final PrizeRedemption? redemption;
}

/// Per-family analytics (the admin sees one per family; others only theirs).
class FamilyWheelStats {
  const FamilyWheelStats({
    required this.familyId,
    required this.totalSpins,
    required this.uniqueParticipants,
    required this.freeSpins,
    required this.pointsSpins,
    required this.pointsSpent,
    required this.byPrize,
    required this.byCampaign,
    required this.redemptions,
    required this.lowStock,
    required this.inventory,
  });

  final String familyId;
  final int totalSpins;
  final int uniqueParticipants;
  final int freeSpins;
  final int pointsSpins;
  final int pointsSpent;

  /// Prize id → times won (prize distribution).
  final Map<String, int> byPrize;

  /// Campaign id → spins.
  final Map<String, int> byCampaign;
  final Map<RedemptionStatus, int> redemptions;

  /// Prizes at or under the family's low-stock threshold: `wheelId/prizeId` → left.
  final Map<String, int> lowStock;

  /// `wheelId/prizeId` → remaining (finite stock only).
  final Map<String, int> inventory;
}
