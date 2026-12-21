import 'dart:math';

/// Lucky Wheel data model. Pure Dart (no Flutter) so it is fully testable and
/// maps 1:1 onto a future backend DTO.

/// A fresh random (v4) GUID: wheel ids are GUIDs end to end, the server keeps them as such.
String newWheelId() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int from, int to) => b.sublist(from, to).map((e) => e.toRadixString(16).padLeft(2, '0')).join();
  return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
}

String _s(Object? v, [String d = '']) => v is String ? v : d;

double _d(Object? v, double d) => v is num ? v.toDouble() : d;

int? _i(Object? v) => v is num ? v.toInt() : null;

bool _b(Object? v, bool d) => v is bool ? v : d;

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;

String _ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int? parseColor(Object? v) {
  if (v is! String) return null;
  var h = v.trim().replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  return h.length == 8 ? int.tryParse(h, radix: 16) : null;
}

String colorHex(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// none = "try again" style prize that grants nothing.
const prizeCategories = ['points', 'stafro', 'reward', 'voucher', 'coupon', 'badge', 'achievement', 'gift', 'custom', 'none'];

class WheelPrize {
  const WheelPrize({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.icon = 'card_giftcard',
    this.image,
    this.category = 'points',
    this.value = 0,
    this.quantity,
    this.enabled = true,
    this.weight = 1,
    this.seasonId,
    this.instructionsAr = '',
    this.instructionsEn = '',
    this.expiresAt,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;

  /// Whitelisted icon name (see the UI's icon map) or an image asset/path.
  final String icon;
  final String? image;
  final String category;

  /// Points / stafro amount, voucher value, ... (meaning depends on category).
  final int value;

  /// Remaining inventory; `null` means unlimited.
  final int? quantity;
  final bool enabled;

  /// RELATIVE weight (not a percentage). Chance = weight / sum of the weights
  /// of the prizes that can currently be won.
  final double weight;
  final String? seasonId;
  final String instructionsAr;
  final String instructionsEn;
  final DateTime? expiresAt;

  bool get isTryAgain => category == 'none';

  /// Credited to the student's balance automatically.
  bool get autoCredit => category == 'points' || category == 'stafro';

  bool get inStock => quantity == null || quantity! > 0;

  bool expired(DateTime now) => expiresAt != null && now.isAfter(expiresAt!.add(const Duration(days: 1)));

  /// Can this prize be drawn right now?
  bool winnable(DateTime now) => enabled && weight > 0 && weight.isFinite && inStock && !expired(now);

  factory WheelPrize.fromJson(Map<String, dynamic> j) => WheelPrize(
    id: _s(j['id']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    icon: _s(j['icon'], 'card_giftcard'),
    image: j['image'] as String?,
    category: prizeCategories.contains(j['category']) ? j['category'] as String : 'custom',
    value: _i(j['value']) ?? 0,
    quantity: _i(j['quantity']),
    enabled: _b(j['enabled'], true),
    weight: _d(j['weight'], 1),
    seasonId: j['seasonId'] as String?,
    instructionsAr: _s(j['instructionsAr']),
    instructionsEn: _s(j['instructionsEn']),
    expiresAt: _date(j['expiresAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'icon': icon,
    'image': image,
    'category': category,
    'value': value,
    'quantity': quantity,
    'enabled': enabled,
    'weight': weight,
    'seasonId': seasonId,
    'instructionsAr': instructionsAr,
    'instructionsEn': instructionsEn,
    'expiresAt': expiresAt == null ? null : _ymd(expiresAt!),
  };

  WheelPrize copyWith({
    String? nameAr,
    String? nameEn,
    String? descriptionAr,
    String? descriptionEn,
    String? icon,
    String? image,
    bool clearImage = false,
    String? category,
    int? value,
    int? quantity,
    bool clearQuantity = false,
    bool? enabled,
    double? weight,
    String? seasonId,
    bool clearSeason = false,
    String? instructionsAr,
    String? instructionsEn,
    DateTime? expiresAt,
    bool clearExpiry = false,
  }) => WheelPrize(
    id: id,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    descriptionAr: descriptionAr ?? this.descriptionAr,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    icon: icon ?? this.icon,
    image: clearImage ? null : (image ?? this.image),
    category: category ?? this.category,
    value: value ?? this.value,
    quantity: clearQuantity ? null : (quantity ?? this.quantity),
    enabled: enabled ?? this.enabled,
    weight: weight ?? this.weight,
    seasonId: clearSeason ? null : (seasonId ?? this.seasonId),
    instructionsAr: instructionsAr ?? this.instructionsAr,
    instructionsEn: instructionsEn ?? this.instructionsEn,
    expiresAt: clearExpiry ? null : (expiresAt ?? this.expiresAt),
  );
}

/// Visual styles ("templates") an admin can start from.
const wheelTemplates = ['classic', 'elegant', 'festive', 'minimal', 'seasonal'];

class WheelStyle {
  const WheelStyle({
    this.template = 'classic',
    this.segmentColors = const [],
    this.borderColor,
    this.centerColor,
    this.pointerColor,
    this.backgroundColor,
    this.textColor,
    this.fontScale = 1.0,
    this.sizeScale = 1.0,
    this.spinSeconds = 5.0,
    this.rotations = 6,
    this.sound = false,
    this.confetti = true,
    this.decorations = const [],
  });

  final String template;

  /// ARGB ints, cycled over the segments. Empty = derive from the theme.
  final List<int> segmentColors;
  final int? borderColor;
  final int? centerColor;
  final int? pointerColor;
  final int? backgroundColor;
  final int? textColor;
  final double fontScale;
  final double sizeScale;
  final double spinSeconds;
  final int rotations;
  final bool sound;
  final bool confetti;

  /// Decorative glyphs around the wheel (whitelisted icon names).
  final List<String> decorations;

  factory WheelStyle.fromJson(Map<String, dynamic> j) => WheelStyle(
    template: wheelTemplates.contains(j['template']) ? j['template'] as String : 'classic',
    segmentColors: [for (final c in (j['segmentColors'] as List? ?? const [])) if (parseColor(c) != null) parseColor(c)!],
    borderColor: parseColor(j['borderColor']),
    centerColor: parseColor(j['centerColor']),
    pointerColor: parseColor(j['pointerColor']),
    backgroundColor: parseColor(j['backgroundColor']),
    textColor: parseColor(j['textColor']),
    fontScale: _d(j['fontScale'], 1).clamp(0.8, 1.4),
    sizeScale: _d(j['sizeScale'], 1).clamp(0.7, 1.3),
    spinSeconds: _d(j['spinSeconds'], 5).clamp(2.0, 12.0),
    rotations: (_i(j['rotations']) ?? 6).clamp(2, 16),
    sound: _b(j['sound'], false),
    confetti: _b(j['confetti'], true),
    decorations: [for (final d in (j['decorations'] as List? ?? const [])) '$d'],
  );

  Map<String, dynamic> toJson() => {
    'template': template,
    'segmentColors': [for (final c in segmentColors) colorHex(c)],
    if (borderColor != null) 'borderColor': colorHex(borderColor!),
    if (centerColor != null) 'centerColor': colorHex(centerColor!),
    if (pointerColor != null) 'pointerColor': colorHex(pointerColor!),
    if (backgroundColor != null) 'backgroundColor': colorHex(backgroundColor!),
    if (textColor != null) 'textColor': colorHex(textColor!),
    'fontScale': fontScale,
    'sizeScale': sizeScale,
    'spinSeconds': spinSeconds,
    'rotations': rotations,
    'sound': sound,
    'confetti': confetti,
    'decorations': decorations,
  };

  WheelStyle copyWith({
    String? template,
    List<int>? segmentColors,
    int? borderColor,
    int? centerColor,
    int? pointerColor,
    int? backgroundColor,
    int? textColor,
    double? fontScale,
    double? sizeScale,
    double? spinSeconds,
    int? rotations,
    bool? sound,
    bool? confetti,
    List<String>? decorations,
  }) => WheelStyle(
    template: template ?? this.template,
    segmentColors: segmentColors ?? this.segmentColors,
    borderColor: borderColor ?? this.borderColor,
    centerColor: centerColor ?? this.centerColor,
    pointerColor: pointerColor ?? this.pointerColor,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    textColor: textColor ?? this.textColor,
    fontScale: fontScale ?? this.fontScale,
    sizeScale: sizeScale ?? this.sizeScale,
    spinSeconds: spinSeconds ?? this.spinSeconds,
    rotations: rotations ?? this.rotations,
    sound: sound ?? this.sound,
    confetti: confetti ?? this.confetti,
    decorations: decorations ?? this.decorations,
  );
}

class WheelRules {
  const WheelRules({
    this.spinsPerStudent,
    this.spinsPerDay,
    this.spinsPerWeek,
    this.cooldownHours = 0,
    this.minPoints = 0,
    this.gradeIds = const [],
    this.familyIds = const [],
    this.userIds = const [],
  });

  /// Total spins one student may ever make on this wheel; `null` = unlimited.
  /// `1` means "participate only once".
  final int? spinsPerStudent;
  final int? spinsPerDay;
  final int? spinsPerWeek;
  final int cooldownHours;
  final int minPoints;

  /// Empty list = everyone.
  final List<String> gradeIds;
  final List<String> familyIds;
  final List<String> userIds;

  factory WheelRules.fromJson(Map<String, dynamic> j) => WheelRules(
    spinsPerStudent: _i(j['spinsPerStudent']),
    spinsPerDay: _i(j['spinsPerDay']),
    spinsPerWeek: _i(j['spinsPerWeek']),
    cooldownHours: _i(j['cooldownHours']) ?? 0,
    minPoints: _i(j['minPoints']) ?? 0,
    gradeIds: [for (final e in (j['gradeIds'] as List? ?? const [])) '$e'],
    familyIds: [for (final e in (j['familyIds'] as List? ?? const [])) '$e'],
    userIds: [for (final e in (j['userIds'] as List? ?? const [])) '$e'],
  );

  Map<String, dynamic> toJson() => {
    'spinsPerStudent': spinsPerStudent,
    'spinsPerDay': spinsPerDay,
    'spinsPerWeek': spinsPerWeek,
    'cooldownHours': cooldownHours,
    'minPoints': minPoints,
    'gradeIds': gradeIds,
    'familyIds': familyIds,
    'userIds': userIds,
  };

  WheelRules copyWith({
    int? spinsPerStudent,
    bool clearTotal = false,
    int? spinsPerDay,
    bool clearDay = false,
    int? spinsPerWeek,
    bool clearWeek = false,
    int? cooldownHours,
    int? minPoints,
    List<String>? gradeIds,
    List<String>? familyIds,
    List<String>? userIds,
  }) => WheelRules(
    spinsPerStudent: clearTotal ? null : (spinsPerStudent ?? this.spinsPerStudent),
    spinsPerDay: clearDay ? null : (spinsPerDay ?? this.spinsPerDay),
    spinsPerWeek: clearWeek ? null : (spinsPerWeek ?? this.spinsPerWeek),
    cooldownHours: cooldownHours ?? this.cooldownHours,
    minPoints: minPoints ?? this.minPoints,
    gradeIds: gradeIds ?? this.gradeIds,
    familyIds: familyIds ?? this.familyIds,
    userIds: userIds ?? this.userIds,
  );
}

class LuckyWheel {
  const LuckyWheel({
    required this.id,
    this.familyId = '',
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.enabled = true,
    this.published = false,
    this.archived = false,
    this.start,
    this.end,
    this.rules = const WheelRules(),
    this.style = const WheelStyle(),
    this.seasonSkins = const {},
    this.prizes = const [],
  });

  final String id;

  /// The family that owns this wheel. Empty = not assigned (admin only).
  final String familyId;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final bool enabled;
  final bool published;
  final bool archived;
  final DateTime? start;
  final DateTime? end;
  final WheelRules rules;

  /// Default look. A seasonal skin (below) replaces it while its season is on.
  final WheelStyle style;

  /// Look per season id (the "seasonal wheel configuration"). Independent of
  /// the prizes: changing a skin never touches prizes or probabilities.
  final Map<String, WheelStyle> seasonSkins;
  final List<WheelPrize> prizes;

  /// Prizes drawn as segments, in the order they appear on the wheel.
  List<WheelPrize> get segments => [for (final p in prizes) if (p.enabled) p];

  bool get isLive => enabled && published && !archived;

  factory LuckyWheel.fromJson(Map<String, dynamic> j) => LuckyWheel(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    enabled: _b(j['enabled'], true),
    published: _b(j['published'], false),
    archived: _b(j['archived'], false),
    start: _date(j['start']),
    end: _date(j['end']),
    rules: WheelRules.fromJson(Map<String, dynamic>.from(j['rules'] as Map? ?? const {})),
    style: WheelStyle.fromJson(Map<String, dynamic>.from(j['style'] as Map? ?? const {})),
    seasonSkins: {
      for (final e in (j['seasonSkins'] as Map? ?? const {}).entries) '${e.key}': WheelStyle.fromJson(Map<String, dynamic>.from(e.value as Map)),
    },
    prizes: [for (final p in (j['prizes'] as List? ?? const [])) WheelPrize.fromJson(Map<String, dynamic>.from(p as Map))],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'enabled': enabled,
    'published': published,
    'archived': archived,
    'start': start == null ? null : _ymd(start!),
    'end': end == null ? null : _ymd(end!),
    'rules': rules.toJson(),
    'style': style.toJson(),
    'seasonSkins': {for (final e in seasonSkins.entries) e.key: e.value.toJson()},
    'prizes': [for (final p in prizes) p.toJson()],
  };

  LuckyWheel copyWith({
    String? familyId,
    String? nameAr,
    String? nameEn,
    String? descriptionAr,
    String? descriptionEn,
    bool? enabled,
    bool? published,
    bool? archived,
    DateTime? start,
    bool clearStart = false,
    DateTime? end,
    bool clearEnd = false,
    WheelRules? rules,
    WheelStyle? style,
    Map<String, WheelStyle>? seasonSkins,
    List<WheelPrize>? prizes,
  }) => LuckyWheel(
    id: id,
    familyId: familyId ?? this.familyId,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    descriptionAr: descriptionAr ?? this.descriptionAr,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    enabled: enabled ?? this.enabled,
    published: published ?? this.published,
    archived: archived ?? this.archived,
    start: clearStart ? null : (start ?? this.start),
    end: clearEnd ? null : (end ?? this.end),
    rules: rules ?? this.rules,
    style: style ?? this.style,
    seasonSkins: seasonSkins ?? this.seasonSkins,
    prizes: prizes ?? this.prizes,
  );
}

/// One recorded spin.
class WheelSpin {
  const WheelSpin({
    required this.id,
    required this.wheelId,
    required this.userId,
    required this.prizeId,
    required this.prizeNameAr,
    required this.prizeNameEn,
    required this.category,
    required this.value,
    required this.at,
    this.gradeId,
    this.familyId,
    this.collected = false,
    this.key,
    this.campaignId,
    this.spinType = 'free',
  });

  final String id;
  final String wheelId;
  final String userId;
  final String prizeId;
  final String prizeNameAr;
  final String prizeNameEn;
  final String category;
  final int value;
  final DateTime at;
  final String? gradeId;
  final String? familyId;

  /// Physical/voucher prizes: has the student collected it?
  final bool collected;

  /// Idempotency key supplied by the client (prevents double submission).
  final String? key;

  /// The hot campaign this spin belongs to (`null` = regular wheel mode).
  final String? campaignId;

  /// `free` (daily limit) or `points` (extra spin bought with points).
  final String spinType;

  bool get isPaid => spinType == 'points';
  bool get isWin => category != 'none';

  factory WheelSpin.fromJson(Map<String, dynamic> j) => WheelSpin(
    id: _s(j['id']),
    wheelId: _s(j['wheelId']),
    userId: _s(j['userId']),
    prizeId: _s(j['prizeId']),
    prizeNameAr: _s(j['prizeNameAr']),
    prizeNameEn: _s(j['prizeNameEn']),
    category: _s(j['category'], 'none'),
    value: _i(j['value']) ?? 0,
    at: DateTime.tryParse(_s(j['at'])) ?? DateTime.fromMillisecondsSinceEpoch(0),
    gradeId: j['gradeId'] as String?,
    familyId: j['familyId'] as String?,
    collected: _b(j['collected'], false),
    key: j['key'] as String?,
    campaignId: j['campaignId'] as String?,
    spinType: _s(j['spinType'], 'free'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'wheelId': wheelId,
    'userId': userId,
    'prizeId': prizeId,
    'prizeNameAr': prizeNameAr,
    'prizeNameEn': prizeNameEn,
    'category': category,
    'value': value,
    'at': at.toIso8601String(),
    'gradeId': gradeId,
    'familyId': familyId,
    'collected': collected,
    'key': key,
    'campaignId': campaignId,
    'spinType': spinType,
  };

  WheelSpin copyWith({bool? collected}) => WheelSpin(
    id: id,
    wheelId: wheelId,
    userId: userId,
    prizeId: prizeId,
    prizeNameAr: prizeNameAr,
    prizeNameEn: prizeNameEn,
    category: category,
    value: value,
    at: at,
    gradeId: gradeId,
    familyId: familyId,
    collected: collected ?? this.collected,
    key: key,
    campaignId: campaignId,
    spinType: spinType,
  );
}

/// Global wheel settings (admin).
class WheelSettings {
  const WheelSettings({this.enabled = true, this.skinOverrideSeasonId});

  /// Master switch for the whole Lucky Wheel feature.
  final bool enabled;

  /// Manual override of the wheel's SEASONAL LOOK (a season id, or `null` =
  /// follow the active season automatically).
  final String? skinOverrideSeasonId;

  factory WheelSettings.fromJson(Map<String, dynamic> j) =>
      WheelSettings(enabled: _b(j['enabled'], true), skinOverrideSeasonId: j['skinOverrideSeasonId'] as String?);

  Map<String, dynamic> toJson() => {'enabled': enabled, 'skinOverrideSeasonId': skinOverrideSeasonId};

  WheelSettings copyWith({bool? enabled, String? skinOverrideSeasonId, bool clearOverride = false}) => WheelSettings(
    enabled: enabled ?? this.enabled,
    skinOverrideSeasonId: clearOverride ? null : (skinOverrideSeasonId ?? this.skinOverrideSeasonId),
  );
}
