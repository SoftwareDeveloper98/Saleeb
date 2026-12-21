library;

import 'package:saleeb_app/features/family_content/domain/content_core.dart' show CairoTime;

/// Pure rules of the family-scoped Lucky Wheel. No Flutter, no storage: the
/// repository (mock now, backend later) applies them, the tests pin them.

/// The two operating modes of the ONE wheel engine.
enum WheelMode { regular, hot }

/// How a daily free-spin limit resets. Chosen per family; never mixed.
enum ResetPolicy {
  /// A free spin comes back exactly 24 hours after it was used.
  rolling24h,

  /// All free spins come back at 00:00 Cairo time.
  calendarDay,
}

/// Free spins of one mode (`regular` or `hot`).
class ModeLimit {
  const ModeLimit({this.enabled = true, this.freePerDay = 1});

  final bool enabled;

  /// Free spins per reset window. 0 = only extra (points) spins.
  final int freePerDay;

  Map<String, dynamic> toJson() => {'enabled': enabled, 'freePerDay': freePerDay};

  factory ModeLimit.fromJson(Object? j) {
    if (j is! Map) return const ModeLimit();
    return ModeLimit(enabled: j['enabled'] != false, freePerDay: _int(j['freePerDay'], 1).clamp(0, 1000));
  }

  ModeLimit copyWith({bool? enabled, int? freePerDay}) => ModeLimit(enabled: enabled ?? this.enabled, freePerDay: freePerDay ?? this.freePerDay);
}

/// Extra spins bought with points (الاستفرون).
class PointsSpinRules {
  const PointsSpinRules({this.enabled = false, this.pointsPerSpin = 10, this.maxExtraPerDay = 3, this.allowRegular = true, this.allowHot = true});

  final bool enabled;
  final int pointsPerSpin;
  final int maxExtraPerDay;
  final bool allowRegular;
  final bool allowHot;

  bool allows(WheelMode m) => enabled && (m == WheelMode.regular ? allowRegular : allowHot);

  Map<String, dynamic> toJson() => {'enabled': enabled, 'pointsPerSpin': pointsPerSpin, 'maxExtraPerDay': maxExtraPerDay, 'allowRegular': allowRegular, 'allowHot': allowHot};

  factory PointsSpinRules.fromJson(Object? j) {
    if (j is! Map) return const PointsSpinRules();
    return PointsSpinRules(
      enabled: j['enabled'] == true,
      pointsPerSpin: _int(j['pointsPerSpin'], 10).clamp(1, 1000000),
      maxExtraPerDay: _int(j['maxExtraPerDay'], 3).clamp(0, 1000),
      allowRegular: j['allowRegular'] != false,
      allowHot: j['allowHot'] != false,
    );
  }

  PointsSpinRules copyWith({bool? enabled, int? pointsPerSpin, int? maxExtraPerDay, bool? allowRegular, bool? allowHot}) => PointsSpinRules(
    enabled: enabled ?? this.enabled,
    pointsPerSpin: pointsPerSpin ?? this.pointsPerSpin,
    maxExtraPerDay: maxExtraPerDay ?? this.maxExtraPerDay,
    allowRegular: allowRegular ?? this.allowRegular,
    allowHot: allowHot ?? this.allowHot,
  );
}

/// Everything a family decides about its own wheel (one record per family).
class FamilyWheelConfig {
  const FamilyWheelConfig({
    required this.familyId,
    this.enabled = true,
    this.regular = const ModeLimit(),
    this.hot = const ModeLimit(),
    this.reset = ResetPolicy.calendarDay,
    this.points = const PointsSpinRules(),
    this.lowStockThreshold = 3,
    this.titleAr = '',
    this.titleEn = '',
  });

  final String familyId;
  final bool enabled;
  final ModeLimit regular;
  final ModeLimit hot;
  final ResetPolicy reset;
  final PointsSpinRules points;

  /// A prize with this many left (or fewer) is flagged "low stock".
  final int lowStockThreshold;
  final String titleAr;
  final String titleEn;

  ModeLimit limitOf(WheelMode m) => m == WheelMode.regular ? regular : hot;

  /// `null` when valid, otherwise a `lw.v.*` translation key.
  String? validate() {
    if (familyId.isEmpty) return 'lw.v.family';
    if (regular.freePerDay < 0 || hot.freePerDay < 0) return 'lw.v.limit';
    if (points.enabled && points.pointsPerSpin <= 0) return 'lw.v.cost';
    if (points.maxExtraPerDay < 0) return 'lw.v.maxExtra';
    if (lowStockThreshold < 0) return 'lw.v.lowStock';
    return null;
  }

  Map<String, dynamic> toJson() => {
    'familyId': familyId,
    'enabled': enabled,
    'regular': regular.toJson(),
    'hot': hot.toJson(),
    'reset': reset.name,
    'points': points.toJson(),
    'lowStockThreshold': lowStockThreshold,
    'titleAr': titleAr,
    'titleEn': titleEn,
  };

  factory FamilyWheelConfig.fromJson(Map<String, dynamic> j) => FamilyWheelConfig(
    familyId: '${j['familyId'] ?? ''}',
    enabled: j['enabled'] != false,
    regular: ModeLimit.fromJson(j['regular']),
    hot: ModeLimit.fromJson(j['hot']),
    reset: ResetPolicy.values.where((e) => e.name == j['reset']).firstOrNull ?? ResetPolicy.calendarDay,
    points: PointsSpinRules.fromJson(j['points']),
    lowStockThreshold: _int(j['lowStockThreshold'], 3).clamp(0, 100000),
    titleAr: '${j['titleAr'] ?? ''}',
    titleEn: '${j['titleEn'] ?? ''}',
  );

  FamilyWheelConfig copyWith({
    bool? enabled,
    ModeLimit? regular,
    ModeLimit? hot,
    ResetPolicy? reset,
    PointsSpinRules? points,
    int? lowStockThreshold,
    String? titleAr,
    String? titleEn,
  }) => FamilyWheelConfig(
    familyId: familyId,
    enabled: enabled ?? this.enabled,
    regular: regular ?? this.regular,
    hot: hot ?? this.hot,
    reset: reset ?? this.reset,
    points: points ?? this.points,
    lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
  );
}

/// One spin as the limit logic sees it.
class SpinMark {
  const SpinMark({required this.at, required this.free});

  final DateTime at;

  /// `true` = a free spin (counts against the daily limit); `false` = an extra
  /// spin that was bought with points.
  final bool free;
}

/// How many spins a user has right now, and when the next free one comes.
class SpinAllowance {
  const SpinAllowance({required this.freeTotal, required this.freeLeft, required this.extraLeft, this.nextFreeAt, this.extraBoughtInWindow = 0});

  final int freeTotal;
  final int freeLeft;

  /// Bought spins that are still unused.
  final int extraLeft;

  /// When the next free spin becomes available (`null` = a free spin is
  /// available now, or the limit is 0).
  final DateTime? nextFreeAt;

  /// Extra spins bought inside the current reset window (for the daily cap).
  final int extraBoughtInWindow;

  int get total => freeLeft + extraLeft;
  bool get canSpin => total > 0;
}

abstract final class WheelLimits {
  static const day = Duration(hours: 24);

  /// Start of the reset window containing [now].
  static DateTime windowStart(ResetPolicy p, DateTime now) => p == ResetPolicy.calendarDay ? CairoTime.startOfDay(now) : now.toUtc().subtract(day);

  /// Free spins left and the next free-spin time.
  ///
  /// [freeSpinTimes] are the instants of the user's FREE spins of this scope
  /// (this wheel, or this campaign), in any order.
  static ({int left, DateTime? nextAt}) free({required ResetPolicy policy, required int perDay, required Iterable<DateTime> freeSpinTimes, required DateTime now}) {
    if (perDay <= 0) return (left: 0, nextAt: null);
    final start = windowStart(policy, now);
    final used = [for (final t in freeSpinTimes) if (!t.toUtc().isBefore(start) && !t.toUtc().isAfter(now.toUtc())) t.toUtc()]..sort();
    final left = (perDay - used.length).clamp(0, perDay);
    if (left > 0) return (left: left, nextAt: null);
    final next = policy == ResetPolicy.calendarDay
        ? CairoTime.startOfNextDay(now)
        // The oldest spin in the window leaves it first: that frees one spin.
        // With perDay spins used, the one that frees a slot is used[len - perDay].
        : used[used.length - perDay].add(day);
    return (left: 0, nextAt: next);
  }

  /// Extra (bought) spins bought inside the window.
  static int boughtInWindow({required ResetPolicy policy, required Iterable<DateTime> purchaseTimes, required DateTime now}) {
    final start = windowStart(policy, now);
    return purchaseTimes.where((t) => !t.toUtc().isBefore(start) && !t.toUtc().isAfter(now.toUtc())).length;
  }

  static SpinAllowance allowance({
    required ResetPolicy policy,
    required int freePerDay,
    required Iterable<DateTime> freeSpinTimes,
    required Iterable<DateTime> purchaseTimes,
    required int unusedExtras,
    required DateTime now,
  }) {
    final f = free(policy: policy, perDay: freePerDay, freeSpinTimes: freeSpinTimes, now: now);
    return SpinAllowance(
      freeTotal: freePerDay,
      freeLeft: f.left,
      extraLeft: unusedExtras < 0 ? 0 : unusedExtras,
      nextFreeAt: f.nextAt,
      extraBoughtInWindow: boughtInWindow(policy: policy, purchaseTimes: purchaseTimes, now: now),
    );
  }

  /// Why an extra spin cannot be bought (`lw.err.*` key), or `null`.
  static String? purchaseBlock({required PointsSpinRules rules, required WheelMode mode, required int cost, required int balance, required int boughtInWindow}) {
    if (!rules.allows(mode)) return 'lw.err.pointsOff';
    if (cost <= 0) return 'lw.err.badCost';
    if (boughtInWindow >= rules.maxExtraPerDay) return 'lw.err.extraCap';
    if (balance < cost) return 'lw.err.noPoints';
    return null;
  }
}

/// A points-bought extra spin (`LuckyWheelAdditionalSpin` + its transaction).
enum ExtraStatus { granted, used, failed }

class ExtraSpin {
  const ExtraSpin({
    required this.id,
    required this.key,
    required this.userId,
    required this.familyId,
    required this.wheelId,
    required this.mode,
    required this.points,
    required this.at,
    this.campaignId,
    this.spins = 1,
    this.status = ExtraStatus.granted,
    this.usedBySpinId,
  });

  final String id;

  /// Idempotency key: a retried purchase returns this record, never a second.
  final String key;
  final String userId;
  final String familyId;
  final String wheelId;
  final String? campaignId;
  final WheelMode mode;

  /// Points deducted.
  final int points;
  final int spins;
  final DateTime at;
  final ExtraStatus status;
  final String? usedBySpinId;

  bool get unused => status == ExtraStatus.granted;

  ExtraSpin markUsed(String spinId) => ExtraSpin(
    id: id, key: key, userId: userId, familyId: familyId, wheelId: wheelId, mode: mode, points: points, at: at,
    campaignId: campaignId, spins: spins, status: ExtraStatus.used, usedBySpinId: spinId,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'key': key, 'userId': userId, 'familyId': familyId, 'wheelId': wheelId, 'campaignId': campaignId, 'mode': mode.name,
    'points': points, 'spins': spins, 'at': CairoTime.iso(at), 'status': status.name, 'usedBySpinId': usedBySpinId,
  };

  factory ExtraSpin.fromJson(Map<String, dynamic> j) => ExtraSpin(
    id: '${j['id']}', key: '${j['key']}', userId: '${j['userId']}', familyId: '${j['familyId']}', wheelId: '${j['wheelId']}',
    campaignId: j['campaignId'] as String?, mode: WheelMode.values.where((e) => e.name == j['mode']).firstOrNull ?? WheelMode.regular,
    points: _int(j['points'], 0), spins: _int(j['spins'], 1), at: CairoTime.parse(j['at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    status: ExtraStatus.values.where((e) => e.name == j['status']).firstOrNull ?? ExtraStatus.granted, usedBySpinId: j['usedBySpinId'] as String?,
  );
}

/// Prize hand-over workflow, handled by managers of the winner's family.
enum RedemptionStatus { pending, approved, redeemed, rejected, expired }

abstract final class RedemptionFlow {
  static const _next = {
    RedemptionStatus.pending: {RedemptionStatus.approved, RedemptionStatus.rejected, RedemptionStatus.expired},
    RedemptionStatus.approved: {RedemptionStatus.redeemed, RedemptionStatus.rejected, RedemptionStatus.expired},
    RedemptionStatus.redeemed: <RedemptionStatus>{},
    RedemptionStatus.rejected: <RedemptionStatus>{},
    RedemptionStatus.expired: <RedemptionStatus>{},
  };

  static bool canMove(RedemptionStatus from, RedemptionStatus to) => (_next[from] ?? const {}).contains(to);

  static bool isFinal(RedemptionStatus s) => (_next[s] ?? const {}).isEmpty;
}

/// Actions of the Lucky Wheel module (`lucky_wheel`). Every one is separate:
/// holding "create campaign" never implies "publish campaign".
abstract final class WheelPerm {
  static const module = 'lucky_wheel';
  static const view = 'view';
  static const manageAppearance = 'manage_appearance';
  static const manageSettings = 'manage_settings';
  static const addPrize = 'add_prize';
  static const editPrize = 'edit_prize';
  static const deletePrize = 'delete_prize';
  static const manageInventory = 'manage_inventory';
  static const editProbabilities = 'edit_probabilities';
  static const createCampaign = 'create_campaign';
  static const editCampaign = 'edit_campaign';
  static const deleteCampaign = 'delete_campaign';
  static const publishCampaign = 'publish_campaign';
  static const scheduleCampaign = 'schedule_campaign';
  static const manageLimits = 'manage_daily_limits';
  static const managePoints = 'manage_points_spins';
  static const viewHistory = 'view_history';
  static const viewAnalytics = 'view_analytics';
  static const manageRedemptions = 'manage_redemptions';

  static const all = [
    view, manageAppearance, manageSettings, addPrize, editPrize, deletePrize, manageInventory, editProbabilities, createCampaign, editCampaign,
    deleteCampaign, publishCampaign, scheduleCampaign, manageLimits, managePoints, viewHistory, viewAnalytics, manageRedemptions,
  ];

  static const _secretary = {
    view, manageAppearance, manageSettings, addPrize, editPrize, deletePrize, manageInventory, editProbabilities, createCampaign, editCampaign,
    deleteCampaign, publishCampaign, scheduleCampaign, manageLimits, managePoints, viewHistory, viewAnalytics, manageRedemptions,
  };
  static const _assistant = {view, addPrize, editPrize, manageInventory, createCampaign, editCampaign, viewHistory, manageRedemptions};
  static const _servant = {view, viewHistory};

  /// Role defaults (`role` = `UserRole.id`); explicit grants of the admin win.
  static bool defaultAllows(String roleId, String action) => switch (roleId) {
    'admin' => true,
    'secretary' => _secretary.contains(action),
    'assistant_secretary' || 'assistantSecretary' => _assistant.contains(action),
    'servant' => _servant.contains(action),
    _ => false,
  };
}

/// Overlap rule: one family never has two campaigns running at the same time
/// unless they have different priorities (an explicit priority rule).
abstract final class CampaignOverlap {
  /// `true` when [a] and [b] belong to the same family, would run at the same
  /// time and have the same priority (so nothing says which one wins).
  static bool conflict({
    required String familyA,
    required String familyB,
    required int priorityA,
    required int priorityB,
    required DateTime startA,
    required DateTime endA,
    required DateTime startB,
    required DateTime endB,
  }) {
    if (familyA != familyB || priorityA != priorityB) return false;
    return startA.isBefore(endB) && startB.isBefore(endA);
  }
}

/// A spin that was accepted before a campaign's end completes normally; only
/// NEW spins are refused after the end.
abstract final class SpinAcceptance {
  /// `true` when a spin requested at [requestedAt] may still be accepted for a
  /// campaign window ending at [end]. The result of an accepted spin is stored
  /// with the spin, so replaying its idempotency key after the end returns the
  /// same prize instead of an error.
  static bool accept({required DateTime requestedAt, required DateTime end}) => requestedAt.toUtc().isBefore(end.toUtc());
}

int _int(Object? v, int d) => v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? d : d);
