import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/shop/data/remote_shop_repository.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _page(List<Map<String, Object?>> items, {bool hasNext = false, int? total}) => {
  'items': items,
  'hasNext': hasNext,
  'totalCount': total ?? items.length,
};

Map<String, Object?> _configJson({String familyId = 'fam-1', int expiryDays = 14}) => {
  if (familyId.isNotEmpty) 'familyId': familyId,
  'enabled': true,
  'currency': {
    'nameAr': 'استافرو',
    'nameEn': 'Stavro',
    'pluralAr': 'استافرو',
    'pluralEn': 'Stavros',
    'icon': 'stars',
    'color': '#C9A227',
    'format': 'amountName',
    'descriptionAr': '',
    'descriptionEn': 'Family points',
    'active': true,
  },
  'titleAr': '',
  'titleEn': 'St Mary Shop',
  'accent': '#6D1B3A',
  'bannerImage': null,
  'orderExpiryDays': expiryDays,
};

Map<String, Object?> _productJson(
  String id, {
  String nameAr = 'Bible',
  String nameEn = 'Bible EN',
  String description = 'Good book',
  String? image = '/p1.png',
  String? categoryId = 'c1',
  int price = 80,
  int? originalPrice = 100,
  int stock = 5,
  String status = 'active',
  Object? rowVersion = 7,
}) => {
  'id': id,
  'nameAr': nameAr,
  'nameEn': nameEn,
  'description': description,
  'image': image,
  'categoryId': categoryId,
  'price': price,
  'originalPrice': originalPrice,
  'stock': stock,
  'status': status,
  'rowVersion': rowVersion,
};

Map<String, Object?> _offerJson(
  String id, {
  String? productId = 'p1',
  String? categoryId = 'c1',
  String? titleEn,
  String? titleAr,
  int? discountPercent = 20,
  int? discountedPrice,
  String startsAt = '2026-12-19T00:00:00Z',
  String endsAt = '2026-12-20T00:00:00Z',
  String status = 'active',
  List<String> gradeIds = const [],
  int? maxPerUser,
  int? limit,
  int sold = 0,
  bool? showOnDashboard,
}) => {
  'id': id,
  'productId': ?productId,
  if (categoryId != null && productId == null) 'categoryId': categoryId,
  'titleEn': titleEn,
  'titleAr': titleAr,
  'descAr': '',
  'descEn': 'Deal',
  'image': null,
  'discountPercent': discountPercent,
  'discountedPrice': discountedPrice,
  'startsAt': startsAt,
  'endsAt': endsAt,
  'status': status,
  'gradeIds': gradeIds,
  'maxPerUser': maxPerUser,
  'limit': limit,
  'sold': sold,
  'showOnDashboard': ?showOnDashboard,
};

Map<String, Object?> _orderJson(
  String id, {
  String status = 'pending',
  String studentId = 'student-1',
  String productId = 'p1',
  String productName = 'Bible',
  int qty = 2,
  int unitPrice = 80,
  int total = 160,
  String createdAt = '2026-12-19T08:00:00Z',
}) => {
  'id': id,
  'studentId': studentId,
  'productId': productId,
  'productName': productName,
  'qty': qty,
  'unitPrice': unitPrice,
  'total': total,
  'createdAt': createdAt,
  'status': status,
};

Map<String, Object?> _bannerJson(
  String id, {
  String categoryId = 'c1',
  String titleEn = 'Featured books',
  List<String> productIds = const [],
  bool featuredOnly = false,
  bool discountedOnly = false,
  bool availableOnly = true,
  String sort = 'featured',
  int maxItems = 8,
  String status = 'published',
  String? start,
  String? end,
  int priority = 0,
}) => {
  'id': id,
  'categoryId': categoryId,
  'titleAr': '',
  'titleEn': titleEn,
  'subtitleAr': '',
  'subtitleEn': 'Pick one',
  'image': null,
  'productIds': productIds,
  'featuredOnly': featuredOnly,
  'discountedOnly': discountedOnly,
  'availableOnly': availableOnly,
  'sort': sort,
  'maxItems': maxItems,
  'autoPlay': true,
  'intervalSeconds': 4,
  'swipe': true,
  'animation': 'slide',
  'showCountdown': true,
  'cta': 'viewCategory',
  'ctaAr': '',
  'ctaEn': '',
  'status': status,
  'start': start,
  'end': end,
  'priority': priority,
};

const _familylessStudent = AppUser(id: 'x', role: UserRole.student, fullName: 'No Family', displayName: 'No Family');

void main() {
  late FakeApi fake;
  late RemoteShopRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteShopRepository(testDio(fake), now: () => fixedNow());
  });

  group('student home and catalog', () {
    void registerHome() {
      fake.json('GET', 'families/fam-1/shop/categories', [
        {'id': 'c1', 'nameAr': 'كتب', 'nameEn': 'Books', 'order': 2},
      ]);
      fake.json('GET', 'families/fam-1/shop/products', _page([_productJson('p1')]));
      fake.json('GET', 'families/fam-1/shop/offers', _page([_offerJson('o1')]));
      fake.json('GET', 'families/fam-1/shop/config', _configJson(familyId: '', expiryDays: 7));
      fake.json('GET', 'families/fam-1/shop/me/wallet', {'balance': 200});
      fake.json('GET', 'families/fam-1/shop/banners/live', [_bannerJson('b1')]);
    }

    test('home maps config, categories, products, quotes, balance, offers and banners', () async {
      registerHome();

      final home = (await repo.home(studentUser)).valueOrNull!;

      expect(home.config.familyId, 'fam-1');
      expect(home.config.titleEn, 'St Mary Shop');
      expect(home.config.currency.nameEn, 'Stavro');
      expect(home.config.orderExpiryDays, 7);
      expect(home.categories.single.id, 'c1');
      expect(home.categories.single.familyId, 'fam-1');
      expect(home.categories.single.nameEn, 'Books');
      expect(home.categories.single.order, 2);

      final p = home.products.single;
      expect(p.id, 'p1');
      expect(p.familyId, 'fam-1');
      expect(p.nameEn, 'Bible EN');
      expect(p.descEn, 'Good book');
      expect(p.images, ['/p1.png']);
      expect(p.categoryId, 'c1');
      expect(p.price, 100, reason: 'regular price comes from originalPrice');
      expect(p.quantity, 5);
      expect(p.status, ProductStatus.active);

      final quote = home.quotes['p1']!;
      expect(quote.unit, 80);
      expect(quote.regular, 100);
      expect(quote.discounted, isTrue);
      expect(quote.percentOff, 20);
      expect(quote.offer!.id, 'o1');
      expect(home.balance, 200);
      expect(home.offers.single.id, 'o1');
      expect(home.offers.single.titleEn, 'Bible: 20% off');

      expect(home.banners.single.banner.id, 'b1');
      expect(home.banners.single.items.single.product.id, 'p1');
    });

    test('home without an offer or discount uses the plain price and keeps no offer', () async {
      fake.json('GET', 'families/fam-1/shop/categories', []);
      fake.json('GET', 'families/fam-1/shop/products', _page([_productJson('p1', price: 100, originalPrice: null, image: null, categoryId: null)]));
      fake.json('GET', 'families/fam-1/shop/offers', _page([]));
      fake.json('GET', 'families/fam-1/shop/config', _configJson(familyId: ''));
      fake.json('GET', 'families/fam-1/shop/me/wallet', {'balance': 0});
      fake.json('GET', 'families/fam-1/shop/banners/live', []);

      final home = (await repo.home(studentUser)).valueOrNull!;

      final p = home.products.single;
      expect(p.images, isEmpty);
      expect(p.categoryId, '');
      expect(p.price, 100);
      expect(home.quotes['p1']!.discounted, isFalse);
      expect(home.quotes['p1']!.offer, isNull);
      expect(home.offers, isEmpty);
      expect(home.banners, isEmpty);
    });

    test('home requires a student account with a family before any request', () async {
      expect((await repo.home(staffUser)).failureOrNull, isA<UnauthorizedFailure>());
      expect((await repo.home(_familylessStudent)).failureOrNull, isA<NotFoundFailure>());
      expect(fake.requests, isEmpty);
    });

    test('home maps server errors and business codes', () async {
      fake.problem('GET', 'families/fam-1/shop/categories', 403, 'forbidden');
      expect((await repo.home(studentUser)).failureOrNull, isA<UnauthorizedFailure>());

      fake.routes.clear();
      fake.problem('GET', 'families/fam-1/shop/categories', 500, 'server_error');
      expect((await repo.home(studentUser)).failureOrNull, isA<UnexpectedFailure>());
    });

    test('product resolves the catalog row, its category, quote and balance', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([_productJson('p1')]));
      fake.json('GET', 'families/fam-1/shop/categories', [
        {'id': 'c1', 'nameAr': 'كتب', 'nameEn': 'Books', 'order': 2},
      ]);
      fake.json('GET', 'families/fam-1/shop/offers', _page([_offerJson('o1')]));
      fake.json('GET', 'families/fam-1/shop/config', _configJson(familyId: ''));
      fake.json('GET', 'families/fam-1/shop/me/wallet', {'balance': 150});

      final view = (await repo.product(studentUser, 'p1')).valueOrNull!;

      expect(view.product.id, 'p1');
      expect(view.quote.unit, 80);
      expect(view.quote.offer!.id, 'o1');
      expect(view.balance, 150);
      expect(view.category!.id, 'c1');
      expect(view.config.familyId, 'fam-1');
    });

    test('product leaves the category null when the product has none and fails with NotFound when missing', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([_productJson('p1', categoryId: null)]));
      fake.json('GET', 'families/fam-1/shop/categories', []);
      fake.json('GET', 'families/fam-1/shop/offers', _page([]));
      fake.json('GET', 'families/fam-1/shop/config', _configJson(familyId: ''));
      fake.json('GET', 'families/fam-1/shop/me/wallet', {'balance': 0});

      final view = (await repo.product(studentUser, 'p1')).valueOrNull!;
      expect(view.category, isNull);

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/shop/products', _page([]));
      expect((await repo.product(studentUser, 'missing')).failureOrNull, isA<NotFoundFailure>());
    });

    test('product rejects non-students and students without a family locally', () async {
      expect((await repo.product(adminUser, 'p1')).failureOrNull, isA<UnauthorizedFailure>());
      expect((await repo.product(_familylessStudent, 'p1')).failureOrNull, isA<NotFoundFailure>());
      expect(fake.requests, isEmpty);
    });
  });

  group('purchase, wallet and orders', () {
    test('purchase sends the idempotency key header and maps the receipt', () async {
      fake.json('POST', 'families/fam-1/shop/me/orders', {
        'order': _orderJson('ord-1'),
        'newBalance': 40,
      });
      fake.json('GET', 'families/fam-1/shop/config', _configJson(familyId: ''));

      final receipt = (await repo.purchase(studentUser, productId: 'p1', qty: 2, key: 'idem-1')).valueOrNull!;

      final req = fake.last('POST', 'families/fam-1/shop/me/orders');
      expect(req.headers['Idempotency-Key'], 'idem-1');
      expect(FakeApi.bodyOf(req), {'productId': 'p1', 'qty': 2});
      expect(receipt.order.id, 'ord-1');
      expect(receipt.order.familyId, 'fam-1');
      expect(receipt.order.status, OrderStatus.pending);
      expect(receipt.newBalance, 40);
      expect(receipt.config.familyId, 'fam-1');
    });

    test('purchase validates quantity and key locally', () async {
      for (final qty in [0, -1, maxShopQuantity + 1]) {
        final r = await repo.purchase(studentUser, productId: 'p1', qty: qty, key: 'k');
        expect(r.failureOrNull, const ValidationFailure('shop.err.qty'), reason: 'qty=$qty');
      }
      expect((await repo.purchase(studentUser, productId: 'p1', qty: 1, key: '')).failureOrNull, const ValidationFailure('shop.err.key'));
      expect((await repo.purchase(studentUser, productId: 'p1', qty: 1, key: 'k' * 65)).failureOrNull, const ValidationFailure('shop.err.key'));
      expect((await repo.purchase(staffUser, productId: 'p1', qty: 1, key: 'k')).failureOrNull, isA<UnauthorizedFailure>());
      expect(fake.requests, isEmpty);
    });

    test('purchase maps every documented business code', () async {
      const cases = {
        'out_of_stock': 'shop.err.stock',
        'insufficient_balance': 'shop.err.balance',
        'idempotency_mismatch': 'shop.err.key',
        'idempotency_key_required': 'shop.err.key',
        'category_in_use': 'shop.err.categoryInUse',
        'invalid_transition': 'shop.err.badTransition',
      };
      for (final entry in cases.entries) {
        fake.routes.clear();
        fake.problem('POST', 'families/fam-1/shop/me/orders', 409, entry.key);
        final r = await repo.purchase(studentUser, productId: 'p1', qty: 1, key: 'k');
        expect(r.failureOrNull, ValidationFailure(entry.value), reason: entry.key);
      }
    });

    test('wallet walks transactions and derives running balances', () async {
      fake.json('GET', 'families/fam-1/shop/me/wallet', {'balance': 200, 'earned': 350, 'spent': 150});
      fake.json('GET', 'families/fam-1/shop/me/wallet/transactions', _page([
        {'id': 't2', 'amount': -50, 'type': 'purchase', 'note': 'Bought Bible', 'createdAt': '2026-12-19T09:00:00Z'},
      ], hasNext: true));
      fake.json('GET', 'families/fam-1/shop/me/wallet/transactions', _page([
        {'id': 't1', 'amount': 100, 'type': 'distribution', 'note': 'Reward', 'createdAt': '2026-12-18T09:00:00Z'},
        {'id': 't0', 'amount': -100, 'type': 'adjustment', 'note': null, 'createdAt': '2026-12-17T09:00:00Z'},
      ]));
      fake.json('GET', 'families/fam-1/shop/config', _configJson(familyId: ''));

      final wallet = (await repo.wallet(studentUser)).valueOrNull!;

      expect(wallet.balance, 200);
      expect(wallet.earned, 350);
      expect(wallet.spent, 150);
      expect(wallet.config.familyId, 'fam-1');
      expect(wallet.transactions.map((t) => t.id), ['t2', 't1', 't0']);
      final t2 = wallet.transactions[0];
      expect(t2.type, TxType.purchase);
      expect(t2.amount, -50);
      expect(t2.previousBalance, 250);
      expect(t2.newBalance, 200);
      expect(t2.reason, 'Bought Bible');
      expect(t2.studentId, studentUser.id);
      expect(t2.familyId, 'fam-1');
      expect(wallet.transactions[1].previousBalance, 150);
      expect(wallet.transactions[1].newBalance, 250);
      expect(wallet.transactions[1].type, TxType.distribution);
      expect(wallet.transactions[2].previousBalance, 250);
      expect(wallet.transactions[2].newBalance, 150);
      expect(wallet.transactions[2].reason, '');
      expect(fake.sent('GET', 'families/fam-1/shop/me/wallet/transactions').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('myOrders walks every order page and maps statuses', () async {
      fake.json('GET', 'families/fam-1/shop/orders', _page([
        _orderJson('o1', status: 'approved'),
        _orderJson('o2', status: 'ready'),
      ], hasNext: true));
      fake.json('GET', 'families/fam-1/shop/orders', _page([
        _orderJson('o3', status: 'completed'),
        _orderJson('o4', status: 'cancelled'),
        _orderJson('o5', status: 'rejected'),
        _orderJson('o6', status: 'refunded'),
        _orderJson('o7', status: 'expired'),
        _orderJson('o8', status: 'something'),
      ]));

      final orders = (await repo.myOrders(studentUser)).valueOrNull!;

      expect(orders.map((o) => o.status), [
        OrderStatus.approved,
        OrderStatus.ready,
        OrderStatus.completed,
        OrderStatus.cancelled,
        OrderStatus.rejected,
        OrderStatus.rejected,
        OrderStatus.expired,
        OrderStatus.pending,
      ]);
      final first = orders.first;
      expect(first.id, 'o1');
      expect(first.familyId, 'fam-1');
      expect(first.studentId, 'student-1');
      expect(first.productId, 'p1');
      expect(first.productNameEn, 'Bible');
      expect(first.qty, 2);
      expect(first.unitPrice, 80);
      expect(first.total, 160);
      expect(first.createdAt, DateTime.utc(2026, 12, 19, 8));
    });

    test('myOrdersPage sends page and size and maps pagination', () async {
      fake.json('GET', 'families/fam-1/shop/orders', _page([_orderJson('o1')], hasNext: true, total: 9));

      final page = (await repo.myOrdersPage(studentUser, const PageRequest(page: 2, size: 1))).valueOrNull!;

      expect(fake.last('GET', 'families/fam-1/shop/orders').queryParameters, {'page': 2, 'pageSize': 1});
      expect(page.items.single.id, 'o1');
      expect(page.hasMore, isTrue);
      expect(page.nextCursor, '3');
      expect(page.total, 9);

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/shop/orders', _page([], hasNext: false));
      final last = (await repo.myOrdersPage(studentUser, const PageRequest(page: 3, size: 1))).valueOrNull!;
      expect(last.hasMore, isFalse);
      expect(last.nextCursor, isNull);
    });

    test('cancelMyOrder posts the cancel and returns the refreshed order list', () async {
      fake.noContent('POST', 'families/fam-1/shop/me/orders/o1/cancel');
      fake.json('GET', 'families/fam-1/shop/orders', _page([_orderJson('o1', status: 'cancelled')]));

      final orders = (await repo.cancelMyOrder(studentUser, 'o1')).valueOrNull!;

      expect(orders.single.status, OrderStatus.cancelled);
      expect(fake.sent('POST', 'families/fam-1/shop/me/orders/o1/cancel'), hasLength(1));
    });

    test('student order calls reject staff before any request', () async {
      expect((await repo.wallet(staffUser)).failureOrNull, isA<UnauthorizedFailure>());
      expect((await repo.myOrders(staffUser)).failureOrNull, isA<UnauthorizedFailure>());
      expect((await repo.myOrdersPage(staffUser, const PageRequest())).failureOrNull, isA<UnauthorizedFailure>());
      expect((await repo.cancelMyOrder(_familylessStudent, 'o1')).failureOrNull, isA<NotFoundFailure>());
      expect(fake.requests, isEmpty);
    });

    test('dashboardOffers keeps only active offers that target a listed product', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([
        _productJson('p1', price: 80, originalPrice: 100),
        _productJson('p2', price: 50, originalPrice: null),
      ]));
      fake.json('GET', 'families/fam-1/shop/offers', _page([
        _offerJson('o1', productId: 'p1', titleEn: 'Book deal', maxPerUser: 2, limit: 10, sold: 1),
        _offerJson('o-cat', productId: null, categoryId: 'c1', discountPercent: 10, discountedPrice: null, titleEn: 'Cat deal'),
        _offerJson('o-draft', productId: 'p2', status: 'draft'),
        _offerJson('o-missing', productId: 'p9'),
        _offerJson('o-expired', productId: 'p2', endsAt: '2026-12-19T09:00:00Z'),
      ]));
      fake.json('GET', 'families/fam-1/shop/config', _configJson(familyId: ''));

      final offers = (await repo.dashboardOffers(studentUser)).valueOrNull!;

      expect(offers, hasLength(1));
      expect(offers.single.offer.id, 'o1');
      expect(offers.single.product.id, 'p1');
      expect(offers.single.quote.unit, 80);
      expect(offers.single.config.familyId, 'fam-1');
      expect((await repo.dashboardOffers(staffUser)).failureOrNull, isA<UnauthorizedFailure>());
    });
  });

  group('management configuration, categories and products', () {
    test('config reads and saveConfig validates then PUTs', () async {
      fake.json('GET', 'families/fam-1/shop/config', _configJson(familyId: ''));
      final config = (await repo.config(staffUser, 'fam-1')).valueOrNull!;
      expect(config.familyId, 'fam-1');
      expect(config.currency.nameEn, 'Stavro');

      final invalidCurrency = const FamilyShopConfig(familyId: 'fam-1');
      expect((await repo.saveConfig(staffUser, invalidCurrency)).failureOrNull, const ValidationFailure('shop.v.currencyName'));

      final invalidExpiry = FamilyShopConfig(familyId: 'fam-1', currency: const ShopCurrency(nameAr: 'x'), orderExpiryDays: 0);
      expect((await repo.saveConfig(staffUser, invalidExpiry)).failureOrNull, const ValidationFailure('shop.v.expiry'));
      expect(fake.sent('PUT', 'families/fam-1/shop/config'), isEmpty);

      fake.noContent('PUT', 'families/fam-1/shop/config');
      final valid = config.copyWith(orderExpiryDays: 10);
      expect((await repo.saveConfig(staffUser, valid)).isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/config'));
      expect(body['orderExpiryDays'], 10);
      expect((body['currency'] as Map)['nameEn'], 'Stavro');
    });

    test('categories list, create, update and delete', () async {
      fake.json('GET', 'families/fam-1/shop/categories', [
        {'id': 'c1', 'nameAr': 'كتب', 'nameEn': 'Books', 'order': 3},
        {'id': 'c2', 'nameAr': '', 'nameEn': 'Toys'},
      ]);
      fake.noContent('POST', 'families/fam-1/shop/categories');
      fake.noContent('PUT', 'families/fam-1/shop/categories/c1');
      fake.noContent('DELETE', 'families/fam-1/shop/categories/c1');

      final cats = (await repo.categories(staffUser, 'fam-1')).valueOrNull!;
      expect(cats.map((c) => c.id), ['c1', 'c2']);
      expect(cats.first.familyId, 'fam-1');
      expect(cats.first.order, 3);
      expect(cats.last.order, 0);

      const created = ShopCategory(id: '', familyId: 'fam-1', nameEn: 'New', order: 4);
      expect((await repo.saveCategory(staffUser, created)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/categories')), {'nameAr': '', 'nameEn': 'New', 'order': 4});

      final updated = cats.first.copyWith(nameEn: 'Updated', order: 1);
      expect((await repo.saveCategory(staffUser, updated)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/categories/c1'))['nameEn'], 'Updated');

      expect((await repo.deleteCategory(staffUser, 'fam-1', 'c1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/shop/categories/c1'), hasLength(1));
    });

    test('deleteCategory maps category_in_use to a validation failure', () async {
      fake.problem('DELETE', 'families/fam-1/shop/categories/c1', 409, 'category_in_use');
      expect((await repo.deleteCategory(staffUser, 'fam-1', 'c1')).failureOrNull, const ValidationFailure('shop.err.categoryInUse'));
    });

    test('products lists every page and maps rows', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([
        _productJson('p1', status: 'active'),
        _productJson('p2', status: 'hidden'),
      ], hasNext: true));
      fake.json('GET', 'families/fam-1/shop/products', _page([
        _productJson('p3', status: 'archived'),
        _productJson('p4', status: 'out_of_stock'),
        _productJson('p5', status: 'draft'),
        _productJson('p6', status: 'unknown'),
      ]));

      final products = (await repo.products(staffUser, 'fam-1')).valueOrNull!;

      expect(products.map((p) => p.id), ['p1', 'p2', 'p3', 'p4', 'p5', 'p6']);
      expect(products.map((p) => p.status), [
        ProductStatus.active,
        ProductStatus.hidden,
        ProductStatus.archived,
        ProductStatus.outOfStock,
        ProductStatus.draft,
        ProductStatus.draft,
      ]);
      expect(fake.sent('GET', 'families/fam-1/shop/products').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('saveProduct rejects unlimited stock, then POSTs and PUTs the mapped body', () async {
      final unlimited = ShopProduct(id: '', familyId: 'fam-1', nameAr: 'x', price: 10, categoryId: 'c1', quantity: null);
      expect((await repo.saveProduct(staffUser, unlimited)).failureOrNull, const ValidationFailure('shop.err.unlimited'));
      expect(fake.requests, isEmpty);

      fake.noContent('POST', 'families/fam-1/shop/products');
      fake.noContent('PUT', 'families/fam-1/shop/products/p1');

      final draft = ShopProduct(
        id: '',
        familyId: 'fam-1',
        nameAr: 'كتاب',
        nameEn: '',
        descAr: '',
        descEn: 'English desc',
        images: const ['/img.png'],
        categoryId: '',
        price: 45,
        quantity: 3,
        status: ProductStatus.draft,
      );
      expect((await repo.saveProduct(staffUser, draft)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/products')), {
        'nameAr': 'كتاب',
        'nameEn': 'كتاب',
        'description': 'English desc',
        'image': '/img.png',
        'price': 45,
        'stock': 3,
        'categoryId': null,
        'status': 'hidden',
      });

      final existing = ShopProduct(
        id: 'p1',
        familyId: 'fam-1',
        nameAr: 'Book',
        nameEn: 'Book EN',
        descAr: 'Arabic desc',
        images: const [],
        categoryId: 'c1',
        price: 80,
        quantity: 7,
        status: ProductStatus.outOfStock,
      );
      expect((await repo.saveProduct(staffUser, existing)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/products/p1')), {
        'nameAr': 'Book',
        'nameEn': 'Book EN',
        'description': 'Arabic desc',
        'image': null,
        'price': 80,
        'stock': 7,
        'categoryId': 'c1',
        'status': 'active',
      });

      fake.noContent('DELETE', 'families/fam-1/shop/products/p1');
      expect((await repo.deleteProduct(staffUser, 'fam-1', 'p1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/shop/products/p1'), hasLength(1));
    });

    test('adjustStock reads the row version, writes the new stock and refuses negative results', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([_productJson('p1', stock: 5, rowVersion: 7)]));
      fake.noContent('PUT', 'families/fam-1/shop/products/p1');

      expect((await repo.adjustStock(staffUser, 'fam-1', 'p1', 3)).isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/products/p1'));
      expect(body['stock'], 8);
      expect(body['rowVersion'], 7);
      // The catalog row's `price` is the current selling price (80); the
      // regular price (originalPrice 100) is what a product edit writes back.
      expect(body['price'], 100);
      expect(body['status'], 'active');

      expect((await repo.adjustStock(staffUser, 'fam-1', 'p1', -2)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/products/p1'))['stock'], 3);

      final before = fake.sent('PUT', 'families/fam-1/shop/products/p1').length;
      expect((await repo.adjustStock(staffUser, 'fam-1', 'p1', -10)).failureOrNull, const ValidationFailure('shop.err.stockBelowZero'));
      expect(fake.sent('PUT', 'families/fam-1/shop/products/p1'), hasLength(before));

      expect((await repo.adjustStock(staffUser, 'fam-1', 'missing', 1)).failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('offers', () {
    test('offers uses product names for fallback titles and maps product and category offers', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([
        _productJson('p1', nameAr: 'Bible AR', nameEn: 'Bible'),
      ]));
      fake.json('GET', 'families/fam-1/shop/offers', _page([
        _offerJson('o1', productId: 'p1', titleEn: '', titleAr: '', discountPercent: 25, maxPerUser: 2, limit: 10, sold: 3, showOnDashboard: false),
        _offerJson('o2', productId: null, categoryId: 'c1', titleEn: 'Cat deal', discountPercent: 30, discountedPrice: 70, status: 'draft', gradeIds: ['g1', 'g2']),
        _offerJson('o3', productId: 'p1', titleEn: 'Disabled', status: 'disabled'),
        _offerJson('o4', productId: 'p1', titleEn: 'Archived', status: 'archived'),
        _offerJson('o5', productId: null, categoryId: 'c1', titleEn: '', titleAr: '', discountPercent: 15, status: 'active'),
      ]));

      final offers = (await repo.offers(staffUser, 'fam-1')).valueOrNull!;

      expect(offers, hasLength(5));
      final o1 = offers[0];
      expect(o1.target, OfferTarget.product);
      expect(o1.targetId, 'p1');
      expect(o1.titleEn, 'Bible AR: 25% off');
      expect(o1.discountPercent, 25);
      expect(o1.discountedPrice, isNull);
      expect(o1.stored, OfferStatus.active);
      expect(o1.maxPerUser, 2);
      expect(o1.limit, 10);
      expect(o1.sold, 3);
      expect(o1.showOnDashboard, isFalse);
      expect(o1.start, DateTime.utc(2026, 12, 19));
      expect(o1.end, DateTime.utc(2026, 12, 20));
      expect(o1.gradeIds, isEmpty);

      final o2 = offers[1];
      expect(o2.target, OfferTarget.category);
      expect(o2.targetId, 'c1');
      expect(o2.discountedPrice, 70);
      expect(o2.discountPercent, isNull);
      expect(o2.stored, OfferStatus.draft);
      expect(o2.gradeIds, ['g1', 'g2']);
      expect(o2.showOnDashboard, isTrue);

      final o5 = offers[4];
      expect(o5.titleEn, '15% off');
      expect(o5.stored, OfferStatus.active);
      expect(offers[2].stored, OfferStatus.disabled);
      expect(offers[3].stored, OfferStatus.archived);
    });

    test('offers treats an omitted status through the published flag and maps unknown statuses to active', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([]));
      final draft = Map<String, Object?>.from(_offerJson('o1', productId: 'p1'))..remove('status');
      draft['published'] = false;
      fake.json('GET', 'families/fam-1/shop/offers', _page([draft]));

      final offers = (await repo.offers(staffUser, 'fam-1')).valueOrNull!;
      expect(offers.single.stored, OfferStatus.draft);
      expect(offers.single.titleEn, '20% off');
    });

    test('saveOffer validates and sends product and category bodies', () async {
      fake.noContent('POST', 'families/fam-1/shop/offers');
      fake.noContent('PUT', 'families/fam-1/shop/offers/o1');

      final now = fixedNow();
      final invalid = ShopOffer(
        id: '',
        familyId: 'fam-1',
        titleEn: '',
        targetId: 'p1',
        discountPercent: 20,
        start: now,
        end: now.add(const Duration(hours: 1)),
      );
      expect((await repo.saveOffer(staffUser, invalid)).failureOrNull, const ValidationFailure('shop.v.name'));
      expect(fake.requests, isEmpty);

      final percent = ShopOffer(
        id: '',
        familyId: 'fam-1',
        titleEn: 'Deal',
        titleAr: '',
        target: OfferTarget.product,
        targetId: 'p1',
        discountPercent: 20,
        start: now,
        end: now.add(const Duration(hours: 2)),
        gradeIds: const ['g1'],
        maxPerUser: 2,
        limit: 10,
        stored: OfferStatus.active,
        showOnDashboard: false,
      );
      expect((await repo.saveOffer(staffUser, percent)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/offers')), {
        'productId': 'p1',
        'discountPercent': 20,
        'startsAt': now.toIso8601String(),
        'endsAt': now.add(const Duration(hours: 2)).toIso8601String(),
        'status': 'active',
        'titleAr': '',
        'titleEn': 'Deal',
        'descAr': '',
        'descEn': '',
        'image': null,
        'gradeIds': ['g1'],
        'maxPerUser': 2,
        'limit': 10,
        'showOnDashboard': false,
      });

      final fixed = ShopOffer(
        id: 'o1',
        familyId: 'fam-1',
        titleEn: 'Fixed',
        target: OfferTarget.category,
        targetId: 'c1',
        discountedPrice: 70,
        start: now,
        end: now.add(const Duration(hours: 2)),
        stored: OfferStatus.draft,
      );
      expect((await repo.saveOffer(staffUser, fixed)).isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/offers/o1'));
      expect(body.containsKey('productId'), isFalse);
      expect(body['categoryId'], 'c1');
      expect(body['discountPercent'], 0);
      expect(body['discountedPrice'], 70);
      expect(body['status'], 'draft');
    });

    test('setOfferState and deleteOffer call their endpoints', () async {
      fake.noContent('POST', 'families/fam-1/shop/offers/o1/state');
      fake.noContent('DELETE', 'families/fam-1/shop/offers/o1');

      expect((await repo.setOfferState(staffUser, 'fam-1', 'o1', OfferStatus.disabled)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/offers/o1/state')), {'status': 'disabled'});

      expect((await repo.setOfferState(staffUser, 'fam-1', 'o1', OfferStatus.archived)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/offers/o1/state')), {'status': 'archived'});

      expect((await repo.setOfferState(staffUser, 'fam-1', 'o1', OfferStatus.active)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/offers/o1/state')), {'status': 'active'});

      expect((await repo.deleteOffer(staffUser, 'fam-1', 'o1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/shop/offers/o1'), hasLength(1));
    });
  });

  group('category banners', () {
    test('banners inject the family into every row and map their fields', () async {
      fake.json('GET', 'families/fam-1/shop/banners', [
        _bannerJson('b1', start: '2026-12-18T00:00:00Z', end: '2026-12-25T00:00:00Z', priority: 2),
        _bannerJson('b2', status: 'draft', sort: 'lowestPrice'),
      ]);

      final banners = (await repo.banners(staffUser, 'fam-1')).valueOrNull!;

      expect(banners.map((b) => b.id), ['b1', 'b2']);
      final b1 = banners.first;
      expect(b1.familyId, 'fam-1');
      expect(b1.categoryId, 'c1');
      expect(b1.titleEn, 'Featured books');
      expect(b1.stored, BannerStatus.published);
      expect(b1.start, DateTime.utc(2026, 12, 18));
      expect(b1.end, DateTime.utc(2026, 12, 25));
      expect(b1.priority, 2);
      expect(banners.last.stored, BannerStatus.draft);
      expect(banners.last.sort, BannerSort.lowestPrice);
    });

    test('saveBanner validates locally, then POSTs or PUTs the serialized body', () async {
      fake.noContent('POST', 'families/fam-1/shop/banners');
      fake.noContent('PUT', 'families/fam-1/shop/banners/b1');
      final start = DateTime.utc(2026, 12, 18);
      final end = DateTime.utc(2026, 12, 25);

      const invalid = CategoryBanner(id: '', familyId: 'fam-1', categoryId: '', titleEn: 'x');
      expect((await repo.saveBanner(staffUser, invalid)).failureOrNull, const ValidationFailure('shop.v.category'));
      expect(fake.requests, isEmpty);

      final created = CategoryBanner(
        id: '',
        familyId: 'fam-1',
        categoryId: 'c1',
        titleEn: 'Christmas',
        productIds: const ['p1'],
        stored: BannerStatus.published,
        start: start,
        end: end,
      );
      expect((await repo.saveBanner(staffUser, created)).isOk, isTrue);
      final post = FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/banners'));
      expect(post['familyId'], 'fam-1');
      expect(post['categoryId'], 'c1');
      expect(post['titleEn'], 'Christmas');
      expect(post['productIds'], ['p1']);
      expect(post['status'], 'published');
      expect(post['start'], start.toIso8601String());
      expect(post['end'], end.toIso8601String());

      final edited = CategoryBanner(
        id: 'b1',
        familyId: 'fam-1',
        categoryId: 'c1',
        titleEn: 'Edited',
        productIds: const ['p1'],
        stored: BannerStatus.published,
        start: start,
        end: end,
      );
      final withId = edited;
      expect((await repo.saveBanner(staffUser, withId)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/banners/b1'))['titleEn'], 'Edited');
    });

    test('status, delete and reorder use their endpoints', () async {
      fake.noContent('POST', 'families/fam-1/shop/banners/b1/status');
      fake.noContent('DELETE', 'families/fam-1/shop/banners/b1');
      fake.noContent('PUT', 'families/fam-1/shop/banners/order');

      expect((await repo.setBannerStatus(staffUser, 'fam-1', 'b1', BannerStatus.disabled)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/banners/b1/status')), {'status': 'disabled'});

      expect((await repo.deleteBanner(staffUser, 'fam-1', 'b1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/shop/banners/b1'), hasLength(1));

      expect((await repo.reorderBanners(staffUser, 'fam-1', ['b2', 'b1'])).isOk, isTrue);
      expect(FakeApi.listBodyOf(fake.last('PUT', 'families/fam-1/shop/banners/order')), ['b2', 'b1']);
    });

    test('previewBanner resolves items from live catalog products and quotes', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([
        _productJson('p1', price: 80, originalPrice: 100),
        _productJson('p2', price: 50, originalPrice: null),
        _productJson('p9', categoryId: 'c2'),
      ]));
      fake.json('GET', 'families/fam-1/shop/offers', _page([_offerJson('o1')]));

      const banner = CategoryBanner(
        id: '',
        familyId: 'fam-1',
        categoryId: 'c1',
        titleEn: 'Preview',
        sort: BannerSort.highestDiscount,
      );
      final items = (await repo.previewBanner(staffUser, banner)).valueOrNull!;

      expect(items.map((i) => i.product.id), ['p1', 'p2']);
      expect(items.first.quote.unit, 80);
      expect(items.first.offerEnd, DateTime.utc(2026, 12, 20));
      expect(items.last.quote.unit, 50);
    });
  });

  group('wallet administration', () {
    test('students lists the family students with balances', () async {
      fake.json('GET', 'students', _page([
        {'id': 's1', 'name': 'Mina', 'balance': 40, 'avatar': '/a.png', 'className': 'Grade 7 A'},
        {'id': 's2', 'name': 'John'},
      ]));

      final students = (await repo.students(staffUser, 'fam-1')).valueOrNull!;

      expect(students, hasLength(2));
      expect(students.first.id, 's1');
      expect(students.first.name, 'Mina');
      expect(students.first.familyId, 'fam-1');
      expect(students.first.balance, 40);
      expect(students.first.avatar, '/a.png');
      expect(students.first.className, 'Grade 7 A');
      expect(students.last.balance, 0);
      expect(students.last.avatar, isNull);
      expect(students.last.className, '');
      expect(fake.last('GET', 'students').queryParameters, {'familyId': 'fam-1', 'page': 1, 'pageSize': 100});
    });

    test('distribute validates the amount and reason before sending', () async {
      expect(
        (await repo.distribute(staffUser, familyId: 'fam-1', studentId: 's1', amount: 0, reason: 'reward', key: 'k')).failureOrNull,
        const ValidationFailure('shop.v.amount'),
      );
      expect(
        (await repo.distribute(staffUser, familyId: 'fam-1', studentId: 's1', amount: 100001, reason: 'reward', key: 'k')).failureOrNull,
        const ValidationFailure('shop.v.amountMax'),
      );
      expect(
        (await repo.distribute(staffUser, familyId: 'fam-1', studentId: 's1', amount: 10, reason: ' x ', key: 'k')).failureOrNull,
        const ValidationFailure('shop.v.reason'),
      );
      expect(fake.requests, isEmpty);
    });

    test('distribute posts the distribution and maps the resulting ledger line', () async {
      fake.json('POST', 'families/fam-1/shop/currency/distribute', {
        'id': 'tx-9',
        'amount': 25,
        'type': 'distribution',
        'note': 'Memory verse prize',
        'createdAt': '2026-12-19T10:15:00Z',
      });

      final tx = (await repo.distribute(
        staffUser,
        familyId: 'fam-1',
        studentId: 's1',
        amount: 25,
        reason: 'Memory verse prize',
        key: 'idem-7',
      )).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/currency/distribute')), {
        'studentId': 's1',
        'amount': 25,
        'note': 'Memory verse prize',
      });
      expect(tx.id, 'tx-9');
      expect(tx.familyId, 'fam-1');
      expect(tx.studentId, 's1');
      expect(tx.amount, 25);
      expect(tx.type, TxType.distribution);
      expect(tx.reason, 'Memory verse prize');
      expect(tx.issuerId, staffUser.id);
      expect(tx.issuerRole, staffUser.role.id);
      expect(tx.at, DateTime.utc(2026, 12, 19, 10, 15));
    });

    test('distribute falls back to the given reason when the server note is missing', () async {
      fake.json('POST', 'families/fam-1/shop/currency/distribute', {'id': 'tx-9', 'amount': 25, 'type': 'distribution'});

      final tx = (await repo.distribute(staffUser, familyId: 'fam-1', studentId: 's1', amount: 25, reason: 'Prize', key: 'k')).valueOrNull!;

      expect(tx.reason, 'Prize');
      expect(tx.at, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
    });

    test('reverse posts the reason and maps the reversal line', () async {
      fake.json('POST', 'families/fam-1/shop/currency/transactions/tx-1/reverse', {
        'id': 'tx-2',
        'studentId': 's1',
        'amount': -25,
        'type': 'reversal',
        'note': 'Duplicate distribution',
        'issuerId': 'admin-1',
        'issuerRole': 'admin',
        'createdAt': '2026-12-19T11:00:00Z',
        'refId': 'tx-1',
      });

      final tx = (await repo.reverse(staffUser, familyId: 'fam-1', txId: 'tx-1', reason: 'Duplicate distribution')).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/currency/transactions/tx-1/reverse')), {'reason': 'Duplicate distribution'});
      expect(tx.id, 'tx-2');
      expect(tx.familyId, 'fam-1');
      expect(tx.studentId, 's1');
      expect(tx.amount, -25);
      expect(tx.type, TxType.reversal);
      expect(tx.reason, 'Duplicate distribution');
      expect(tx.issuerId, 'admin-1');
      expect(tx.issuerRole, 'admin');
      expect(tx.refId, 'tx-1');
      expect(tx.at, DateTime.utc(2026, 12, 19, 11));
    });

    test('ledger forwards every set filter and maps lines', () async {
      fake.json('GET', 'families/fam-1/shop/currency/ledger', [
        {
          'id': 'tx-1',
          'studentId': 's1',
          'amount': 100,
          'type': 'distribution',
          'note': 'Reward',
          'issuerId': 'staff-1',
          'issuerRole': 'secretary',
          'createdAt': '2026-12-19T09:00:00Z',
          'refId': null,
        },
        {
          'id': 'tx-2',
          'studentId': 's1',
          'amount': -50,
          'type': 'purchase',
          'note': null,
          'issuerId': null,
          'issuerRole': null,
          'createdAt': '2026-12-19T10:00:00Z',
          'refId': 7,
        },
      ]);

      final from = DateTime.utc(2026, 12, 1);
      final to = DateTime.utc(2026, 12, 20);
      final lines = (await repo.ledger(
        staffUser,
        'fam-1',
        filter: LedgerFilter(studentId: 's1', issuerId: 'staff-1', type: TxType.refund, from: from, to: to),
      )).valueOrNull!;

      expect(fake.last('GET', 'families/fam-1/shop/currency/ledger').queryParameters, {
        'studentId': 's1',
        'issuerId': 'staff-1',
        'type': 'refund',
        'from': from.toIso8601String(),
        'to': to.toIso8601String(),
      });
      expect(lines, hasLength(2));
      expect(lines.first.id, 'tx-1');
      expect(lines.first.type, TxType.distribution);
      expect(lines.first.refId, isNull);
      expect(lines.last.reason, '');
      expect(lines.last.issuerId, '');
      expect(lines.last.issuerRole, '');
      expect(lines.last.refId, '7');
      expect(lines.last.type, TxType.purchase);

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/shop/currency/ledger', []);
      await repo.ledger(staffUser, 'fam-1');
      expect(fake.last('GET', 'families/fam-1/shop/currency/ledger').queryParameters, isEmpty);
    });

    test('orders filters by status and paginates', () async {
      fake.json('GET', 'families/fam-1/shop/orders', _page([_orderJson('o1', status: 'rejected'), _orderJson('o2', status: 'rejected')], hasNext: true));
      fake.json('GET', 'families/fam-1/shop/orders', _page([_orderJson('o3', status: 'rejected')]));

      final rejected = (await repo.orders(staffUser, 'fam-1', status: OrderStatus.rejected)).valueOrNull!;
      expect(rejected.map((o) => o.id), ['o1', 'o2', 'o3']);
      expect(fake.last('GET', 'families/fam-1/shop/orders').queryParameters, {'status': 'rejected', 'page': 2, 'pageSize': 100});

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/shop/orders', _page([_orderJson('o4', status: 'completed')]));
      await repo.orders(staffUser, 'fam-1', status: OrderStatus.completed);
      expect(fake.last('GET', 'families/fam-1/shop/orders').queryParameters, {'status': 'completed', 'page': 1, 'pageSize': 100});

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/shop/orders', _page([]));
      await repo.orders(staffUser, 'fam-1');
      expect(fake.last('GET', 'families/fam-1/shop/orders').queryParameters, {'page': 1, 'pageSize': 100});
    });

    test('setOrderStatus refuses pending locally and posts the status and optional note', () async {
      expect((await repo.setOrderStatus(staffUser, 'fam-1', 'o1', OrderStatus.pending)).failureOrNull, const ValidationFailure('shop.err.status'));
      expect(fake.requests, isEmpty);

      fake.noContent('POST', 'families/fam-1/shop/orders/o1/status');

      expect((await repo.setOrderStatus(staffUser, 'fam-1', 'o1', OrderStatus.approved)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/orders/o1/status')), {'status': 'approved'});

      expect((await repo.setOrderStatus(staffUser, 'fam-1', 'o1', OrderStatus.rejected, note: 'Out of stock')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/orders/o1/status')), {'status': 'rejected', 'note': 'Out of stock'});

      fake.routes.clear();
      fake.problem('POST', 'families/fam-1/shop/orders/o1/status', 409, 'invalid_transition');
      expect((await repo.setOrderStatus(staffUser, 'fam-1', 'o1', OrderStatus.completed)).failureOrNull, const ValidationFailure('shop.err.badTransition'));
    });

    test('stats, audit and grades map their payloads', () async {
      fake.json('GET', 'families/fam-1/shop/stats', {
        'totalProducts': 12,
        'activeProducts': 9,
        'outOfStock': 2,
        'activeOffers': 3,
        'totalOrders': 30,
        'pendingOrders': 4,
        'completedOrders': 20,
        'distributed': 900,
        'spent': 450,
        'participants': 15,
        'topProducts': [
          {'name': 'Bible', 'count': 8},
          {'name': 'Candle', 'count': 3},
        ],
        'topCategories': [
          {'name': 'Books', 'count': 10},
        ],
      });
      fake.json('GET', 'families/fam-1/shop/audit', [
        {'at': '2026-12-19T09:30:00Z', 'actor': 'Secretary', 'action': 'order.approve', 'target': 'o1', 'detail': 'ok'},
      ]);
      fake.json('GET', 'auth/grades', [
        {'id': 'g1', 'name': 'Grade 7'},
        {'id': 'g2', 'name': 'Grade 8'},
      ]);

      final stats = (await repo.stats(staffUser, 'fam-1')).valueOrNull!;
      expect(stats.totalProducts, 12);
      expect(stats.activeProducts, 9);
      expect(stats.outOfStock, 2);
      expect(stats.activeOffers, 3);
      expect(stats.totalOrders, 30);
      expect(stats.pendingOrders, 4);
      expect(stats.completedOrders, 20);
      expect(stats.distributed, 900);
      expect(stats.spent, 450);
      expect(stats.participants, 15);
      expect(stats.topProducts, [('Bible', 8), ('Candle', 3)]);
      expect(stats.topCategories, [('Books', 10)]);

      final audit = (await repo.audit(staffUser, 'fam-1')).valueOrNull!;
      expect(audit.single.at, DateTime.utc(2026, 12, 19, 9, 30));
      expect(audit.single.actor, 'Secretary');
      expect(audit.single.action, 'order.approve');
      expect(audit.single.target, 'o1');
      expect(audit.single.detail, 'ok');

      final grades = (await repo.grades(staffUser, 'fam-1')).valueOrNull!;
      expect(grades, [('g1', 'Grade 7'), ('g2', 'Grade 8')]);
    });

    test('stats tolerates missing top lists and audit dates', () async {
      fake.json('GET', 'families/fam-1/shop/stats', {
        'totalProducts': 0,
        'activeProducts': 0,
        'outOfStock': 0,
        'activeOffers': 0,
        'totalOrders': 0,
        'pendingOrders': 0,
        'completedOrders': 0,
        'distributed': 0,
        'spent': 0,
        'participants': 0,
      });
      fake.json('GET', 'families/fam-1/shop/audit', [
        {'actor': null, 'action': null, 'target': null, 'detail': null},
      ]);

      final stats = (await repo.stats(staffUser, 'fam-1')).valueOrNull!;
      expect(stats.topProducts, isEmpty);
      expect(stats.topCategories, isEmpty);

      final audit = (await repo.audit(staffUser, 'fam-1')).valueOrNull!;
      expect(audit.single.at, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
      expect(audit.single.actor, 'null');
      expect(audit.single.detail, 'null');
    });

    test('management calls map forbidden and server failures', () async {
      fake.problem('GET', 'families/fam-1/shop/config', 403, 'forbidden');
      expect((await repo.config(staffUser, 'fam-1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('GET', 'families/fam-1/shop/stats', 500, 'server_error');
      expect((await repo.stats(staffUser, 'fam-1')).failureOrNull, isA<UnexpectedFailure>());

      fake.problem('POST', 'families/fam-1/shop/currency/distribute', 400, 'validation_failed', errors: {
        'amount': ['Too large'],
      });
      expect(
        (await repo.distribute(staffUser, familyId: 'fam-1', studentId: 's1', amount: 10, reason: 'Prize', key: 'k')).failureOrNull,
        const ValidationFailure('Too large'),
      );
    });
  });
}
