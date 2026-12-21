import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';

/// What the student shop shows. [quotes] are display prices only: the
/// repository recomputes the price on purchase.
class ShopHome {
  const ShopHome({required this.config, required this.categories, required this.products, required this.quotes, required this.balance, required this.offers, this.banners = const []});

  final FamilyShopConfig config;
  final List<ShopCategory> categories;
  final List<ShopProduct> products;
  final Map<String, PriceQuote> quotes;
  final int balance;

  /// Active offers (for the banner / "offers" row).
  final List<ShopOffer> offers;

  /// Live category banners with their products, already in display order.
  final List<BannerView> banners;
}

class ShopProductView {
  const ShopProductView({required this.config, required this.product, required this.quote, required this.balance, required this.category});

  final FamilyShopConfig config;
  final ShopProduct product;
  final PriceQuote quote;
  final int balance;
  final ShopCategory? category;
}

class PurchaseReceipt {
  const PurchaseReceipt({required this.order, required this.newBalance, required this.config});

  final ShopOrder order;
  final int newBalance;
  final FamilyShopConfig config;
}

class WalletView {
  const WalletView({required this.config, required this.balance, required this.earned, required this.spent, required this.transactions});

  final FamilyShopConfig config;
  final int balance;
  final int earned;
  final int spent;
  final List<CurrencyTransaction> transactions;
}

/// The Dashboard's "limited-time offer" card.
class DashOffer {
  const DashOffer({required this.offer, required this.product, required this.quote, required this.config});

  final ShopOffer offer;
  final ShopProduct product;
  final PriceQuote quote;
  final FamilyShopConfig config;
}

class ShopStudent {
  const ShopStudent({required this.id, required this.name, required this.familyId, required this.balance, this.avatar, this.classId, this.className = ''});

  final String id;
  final String name;
  final String familyId;
  final int balance;
  final String? avatar;
  final String? classId;
  final String className;
}

class ShopStats {
  const ShopStats({
    required this.totalProducts,
    required this.activeProducts,
    required this.outOfStock,
    required this.activeOffers,
    required this.totalOrders,
    required this.pendingOrders,
    required this.completedOrders,
    required this.distributed,
    required this.spent,
    required this.participants,
    required this.topProducts,
    required this.topCategories,
  });

  final int totalProducts;
  final int activeProducts;
  final int outOfStock;
  final int activeOffers;
  final int totalOrders;
  final int pendingOrders;
  final int completedOrders;
  final int distributed;
  final int spent;
  final int participants;

  /// (productId, units) most purchased first.
  final List<(String, int)> topProducts;
  final List<(String, int)> topCategories;
}

class LedgerFilter {
  const LedgerFilter({this.studentId, this.issuerId, this.classId, this.from, this.to, this.type});

  final String? studentId;
  final String? issuerId;
  final String? classId;
  final DateTime? from;
  final DateTime? to;
  final TxType? type;
}

/// Every method that takes a [familyId] re-checks, against the signed-in
/// [AppUser], that the user may act in THAT family. A familyId coming from the
/// UI is never trusted on its own.
abstract interface class ShopRepository {
  // student side (the family comes from the account)
  Future<Result<ShopHome>> home(AppUser user);
  Future<Result<ShopProductView>> product(AppUser user, String productId);
  Future<Result<PurchaseReceipt>> purchase(AppUser user, {required String productId, required int qty, required String key});
  Future<Result<WalletView>> wallet(AppUser user, {String? studentId});
  Future<Result<List<ShopOrder>>> myOrders(AppUser user);

  /// One page of the student's own orders, newest first. Production contract:
  /// `GET /shop/orders/mine?limit=20&cursor=...`. The mock slices [myOrders].
  Future<Result<PageResult<ShopOrder>>> myOrdersPage(AppUser user, PageRequest request);
  Future<Result<List<ShopOrder>>> cancelMyOrder(AppUser user, String orderId);
  Future<Result<List<DashOffer>>> dashboardOffers(AppUser user);

  // management
  Future<Result<FamilyShopConfig>> config(AppUser actor, String familyId);
  Future<Result<void>> saveConfig(AppUser actor, FamilyShopConfig config);
  Future<Result<List<ShopCategory>>> categories(AppUser actor, String familyId);
  Future<Result<void>> saveCategory(AppUser actor, ShopCategory category);
  Future<Result<void>> deleteCategory(AppUser actor, String familyId, String id);
  Future<Result<List<ShopProduct>>> products(AppUser actor, String familyId);
  Future<Result<void>> saveProduct(AppUser actor, ShopProduct product);
  Future<Result<void>> deleteProduct(AppUser actor, String familyId, String id);
  Future<Result<void>> adjustStock(AppUser actor, String familyId, String productId, int delta, {String note = ''});
  Future<Result<List<ShopOffer>>> offers(AppUser actor, String familyId);

  // category promo banners
  Future<Result<List<CategoryBanner>>> banners(AppUser actor, String familyId);

  /// Creates (empty id) or edits. Going live needs `banners_publish`, a
  /// schedule needs `banners_schedule`, product picks need `banners_manage_products`.
  Future<Result<void>> saveBanner(AppUser actor, CategoryBanner banner);
  Future<Result<void>> setBannerStatus(AppUser actor, String familyId, String id, BannerStatus status);
  Future<Result<void>> deleteBanner(AppUser actor, String familyId, String id);

  /// New display order (ids first to last).
  Future<Result<void>> reorderBanners(AppUser actor, String familyId, List<String> ids);

  /// What the banner would show right now (management preview).
  Future<Result<List<BannerItem>>> previewBanner(AppUser actor, CategoryBanner banner);
  Future<Result<void>> saveOffer(AppUser actor, ShopOffer offer);
  Future<Result<void>> setOfferState(AppUser actor, String familyId, String offerId, OfferStatus stored);
  Future<Result<void>> deleteOffer(AppUser actor, String familyId, String id);
  Future<Result<List<ShopStudent>>> students(AppUser actor, String familyId);
  Future<Result<CurrencyTransaction>> distribute(AppUser actor, {required String familyId, required String studentId, required int amount, required String reason, required String key});
  Future<Result<CurrencyTransaction>> reverse(AppUser actor, {required String familyId, required String txId, required String reason});
  Future<Result<List<CurrencyTransaction>>> ledger(AppUser actor, String familyId, {LedgerFilter filter = const LedgerFilter()});
  Future<Result<List<ShopOrder>>> orders(AppUser actor, String familyId, {OrderStatus? status});
  Future<Result<void>> setOrderStatus(AppUser actor, String familyId, String orderId, OrderStatus status, {String note = ''});
  Future<Result<ShopStats>> stats(AppUser actor, String familyId);
  Future<Result<List<ShopAuditLine>>> audit(AppUser actor, String familyId);

  /// Grades (id, name) the offer audience can be limited to.
  Future<Result<List<(String, String)>>> grades(AppUser actor, String familyId);
}

class ShopAuditLine {
  const ShopAuditLine({required this.at, required this.actor, required this.action, required this.target, required this.detail});

  final DateTime at;
  final String actor;
  final String action;
  final String target;
  final String detail;
}
