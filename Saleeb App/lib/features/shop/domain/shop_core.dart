/// Pure rules of the family Shop: currency, products, offers, pricing, wallet
/// ledger, orders, permissions. No Flutter imports, so all of it is
/// unit-testable and can move to a backend unchanged.
///
/// Every record carries a `familyId`. The balance of a student is the ONE
/// authoritative wallet balance (the existing points balance of that student);
/// [CurrencyTransaction] is the immutable ledger beside it.
library;

import 'package:saleeb_app/features/family_content/domain/content_core.dart' show CairoTime;

/// Upper bound for a single shop purchase quantity (mirrored by the API).
const maxShopQuantity = 10;

// ───────────────────────────── helpers

String _s(Object? v, [String d = '']) => v == null ? d : '$v';
int? _i(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');
bool _b(Object? v, [bool d = false]) => v is bool ? v : d;
DateTime? _dt(Object? v) => v == null ? null : DateTime.tryParse('$v')?.toUtc();
List<String> _sl(Object? v) => v is List ? [for (final e in v) '$e'] : const [];

// ───────────────────────────── currency

enum CurrencyFormat {
  amountName, // 100 استافرو
  nameAmount, // استافرو 100
  amountIcon; // 100 ⭐ (icon only)

  static CurrencyFormat parse(Object? v) => CurrencyFormat.values.firstWhere((e) => e.name == '$v', orElse: () => CurrencyFormat.amountName);
}

/// The virtual currency of ONE family. Nothing here is global.
class ShopCurrency {
  const ShopCurrency({
    this.nameAr = '',
    this.nameEn = '',
    this.pluralAr = '',
    this.pluralEn = '',
    this.icon = 'stars',
    this.color = '#C9A227',
    this.format = CurrencyFormat.amountName,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.active = true,
  });

  final String nameAr;
  final String nameEn;
  final String pluralAr;
  final String pluralEn;

  /// A material icon key (`stars`, `diamond`, …) or an asset / http path.
  final String icon;
  final String color;
  final CurrencyFormat format;
  final String descriptionAr;
  final String descriptionEn;
  final bool active;

  bool get isImageIcon => icon.contains('/') || icon.contains('.');

  String name(bool ar, {int n = 1}) {
    final plural = n != 1;
    final v = ar ? (plural && pluralAr.isNotEmpty ? pluralAr : nameAr) : (plural && pluralEn.isNotEmpty ? pluralEn : nameEn);
    return v.isNotEmpty ? v : (ar ? nameEn : nameAr);
  }

  /// "100 استافرو" / "استافرو 100" / "100" (when the icon is shown instead).
  String format_(int amount, bool ar) => switch (format) {
    CurrencyFormat.amountName => '$amount ${name(ar, n: amount.abs())}',
    CurrencyFormat.nameAmount => '${name(ar, n: amount.abs())} $amount',
    CurrencyFormat.amountIcon => '$amount',
  };

  /// `lw`-style validation keys, empty when valid.
  String? validate() {
    if (nameAr.trim().isEmpty && nameEn.trim().isEmpty) return 'shop.v.currencyName';
    if (icon.trim().isEmpty) return 'shop.v.currencyIcon';
    if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color)) return 'shop.v.currencyColor';
    return null;
  }

  ShopCurrency copyWith({String? nameAr, String? nameEn, String? pluralAr, String? pluralEn, String? icon, String? color, CurrencyFormat? format, String? descriptionAr, String? descriptionEn, bool? active}) => ShopCurrency(
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    pluralAr: pluralAr ?? this.pluralAr,
    pluralEn: pluralEn ?? this.pluralEn,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    format: format ?? this.format,
    descriptionAr: descriptionAr ?? this.descriptionAr,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    active: active ?? this.active,
  );

  factory ShopCurrency.fromJson(Map<String, dynamic> j) => ShopCurrency(
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    pluralAr: _s(j['pluralAr']),
    pluralEn: _s(j['pluralEn']),
    icon: _s(j['icon'], 'stars'),
    color: _s(j['color'], '#C9A227'),
    format: CurrencyFormat.parse(j['format']),
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    active: _b(j['active'], true),
  );

  Map<String, dynamic> toJson() => {
    'nameAr': nameAr,
    'nameEn': nameEn,
    'pluralAr': pluralAr,
    'pluralEn': pluralEn,
    'icon': icon,
    'color': color,
    'format': format.name,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'active': active,
  };
}

class FamilyShopConfig {
  const FamilyShopConfig({
    required this.familyId,
    this.enabled = true,
    this.currency = const ShopCurrency(),
    this.titleAr = '',
    this.titleEn = '',
    this.accent = '#6D1B3A',
    this.bannerImage,
    this.orderExpiryDays = 14,
  });

  final String familyId;
  final bool enabled;
  final ShopCurrency currency;
  final String titleAr;
  final String titleEn;
  final String accent;
  final String? bannerImage;

  /// Orders still pending / approved after this many days become expired.
  final int orderExpiryDays;

  String title(bool ar) => (ar ? titleAr : titleEn).isNotEmpty ? (ar ? titleAr : titleEn) : (ar ? titleEn : titleAr);

  String? validate() {
    if (familyId.isEmpty) return 'shop.v.family';
    if (orderExpiryDays < 1 || orderExpiryDays > 365) return 'shop.v.expiry';
    return currency.validate();
  }

  FamilyShopConfig copyWith({bool? enabled, ShopCurrency? currency, String? titleAr, String? titleEn, String? accent, String? bannerImage, int? orderExpiryDays}) => FamilyShopConfig(
    familyId: familyId,
    enabled: enabled ?? this.enabled,
    currency: currency ?? this.currency,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    accent: accent ?? this.accent,
    bannerImage: bannerImage ?? this.bannerImage,
    orderExpiryDays: orderExpiryDays ?? this.orderExpiryDays,
  );

  factory FamilyShopConfig.fromJson(Map<String, dynamic> j) => FamilyShopConfig(
    familyId: _s(j['familyId']),
    enabled: _b(j['enabled'], true),
    currency: j['currency'] is Map ? ShopCurrency.fromJson(Map<String, dynamic>.from(j['currency'] as Map)) : const ShopCurrency(),
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    accent: _s(j['accent'], '#6D1B3A'),
    bannerImage: j['bannerImage'] as String?,
    orderExpiryDays: _i(j['orderExpiryDays']) ?? 14,
  );

  Map<String, dynamic> toJson() => {
    'familyId': familyId,
    'enabled': enabled,
    'currency': currency.toJson(),
    'titleAr': titleAr,
    'titleEn': titleEn,
    'accent': accent,
    'bannerImage': bannerImage,
    'orderExpiryDays': orderExpiryDays,
  };
}

// ───────────────────────────── categories & products

class ShopCategory {
  const ShopCategory({required this.id, required this.familyId, this.nameAr = '', this.nameEn = '', this.order = 0, this.image});

  final String id;
  final String familyId;
  final String nameAr;
  final String nameEn;
  final int order;

  /// Optional category picture (a media reference, see core/media).
  final String? image;

  String name(bool ar) => (ar ? nameAr : nameEn).isNotEmpty ? (ar ? nameAr : nameEn) : (ar ? nameEn : nameAr);

  ShopCategory copyWith({String? nameAr, String? nameEn, int? order, String? image, bool clearImage = false}) => ShopCategory(id: id, familyId: familyId, nameAr: nameAr ?? this.nameAr, nameEn: nameEn ?? this.nameEn, order: order ?? this.order, image: clearImage ? null : (image ?? this.image));

  factory ShopCategory.fromJson(Map<String, dynamic> j) => ShopCategory(id: _s(j['id']), familyId: _s(j['familyId']), nameAr: _s(j['nameAr']), nameEn: _s(j['nameEn']), order: _i(j['order']) ?? 0, image: (j['image'] as String?)?.isEmpty ?? true ? null : j['image'] as String?);

  Map<String, dynamic> toJson() => {'id': id, 'familyId': familyId, 'nameAr': nameAr, 'nameEn': nameEn, 'order': order, if (image != null) 'image': image};
}

enum ProductStatus {
  draft,
  active,
  outOfStock,
  hidden,
  archived;

  static ProductStatus parse(Object? v) => ProductStatus.values.firstWhere((e) => e.name == '$v', orElse: () => ProductStatus.draft);
}

class ShopProduct {
  const ShopProduct({
    required this.id,
    required this.familyId,
    this.nameAr = '',
    this.nameEn = '',
    this.descAr = '',
    this.descEn = '',
    this.images = const [],
    this.categoryId = '',
    this.price = 0,
    this.originalPrice,
    this.quantity,
    this.status = ProductStatus.draft,
    this.featured = false,
    this.specs = const {},
    this.redeemAr = '',
    this.redeemEn = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String familyId;
  final String nameAr;
  final String nameEn;
  final String descAr;
  final String descEn;
  final List<String> images;
  final String categoryId;

  /// In the family's currency.
  final int price;
  final int? originalPrice;

  /// `null` = unlimited (an explicit choice, not a missing value).
  final int? quantity;
  final ProductStatus status;
  final bool featured;
  final Map<String, String> specs;
  final String redeemAr;
  final String redeemEn;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String name(bool ar) => (ar ? nameAr : nameEn).isNotEmpty ? (ar ? nameAr : nameEn) : (ar ? nameEn : nameAr);
  String desc(bool ar) => (ar ? descAr : descEn).isNotEmpty ? (ar ? descAr : descEn) : (ar ? descEn : descAr);
  String redeem(bool ar) => (ar ? redeemAr : redeemEn).isNotEmpty ? (ar ? redeemAr : redeemEn) : (ar ? redeemEn : redeemAr);
  bool get unlimited => quantity == null;

  /// Zero stock turns an active product into out-of-stock by itself.
  ProductStatus get effectiveStatus => status == ProductStatus.active && quantity != null && quantity! <= 0 ? ProductStatus.outOfStock : status;

  /// What students see in the list (they still see sold-out items, greyed out).
  bool get visibleToStudents => effectiveStatus == ProductStatus.active || effectiveStatus == ProductStatus.outOfStock;
  bool get purchasable => effectiveStatus == ProductStatus.active && (quantity == null || quantity! > 0);

  String? validate() {
    if (familyId.isEmpty) return 'shop.v.family';
    if (nameAr.trim().isEmpty && nameEn.trim().isEmpty) return 'shop.v.name';
    if (price <= 0) return 'shop.v.price';
    if (originalPrice != null && originalPrice! < price) return 'shop.v.originalPrice';
    if (categoryId.isEmpty) return 'shop.v.category';
    if (quantity != null && quantity! < 0) return 'shop.v.quantity';
    return null;
  }

  ShopProduct copyWith({
    String? nameAr,
    String? nameEn,
    String? descAr,
    String? descEn,
    List<String>? images,
    String? categoryId,
    int? price,
    int? originalPrice,
    bool clearOriginal = false,
    int? quantity,
    bool unlimited = false,
    ProductStatus? status,
    bool? featured,
    Map<String, String>? specs,
    String? redeemAr,
    String? redeemEn,
    DateTime? updatedAt,
  }) => ShopProduct(
    id: id,
    familyId: familyId,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    descAr: descAr ?? this.descAr,
    descEn: descEn ?? this.descEn,
    images: images ?? this.images,
    categoryId: categoryId ?? this.categoryId,
    price: price ?? this.price,
    originalPrice: clearOriginal ? null : (originalPrice ?? this.originalPrice),
    quantity: unlimited ? null : (quantity ?? this.quantity),
    status: status ?? this.status,
    featured: featured ?? this.featured,
    specs: specs ?? this.specs,
    redeemAr: redeemAr ?? this.redeemAr,
    redeemEn: redeemEn ?? this.redeemEn,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory ShopProduct.fromJson(Map<String, dynamic> j) => ShopProduct(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    descAr: _s(j['descAr']),
    descEn: _s(j['descEn']),
    images: _sl(j['images']),
    categoryId: _s(j['categoryId']),
    price: _i(j['price']) ?? 0,
    originalPrice: _i(j['originalPrice']),
    quantity: _i(j['quantity']),
    status: ProductStatus.parse(j['status']),
    featured: _b(j['featured']),
    specs: j['specs'] is Map ? {for (final e in (j['specs'] as Map).entries) '${e.key}': '${e.value}'} : const {},
    redeemAr: _s(j['redeemAr']),
    redeemEn: _s(j['redeemEn']),
    createdAt: _dt(j['createdAt']),
    updatedAt: _dt(j['updatedAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'descAr': descAr,
    'descEn': descEn,
    'images': images,
    'categoryId': categoryId,
    'price': price,
    'originalPrice': originalPrice,
    'quantity': quantity,
    'status': status.name,
    'featured': featured,
    'specs': specs,
    'redeemAr': redeemAr,
    'redeemEn': redeemEn,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };
}

// ───────────────────────────── offers

enum OfferStatus {
  draft,
  scheduled,
  active,
  expired,
  disabled,
  archived;

  static OfferStatus parse(Object? v) => OfferStatus.values.firstWhere((e) => e.name == '$v', orElse: () => OfferStatus.draft);
}

enum OfferTarget { product, category }

/// A time-boxed discount. The STORED state is what the manager chose
/// (draft / published / disabled / archived); [statusAt] derives
/// scheduled / active / expired from the Cairo-trusted clock, so an offer
/// never needs a background job to start or stop.
class ShopOffer {
  const ShopOffer({
    required this.id,
    required this.familyId,
    this.titleAr = '',
    this.titleEn = '',
    this.descAr = '',
    this.descEn = '',
    this.target = OfferTarget.product,
    this.targetId = '',
    this.image,
    this.discountPercent,
    this.discountedPrice,
    this.start,
    this.end,
    this.gradeIds = const [],
    this.stored = OfferStatus.draft,
    this.maxPerUser,
    this.limit,
    this.sold = 0,
    this.showOnDashboard = true,
  });

  final String id;
  final String familyId;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final OfferTarget target;
  final String targetId;
  final String? image;
  final int? discountPercent;

  /// Fixed price (product offers only); wins over [discountPercent].
  final int? discountedPrice;
  final DateTime? start;
  final DateTime? end;

  /// Empty = every member of the family.
  final List<String> gradeIds;

  /// draft / active (= published) / disabled / archived as chosen by managers.
  final OfferStatus stored;
  final int? maxPerUser;

  /// Total units that may be sold at the offer price (`null` = no cap).
  final int? limit;
  final int sold;
  final bool showOnDashboard;

  String title(bool ar) => (ar ? titleAr : titleEn).isNotEmpty ? (ar ? titleAr : titleEn) : (ar ? titleEn : titleAr);
  String desc(bool ar) => (ar ? descAr : descEn).isNotEmpty ? (ar ? descAr : descEn) : (ar ? descEn : descAr);

  OfferStatus statusAt(DateTime now) {
    if (stored == OfferStatus.draft || stored == OfferStatus.disabled || stored == OfferStatus.archived) return stored;
    final n = now.toUtc();
    if (end != null && !n.isBefore(end!)) return OfferStatus.expired;
    if (start != null && n.isBefore(start!)) return OfferStatus.scheduled;
    if (limit != null && sold >= limit!) return OfferStatus.expired;
    return OfferStatus.active;
  }

  bool activeAt(DateTime now) => statusAt(now) == OfferStatus.active;

  bool eligible(String? gradeId) => gradeIds.isEmpty || (gradeId != null && gradeIds.contains(gradeId));

  /// Price after this offer for [product] (never above the regular price).
  int priceFor(ShopProduct p) {
    if (discountedPrice != null && target == OfferTarget.product) return discountedPrice!.clamp(1, p.price);
    final pct = (discountPercent ?? 0).clamp(0, 100);
    return (p.price * (100 - pct) / 100).round().clamp(1, p.price);
  }

  bool appliesTo(ShopProduct p) => target == OfferTarget.product ? targetId == p.id : targetId == p.categoryId;

  String? validate() {
    if (familyId.isEmpty) return 'shop.v.family';
    if (titleAr.trim().isEmpty && titleEn.trim().isEmpty) return 'shop.v.name';
    if (targetId.isEmpty) return 'shop.v.target';
    if (discountedPrice == null && (discountPercent == null || discountPercent! <= 0 || discountPercent! >= 100)) return 'shop.v.discount';
    if (discountedPrice != null && discountedPrice! <= 0) return 'shop.v.discount';
    if (start == null || end == null) return 'shop.v.dates';
    if (!end!.isAfter(start!)) return 'shop.v.dates';
    if (maxPerUser != null && maxPerUser! < 1) return 'shop.v.maxPerUser';
    if (limit != null && limit! < 1) return 'shop.v.limit';
    return null;
  }

  ShopOffer copyWith({
    String? titleAr,
    String? titleEn,
    String? descAr,
    String? descEn,
    OfferTarget? target,
    String? targetId,
    String? image,
    int? discountPercent,
    int? discountedPrice,
    bool clearFixed = false,
    DateTime? start,
    DateTime? end,
    List<String>? gradeIds,
    OfferStatus? stored,
    int? maxPerUser,
    int? limit,
    bool clearCaps = false,
    int? sold,
    bool? showOnDashboard,
  }) => ShopOffer(
    id: id,
    familyId: familyId,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    descAr: descAr ?? this.descAr,
    descEn: descEn ?? this.descEn,
    target: target ?? this.target,
    targetId: targetId ?? this.targetId,
    image: image ?? this.image,
    discountPercent: discountPercent ?? this.discountPercent,
    discountedPrice: clearFixed ? null : (discountedPrice ?? this.discountedPrice),
    start: start ?? this.start,
    end: end ?? this.end,
    gradeIds: gradeIds ?? this.gradeIds,
    stored: stored ?? this.stored,
    maxPerUser: clearCaps ? null : (maxPerUser ?? this.maxPerUser),
    limit: clearCaps ? null : (limit ?? this.limit),
    sold: sold ?? this.sold,
    showOnDashboard: showOnDashboard ?? this.showOnDashboard,
  );

  factory ShopOffer.fromJson(Map<String, dynamic> j) => ShopOffer(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    descAr: _s(j['descAr']),
    descEn: _s(j['descEn']),
    target: j['target'] == 'category' ? OfferTarget.category : OfferTarget.product,
    targetId: _s(j['targetId']),
    image: j['image'] as String?,
    discountPercent: _i(j['discountPercent']),
    discountedPrice: _i(j['discountedPrice']),
    start: _dt(j['start']),
    end: _dt(j['end']),
    gradeIds: _sl(j['gradeIds']),
    stored: OfferStatus.parse(j['status']),
    maxPerUser: _i(j['maxPerUser']),
    limit: _i(j['limit']),
    sold: _i(j['sold']) ?? 0,
    showOnDashboard: _b(j['showOnDashboard'], true),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'descAr': descAr,
    'descEn': descEn,
    'target': target.name,
    'targetId': targetId,
    'image': image,
    'discountPercent': discountPercent,
    'discountedPrice': discountedPrice,
    'start': start?.toIso8601String(),
    'end': end?.toIso8601String(),
    'gradeIds': gradeIds,
    'status': stored.name,
    'maxPerUser': maxPerUser,
    'limit': limit,
    'sold': sold,
    'showOnDashboard': showOnDashboard,
  };
}

/// What a student would pay RIGHT NOW. The repository recomputes this on
/// purchase: the client's displayed price is never trusted.
class PriceQuote {
  const PriceQuote({required this.unit, required this.regular, this.offer});

  final int unit;
  final int regular;
  final ShopOffer? offer;

  bool get discounted => offer != null && unit < regular;
  int get percentOff => regular == 0 ? 0 : (100 - unit * 100 / regular).round();
}

abstract final class ShopPricing {
  /// The cheapest offer that is active now, targets [p], includes the student's
  /// grade, and still has room (global limit and per-user cap).
  static PriceQuote quote(ShopProduct p, Iterable<ShopOffer> offers, DateTime now, {String? gradeId, int boughtByUser = 0, int qty = 1}) {
    ShopOffer? best;
    var bestPrice = p.price;
    for (final o in offers) {
      if (o.familyId != p.familyId || !o.activeAt(now) || !o.appliesTo(p) || !o.eligible(gradeId)) continue;
      if (o.maxPerUser != null && boughtByUser + qty > o.maxPerUser!) continue;
      if (o.limit != null && o.sold + qty > o.limit!) continue;
      final price = o.priceFor(p);
      if (price < bestPrice) {
        best = o;
        bestPrice = price;
      }
    }
    return PriceQuote(unit: bestPrice, regular: p.price, offer: best);
  }

  /// "02:30:15", "15:00", "00:30": hours only when there are some.
  static String countdown(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '${two(h)}:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
  }
}

// ───────────────────────────── category promo banners

enum BannerStatus {
  draft,
  published,
  disabled;

  static BannerStatus parse(Object? v) => BannerStatus.values.firstWhere((e) => e.name == '$v', orElse: () => BannerStatus.draft);
}

enum BannerSort {
  featured,
  highestDiscount,
  newest,
  lowestPrice,
  highestPrice,
  custom;

  static BannerSort parse(Object? v) => BannerSort.values.firstWhere((e) => e.name == '$v', orElse: () => BannerSort.featured);
}

enum BannerAnimation {
  slide,
  fade;

  static BannerAnimation parse(Object? v) => BannerAnimation.values.firstWhere((e) => e.name == '$v', orElse: () => BannerAnimation.slide);
}

/// Where a banner's call-to-action leads (resolved to a route by the UI).
enum BannerCta {
  none,
  viewCategory,
  allProducts,
  offers,
  featured;

  static BannerCta parse(Object? v) => BannerCta.values.firstWhere((e) => e.name == '$v', orElse: () => BannerCta.viewCategory);
}

/// A promotional section of the Shop home page tied to ONE category of the
/// family. It stores only ids and rules: the products, prices and offers it
/// shows are always read from the catalog ([BannerResolver]), never copied.
class CategoryBanner {
  const CategoryBanner({
    required this.id,
    required this.familyId,
    required this.categoryId,
    this.titleAr = '',
    this.titleEn = '',
    this.subtitleAr = '',
    this.subtitleEn = '',
    this.image,
    this.productIds = const [],
    this.featuredOnly = false,
    this.discountedOnly = false,
    this.availableOnly = true,
    this.sort = BannerSort.featured,
    this.maxItems = 8,
    this.autoPlay = true,
    this.intervalSeconds = 4,
    this.swipe = true,
    this.animation = BannerAnimation.slide,
    this.showCountdown = true,
    this.cta = BannerCta.viewCategory,
    this.ctaAr = '',
    this.ctaEn = '',
    this.stored = BannerStatus.draft,
    this.start,
    this.end,
    this.priority = 0,
  });

  final String id;
  final String familyId;

  /// The ONLY category this banner may show products from.
  final String categoryId;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String? image;

  /// Empty = every eligible product of the category. Otherwise a manual pick
  /// (still limited to the category) shown in this order for [BannerSort.custom].
  final List<String> productIds;
  final bool featuredOnly;

  /// Only products with an offer that is active right now.
  final bool discountedOnly;
  final bool availableOnly;
  final BannerSort sort;
  final int maxItems;
  final bool autoPlay;
  final int intervalSeconds;
  final bool swipe;
  final BannerAnimation animation;
  final bool showCountdown;
  final BannerCta cta;
  final String ctaAr;
  final String ctaEn;
  final BannerStatus stored;
  final DateTime? start;
  final DateTime? end;

  /// Lower comes first on the home page.
  final int priority;

  String title(bool ar) => (ar ? titleAr : titleEn).isNotEmpty ? (ar ? titleAr : titleEn) : (ar ? titleEn : titleAr);
  String subtitle(bool ar) => (ar ? subtitleAr : subtitleEn).isNotEmpty ? (ar ? subtitleAr : subtitleEn) : (ar ? subtitleEn : subtitleAr);
  String ctaLabel(bool ar) => (ar ? ctaAr : ctaEn).isNotEmpty ? (ar ? ctaAr : ctaEn) : (ar ? ctaEn : ctaAr);

  /// Published AND inside its schedule, by the Cairo-trusted clock passed in.
  bool liveAt(DateTime now) {
    if (stored != BannerStatus.published) return false;
    final n = now.toUtc();
    if (start != null && n.isBefore(start!)) return false;
    if (end != null && !n.isBefore(end!)) return false;
    return true;
  }

  String? validate() {
    if (familyId.isEmpty) return 'shop.v.family';
    if (categoryId.isEmpty) return 'shop.v.category';
    if (titleAr.trim().isEmpty && titleEn.trim().isEmpty) return 'shop.v.name';
    if (intervalSeconds < 2 || intervalSeconds > 30) return 'shop.v.interval';
    if (maxItems < 1 || maxItems > 20) return 'shop.v.maxItems';
    if (start != null && end != null && !end!.isAfter(start!)) return 'shop.v.dates';
    return null;
  }

  CategoryBanner copyWith({
    String? categoryId,
    String? titleAr,
    String? titleEn,
    String? subtitleAr,
    String? subtitleEn,
    String? image,
    bool clearImage = false,
    List<String>? productIds,
    bool? featuredOnly,
    bool? discountedOnly,
    bool? availableOnly,
    BannerSort? sort,
    int? maxItems,
    bool? autoPlay,
    int? intervalSeconds,
    bool? swipe,
    BannerAnimation? animation,
    bool? showCountdown,
    BannerCta? cta,
    String? ctaAr,
    String? ctaEn,
    BannerStatus? stored,
    DateTime? start,
    DateTime? end,
    bool clearSchedule = false,
    int? priority,
  }) => CategoryBanner(
    id: id,
    familyId: familyId,
    categoryId: categoryId ?? this.categoryId,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    subtitleAr: subtitleAr ?? this.subtitleAr,
    subtitleEn: subtitleEn ?? this.subtitleEn,
    image: clearImage ? null : (image ?? this.image),
    productIds: productIds ?? this.productIds,
    featuredOnly: featuredOnly ?? this.featuredOnly,
    discountedOnly: discountedOnly ?? this.discountedOnly,
    availableOnly: availableOnly ?? this.availableOnly,
    sort: sort ?? this.sort,
    maxItems: maxItems ?? this.maxItems,
    autoPlay: autoPlay ?? this.autoPlay,
    intervalSeconds: intervalSeconds ?? this.intervalSeconds,
    swipe: swipe ?? this.swipe,
    animation: animation ?? this.animation,
    showCountdown: showCountdown ?? this.showCountdown,
    cta: cta ?? this.cta,
    ctaAr: ctaAr ?? this.ctaAr,
    ctaEn: ctaEn ?? this.ctaEn,
    stored: stored ?? this.stored,
    start: clearSchedule ? null : (start ?? this.start),
    end: clearSchedule ? null : (end ?? this.end),
    priority: priority ?? this.priority,
  );

  factory CategoryBanner.fromJson(Map<String, dynamic> j) => CategoryBanner(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    categoryId: _s(j['categoryId']),
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    subtitleAr: _s(j['subtitleAr']),
    subtitleEn: _s(j['subtitleEn']),
    image: j['image'] == null ? null : _s(j['image']),
    productIds: _sl(j['productIds']),
    featuredOnly: _b(j['featuredOnly']),
    discountedOnly: _b(j['discountedOnly']),
    availableOnly: _b(j['availableOnly'], true),
    sort: BannerSort.parse(j['sort']),
    maxItems: _i(j['maxItems']) ?? 8,
    autoPlay: _b(j['autoPlay'], true),
    intervalSeconds: _i(j['intervalSeconds']) ?? 4,
    swipe: _b(j['swipe'], true),
    animation: BannerAnimation.parse(j['animation']),
    showCountdown: _b(j['showCountdown'], true),
    cta: BannerCta.parse(j['cta']),
    ctaAr: _s(j['ctaAr']),
    ctaEn: _s(j['ctaEn']),
    stored: BannerStatus.parse(j['status']),
    start: _dt(j['start']),
    end: _dt(j['end']),
    priority: _i(j['priority']) ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'categoryId': categoryId,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'subtitleAr': subtitleAr,
    'subtitleEn': subtitleEn,
    if (image != null) 'image': image,
    'productIds': productIds,
    'featuredOnly': featuredOnly,
    'discountedOnly': discountedOnly,
    'availableOnly': availableOnly,
    'sort': sort.name,
    'maxItems': maxItems,
    'autoPlay': autoPlay,
    'intervalSeconds': intervalSeconds,
    'swipe': swipe,
    'animation': animation.name,
    'showCountdown': showCountdown,
    'cta': cta.name,
    'ctaAr': ctaAr,
    'ctaEn': ctaEn,
    'status': stored.name,
    'start': start?.toIso8601String(),
    'end': end?.toIso8601String(),
    'priority': priority,
  };
}

/// One product of a banner with the price the student pays RIGHT NOW.
class BannerItem {
  const BannerItem(this.product, this.quote);

  final ShopProduct product;
  final PriceQuote quote;

  /// When the active offer ends (for the countdown), if there is one.
  DateTime? get offerEnd => quote.discounted ? quote.offer?.end : null;
}

/// A banner ready to draw: only live banners with at least one product.
class BannerView {
  const BannerView(this.banner, this.items);

  final CategoryBanner banner;
  final List<BannerItem> items;
}

abstract final class BannerResolver {
  /// The products a banner shows. Everything comes from the catalog passed in:
  /// products of ANOTHER family or category never appear, hidden / archived /
  /// draft products never appear, and prices come from [quotes] (the shop's
  /// own offer logic) so expired offers fall away by themselves.
  static List<BannerItem> items(CategoryBanner b, Iterable<ShopProduct> products, Map<String, PriceQuote> quotes) {
    final manual = b.productIds.toSet();
    final out = <BannerItem>[];
    for (final p in products) {
      if (p.familyId != b.familyId || p.categoryId != b.categoryId || !p.visibleToStudents) continue;
      if (manual.isNotEmpty && !manual.contains(p.id)) continue;
      if (b.availableOnly && !p.purchasable) continue;
      if (b.featuredOnly && !p.featured) continue;
      final q = quotes[p.id];
      if (q == null) continue;
      if (b.discountedOnly && !q.discounted) continue;
      out.add(BannerItem(p, q));
    }
    int cmp(BannerItem a, BannerItem c) {
      switch (b.sort) {
        case BannerSort.featured:
          final f = (c.product.featured ? 1 : 0) - (a.product.featured ? 1 : 0);
          return f != 0 ? f : a.product.id.compareTo(c.product.id);
        case BannerSort.highestDiscount:
          final d = c.quote.percentOff - a.quote.percentOff;
          return d != 0 ? d : a.product.id.compareTo(c.product.id);
        case BannerSort.newest:
          final x = c.product.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
          final y = a.product.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
          final r = x.compareTo(y);
          return r != 0 ? r : a.product.id.compareTo(c.product.id);
        case BannerSort.lowestPrice:
          final r = a.quote.unit - c.quote.unit;
          return r != 0 ? r : a.product.id.compareTo(c.product.id);
        case BannerSort.highestPrice:
          final r = c.quote.unit - a.quote.unit;
          return r != 0 ? r : a.product.id.compareTo(c.product.id);
        case BannerSort.custom:
          final order = b.productIds;
          final i = order.indexOf(a.product.id);
          final j = order.indexOf(c.product.id);
          return (i < 0 ? 1 << 30 : i) - (j < 0 ? 1 << 30 : j);
      }
    }

    out.sort(cmp);
    return out.length > b.maxItems ? out.sublist(0, b.maxItems) : out;
  }

  /// Live banners of one family, by priority, each with its own products.
  /// A banner with no eligible product is dropped (never filled with others).
  static List<BannerView> views(Iterable<CategoryBanner> banners, Iterable<ShopProduct> products, Map<String, PriceQuote> quotes, DateTime now, String familyId) {
    final live = [for (final b in banners) if (b.familyId == familyId && b.liveAt(now)) b]..sort((a, b) {
      final r = a.priority.compareTo(b.priority);
      return r != 0 ? r : a.id.compareTo(b.id);
    });
    final prods = products.toList();
    return [
      for (final b in live)
        if (items(b, prods, quotes).isNotEmpty) BannerView(b, items(b, prods, quotes)),
    ];
  }
}

// ───────────────────────────── wallet ledger

enum TxType {
  distribution,
  purchase,
  refund,
  adjustment,
  reversal;

  static TxType parse(Object? v) => TxType.values.firstWhere((e) => e.name == '$v', orElse: () => TxType.adjustment);
}

/// One immutable ledger line. Corrections are NEW lines ([TxType.reversal] /
/// [TxType.adjustment]) that point back via [refId]; a line is never edited.
class CurrencyTransaction {
  const CurrencyTransaction({
    required this.id,
    required this.familyId,
    required this.studentId,
    required this.amount,
    required this.type,
    required this.reason,
    this.reasonEn = '',
    required this.issuerId,
    required this.issuerRole,
    required this.at,
    required this.previousBalance,
    required this.newBalance,
    this.groupId,
    this.refId,
    this.key,
  });

  final String id;
  final String familyId;
  final String studentId;

  /// Signed: + earned, - spent.
  final int amount;
  final TxType type;
  final String reason;
  final String reasonEn;
  final String issuerId;
  final String issuerRole;
  final DateTime at;
  final int previousBalance;
  final int newBalance;
  final String? groupId;
  final String? refId;

  /// Idempotency key: a retry with the same key returns the first result.
  final String? key;

  /// Locale-aware reason with fallback to the other language.
  String displayReason(bool ar) =>
      (ar ? reason : reasonEn).isNotEmpty ? (ar ? reason : reasonEn) : (ar ? reasonEn : reason);

  factory CurrencyTransaction.fromJson(Map<String, dynamic> j) => CurrencyTransaction(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    studentId: _s(j['studentId']),
    amount: _i(j['amount']) ?? 0,
    type: TxType.parse(j['type']),
    reason: _s(j['reason']),
    reasonEn: _s(j['reasonEn']),
    issuerId: _s(j['issuerId']),
    issuerRole: _s(j['issuerRole']),
    at: _dt(j['at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    previousBalance: _i(j['previousBalance']) ?? 0,
    newBalance: _i(j['newBalance']) ?? 0,
    groupId: j['groupId'] as String?,
    refId: j['refId'] as String?,
    key: j['key'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'studentId': studentId,
    'amount': amount,
    'type': type.name,
    'reason': reason,
    'reasonEn': reasonEn,
    'issuerId': issuerId,
    'issuerRole': issuerRole,
    'at': at.toIso8601String(),
    'previousBalance': previousBalance,
    'newBalance': newBalance,
    'groupId': groupId,
    'refId': refId,
    'key': key,
  };
}

abstract final class WalletRules {
  /// A distribution needs a positive amount and a real reason.
  static String? validateDistribution(int amount, String reason, {int max = 100000}) {
    if (amount <= 0) return 'shop.v.amount';
    if (amount > max) return 'shop.v.amountMax';
    if (reason.trim().length < 3) return 'shop.v.reason';
    return null;
  }
}

// ───────────────────────────── orders

enum OrderStatus {
  pending,
  approved,
  ready,
  completed,
  rejected,
  cancelled,
  expired;

  static OrderStatus parse(Object? v) => OrderStatus.values.firstWhere((e) => e.name == '$v', orElse: () => OrderStatus.pending);

  bool get isFinal => this == completed || this == rejected || this == cancelled || this == expired;

  /// Refunded to the student.
  bool get refunds => this == rejected || this == cancelled || this == expired;
}

abstract final class OrderFlow {
  static const _next = <OrderStatus, Set<OrderStatus>>{
    OrderStatus.pending: {OrderStatus.approved, OrderStatus.rejected, OrderStatus.cancelled, OrderStatus.expired},
    OrderStatus.approved: {OrderStatus.ready, OrderStatus.completed, OrderStatus.rejected, OrderStatus.cancelled, OrderStatus.expired},
    OrderStatus.ready: {OrderStatus.completed, OrderStatus.cancelled, OrderStatus.expired},
  };

  static bool allowed(OrderStatus from, OrderStatus to) => _next[from]?.contains(to) ?? false;
}

class ShopOrder {
  const ShopOrder({
    required this.id,
    required this.familyId,
    required this.studentId,
    required this.productId,
    required this.productNameAr,
    required this.productNameEn,
    required this.qty,
    required this.unitPrice,
    required this.total,
    required this.createdAt,
    this.offerId,
    this.status = OrderStatus.pending,
    this.handledBy,
    this.handledAt,
    this.note = '',
    this.noteEn = '',
    this.key,
  });

  final String id;
  final String familyId;
  final String studentId;
  final String productId;
  final String productNameAr;
  final String productNameEn;
  final int qty;
  final int unitPrice;
  final int total;
  final DateTime createdAt;
  final String? offerId;
  final OrderStatus status;
  final String? handledBy;
  final DateTime? handledAt;
  final String note;
  final String noteEn;
  final String? key;

  String productName(bool ar) => (ar ? productNameAr : productNameEn).isNotEmpty ? (ar ? productNameAr : productNameEn) : (ar ? productNameEn : productNameAr);

  /// Derived: an open order older than the family's expiry becomes expired.
  OrderStatus statusAt(DateTime now, int expiryDays) {
    if (status.isFinal) return status;
    return now.toUtc().isAfter(createdAt.add(Duration(days: expiryDays))) ? OrderStatus.expired : status;
  }

  /// Locale-aware note with fallback to the other language.
  String displayNote(bool ar) =>
      (ar ? note : noteEn).isNotEmpty ? (ar ? note : noteEn) : (ar ? noteEn : note);

  ShopOrder withStatus(OrderStatus s, {String? by, DateTime? at, String? note, String? noteEn}) => ShopOrder(
    id: id,
    familyId: familyId,
    studentId: studentId,
    productId: productId,
    productNameAr: productNameAr,
    productNameEn: productNameEn,
    qty: qty,
    unitPrice: unitPrice,
    total: total,
    createdAt: createdAt,
    offerId: offerId,
    status: s,
    handledBy: by ?? handledBy,
    handledAt: at ?? handledAt,
    note: note ?? this.note,
    noteEn: noteEn ?? this.noteEn,
    key: key,
  );

  factory ShopOrder.fromJson(Map<String, dynamic> j) => ShopOrder(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    studentId: _s(j['studentId']),
    productId: _s(j['productId']),
    productNameAr: _s(j['productNameAr']),
    productNameEn: _s(j['productNameEn']),
    qty: _i(j['qty']) ?? 1,
    unitPrice: _i(j['unitPrice']) ?? 0,
    total: _i(j['total']) ?? 0,
    createdAt: _dt(j['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    offerId: j['offerId'] as String?,
    status: OrderStatus.parse(j['status']),
    handledBy: j['handledBy'] as String?,
    handledAt: _dt(j['handledAt']),
    note: _s(j['note']),
    noteEn: _s(j['noteEn']),
    key: j['key'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'studentId': studentId,
    'productId': productId,
    'productNameAr': productNameAr,
    'productNameEn': productNameEn,
    'qty': qty,
    'unitPrice': unitPrice,
    'total': total,
    'createdAt': createdAt.toIso8601String(),
    'offerId': offerId,
    'status': status.name,
    'handledBy': handledBy,
    'handledAt': handledAt?.toIso8601String(),
    'note': note,
    'noteEn': noteEn,
    'key': key,
  };
}

// ───────────────────────────── permissions

/// Module id `shop`; one action per capability, kept separate (create never
/// implies publish, distribute never implies edit). Role defaults only apply
/// when the admin has not granted or denied the action explicitly.
abstract final class ShopPerm {
  static const module = 'shop';
  static const view = 'view';
  static const manage = 'manage';
  static const productsView = 'products_view';
  static const productsCreate = 'products_create';
  static const productsEdit = 'products_edit';
  static const productsDelete = 'products_delete';
  static const categoriesManage = 'categories_manage';
  static const inventoryManage = 'inventory_manage';
  static const offersView = 'offers_view';
  static const offersCreate = 'offers_create';
  static const offersEdit = 'offers_edit';
  static const offersDelete = 'offers_delete';
  static const offersPublish = 'offers_publish';
  static const currencyView = 'currency_view';
  static const currencySettings = 'currency_manage_settings';
  static const currencyDistribute = 'currency_distribute';
  static const currencyTransactions = 'currency_view_transactions';
  static const ordersView = 'orders_view';
  static const ordersManage = 'orders_manage';
  static const analyticsView = 'analytics_view';
  static const bannersView = 'banners_view';
  static const bannersCreate = 'banners_create';
  static const bannersEdit = 'banners_edit';
  static const bannersDelete = 'banners_delete';
  static const bannersPublish = 'banners_publish';
  static const bannersSchedule = 'banners_schedule';
  static const bannersCategories = 'banners_manage_categories';
  static const bannersProducts = 'banners_manage_products';
  static const bannersCarousel = 'banners_manage_carousel';
  static const bannersReorder = 'banners_reorder';

  static const all = [
    view, manage, productsView, productsCreate, productsEdit, productsDelete, categoriesManage, inventoryManage, offersView, offersCreate, offersEdit, offersDelete,
    offersPublish, currencyView, currencySettings, currencyDistribute, currencyTransactions, ordersView, ordersManage, analyticsView,
    bannersView, bannersCreate, bannersEdit, bannersDelete, bannersPublish, bannersSchedule, bannersCategories, bannersProducts, bannersCarousel, bannersReorder,
  ];

  // The secretary manages everything in the family EXCEPT the currency
  // definition, which the admin must grant explicitly.
  static final _secretary = {...all}..remove(currencySettings);
  static const _assistant = {view, productsView, productsCreate, productsEdit, inventoryManage, offersView, offersCreate, offersEdit, currencyView, ordersView, ordersManage, bannersView, bannersCreate, bannersEdit, bannersProducts, bannersCarousel, bannersReorder};
  static const _servant = {view, productsView, offersView, bannersView};

  static bool defaultAllows(String roleId, String action) => switch (roleId) {
    'admin' => true,
    'secretary' => _secretary.contains(action),
    'assistant_secretary' || 'assistantSecretary' => _assistant.contains(action),
    'servant' => _servant.contains(action),
    _ => false,
  };
}

/// Cairo helpers the shop shares with the dashboard banner.
abstract final class ShopTime {
  static String hhmm(DateTime utc) {
    final w = CairoTime.wall(utc);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(w.hour)}:${two(w.minute)}';
  }

  static String dayMonth(DateTime utc) {
    final w = CairoTime.wall(utc);
    return '${w.day}/${w.month}';
  }
}
