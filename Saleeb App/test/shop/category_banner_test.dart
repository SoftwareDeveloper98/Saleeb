import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';

void main() {
  final now = DateTime.utc(2026, 12, 12, 15);

  ShopProduct prod(String id, {String family = 'F1', String cat = 'AUD', int price = 100, bool featured = false, ProductStatus status = ProductStatus.active, int? qty, DateTime? created}) =>
      ShopProduct(id: id, familyId: family, nameEn: id, categoryId: cat, price: price, featured: featured, status: status, quantity: qty, createdAt: created);

  ShopOffer off(String target, {int pct = 25, DateTime? end, String family = 'F1', bool category = false}) => ShopOffer(
    id: 'O-$target', familyId: family, titleEn: 'x', target: category ? OfferTarget.category : OfferTarget.product, targetId: target, discountPercent: pct, start: now.subtract(const Duration(hours: 1)), end: end ?? now.add(const Duration(hours: 2)), stored: OfferStatus.active,
  );

  Map<String, PriceQuote> quotes(List<ShopProduct> ps, List<ShopOffer> os, [DateTime? at]) => {for (final p in ps) p.id: ShopPricing.quote(p, os, at ?? now)};

  CategoryBanner banner({String cat = 'AUD', List<String> ids = const [], bool featured = false, bool discounted = false, bool available = true, BannerSort sort = BannerSort.featured, int max = 8, BannerStatus st = BannerStatus.published, DateTime? start, DateTime? end}) => CategoryBanner(
    id: 'B1', familyId: 'F1', categoryId: cat, titleEn: 'Headphones', productIds: ids, featuredOnly: featured, discountedOnly: discounted, availableOnly: available, sort: sort, maxItems: max, stored: st, start: start, end: end,
  );

  final ps = [
    prod('airpods', price: 500),
    prod('headphones', price: 200, featured: true),
    prod('speaker', price: 300),
    prod('watch', cat: 'DEV', price: 500), // other category
    prod('other-fam', family: 'F2'), // other family
    prod('hidden', status: ProductStatus.hidden),
    prod('draft', status: ProductStatus.draft),
    prod('archived', status: ProductStatus.archived),
    prod('sold-out', qty: 0),
  ];

  List<String> ids(CategoryBanner b, List<ShopProduct> p, List<ShopOffer> o, [DateTime? at]) => BannerResolver.items(b, p, quotes(p, o, at)).map((i) => i.product.id).toList();

  test('only products of the banner category and family, never hidden ones', () {
    final r = ids(banner(available: false), ps, []);
    expect(r.toSet(), equals({'airpods', 'headphones', 'speaker', 'sold-out'}));
    expect(r, isNot(contains('watch')));
    expect(r, isNot(contains('other-fam')));
    expect(r, isNot(contains('hidden')));
    expect(r, isNot(contains('draft')));
    expect(r, isNot(contains('archived')));
  });

  test('available-only drops sold-out products', () {
    expect(ids(banner(), ps, []), isNot(contains('sold-out')));
  });

  test('featured first, then by id', () {
    expect(ids(banner(), ps, []), equals(['headphones', 'airpods', 'speaker']));
  });

  test('discounted-only keeps products with an active offer and shows the discounted price', () {
    final o = [off('airpods', pct: 20)];
    final items = BannerResolver.items(banner(discounted: true), ps, quotes(ps, o));
    expect(items.map((i) => i.product.id).toList(), equals(['airpods']));
    expect(items.single.quote.unit, equals(400));
    expect(items.single.quote.regular, equals(500));
    expect(items.single.quote.percentOff, equals(20));
    expect(items.single.offerEnd, isNotNull);
  });

  test('category-wide offer counts for every product of that category only', () {
    final o = [off('AUD', pct: 10, category: true)];
    expect(ids(banner(discounted: true), ps, o).toSet(), equals({'airpods', 'headphones', 'speaker'}));
    expect(ids(banner(cat: 'DEV', discounted: true), ps, o), isEmpty);
  });

  test('an expired offer disappears from a discounted-only banner and the price returns', () {
    final o = [off('airpods', end: now.add(const Duration(minutes: 10)))];
    expect(ids(banner(discounted: true), ps, o), equals(['airpods']));
    final later = now.add(const Duration(minutes: 11));
    expect(ids(banner(discounted: true), ps, o, later), isEmpty);
    final plain = BannerResolver.items(banner(), ps, quotes(ps, o, later)).firstWhere((i) => i.product.id == 'airpods');
    expect(plain.quote.unit, equals(500));
    expect(plain.quote.discounted, isFalse);
  });

  test('an offer of another family never discounts this one', () {
    final o = [off('airpods', family: 'F2')];
    expect(ids(banner(discounted: true), ps, o), isEmpty);
  });

  test('sorting strategies', () {
    final o = [off('speaker', pct: 50), off('airpods', pct: 10)];
    expect(ids(banner(sort: BannerSort.highestDiscount), ps, o).first, equals('speaker'));
    expect(ids(banner(sort: BannerSort.lowestPrice), ps, []), equals(['headphones', 'speaker', 'airpods']));
    expect(ids(banner(sort: BannerSort.highestPrice), ps, []), equals(['airpods', 'speaker', 'headphones']));
    final newest = [prod('old', created: DateTime.utc(2026, 1, 1)), prod('new', created: DateTime.utc(2026, 12, 1))];
    expect(ids(banner(sort: BannerSort.newest), newest, []), equals(['new', 'old']));
  });

  test('manual pick is limited to the category and keeps management order', () {
    final b = banner(ids: ['speaker', 'watch', 'airpods'], sort: BannerSort.custom);
    expect(ids(b, ps, []), equals(['speaker', 'airpods'])); // watch is another category
  });

  test('max items caps the carousel', () {
    expect(ids(banner(max: 2), ps, []).length, equals(2));
  });

  test('an empty category yields nothing (no fallback to other products)', () {
    expect(ids(banner(cat: 'GFT'), ps, []), isEmpty);
    final views = BannerResolver.views([banner(cat: 'GFT')], ps, quotes(ps, []), now, 'F1');
    expect(views, isEmpty);
  });

  test('live only when published and inside the schedule (Cairo-trusted now)', () {
    expect(banner().liveAt(now), isTrue);
    expect(banner(st: BannerStatus.draft).liveAt(now), isFalse);
    expect(banner(st: BannerStatus.disabled).liveAt(now), isFalse);
    expect(banner(start: now.add(const Duration(hours: 1))).liveAt(now), isFalse);
    expect(banner(end: now.subtract(const Duration(minutes: 1))).liveAt(now), isFalse);
    expect(banner(start: now.subtract(const Duration(hours: 1)), end: now.add(const Duration(hours: 1))).liveAt(now), isTrue);
  });

  test('views: own family only, ordered by priority, each with its own category products', () {
    final b1 = banner().copyWith(priority: 2);
    final b2 = CategoryBanner(id: 'B2', familyId: 'F1', categoryId: 'DEV', titleEn: 'Devices', stored: BannerStatus.published, priority: 1);
    final b3 = CategoryBanner(id: 'B3', familyId: 'F2', categoryId: 'AUD', titleEn: 'Foreign', stored: BannerStatus.published);
    final v = BannerResolver.views([b1, b2, b3], ps, quotes(ps, []), now, 'F1');
    expect(v.map((x) => x.banner.id).toList(), equals(['B2', 'B1']));
    expect(v[0].items.map((i) => i.product.id).toList(), equals(['watch']));
    expect(v[1].items.every((i) => i.product.categoryId == 'AUD'), isTrue);
  });

  test('validation and json round-trip', () {
    expect(banner().validate(), isNull);
    expect(CategoryBanner(id: '', familyId: 'F1', categoryId: '', titleEn: 'x').validate(), equals('shop.v.category'));
    expect(CategoryBanner(id: '', familyId: 'F1', categoryId: 'A').validate(), equals('shop.v.name'));
    expect(CategoryBanner(id: '', familyId: 'F1', categoryId: 'A', titleEn: 'x', intervalSeconds: 1).validate(), equals('shop.v.interval'));
    expect(CategoryBanner(id: '', familyId: 'F1', categoryId: 'A', titleEn: 'x', maxItems: 0).validate(), equals('shop.v.maxItems'));
    final b = banner(ids: ['a', 'b'], sort: BannerSort.custom).copyWith(animation: BannerAnimation.fade, intervalSeconds: 3, swipe: false, cta: BannerCta.offers, priority: 4);
    final r = CategoryBanner.fromJson(b.toJson());
    expect(r.familyId, equals('F1'));
    expect(r.categoryId, equals('AUD'));
    expect(r.productIds, equals(['a', 'b']));
    expect(r.animation, equals(BannerAnimation.fade));
    expect(r.intervalSeconds, equals(3));
    expect(r.swipe, isFalse);
    expect(r.cta, equals(BannerCta.offers));
    expect(r.priority, equals(4));
  });

  test('permission defaults: secretary all, assistant no publish/delete/schedule, servant view only', () {
    for (final a in [ShopPerm.bannersView, ShopPerm.bannersPublish, ShopPerm.bannersSchedule, ShopPerm.bannersDelete, ShopPerm.bannersReorder]) {
      expect(ShopPerm.defaultAllows('secretary', a), isTrue, reason: a);
    }
    expect(ShopPerm.defaultAllows('assistant_secretary', ShopPerm.bannersEdit), isTrue);
    expect(ShopPerm.defaultAllows('assistant_secretary', ShopPerm.bannersPublish), isFalse);
    expect(ShopPerm.defaultAllows('assistant_secretary', ShopPerm.bannersDelete), isFalse);
    expect(ShopPerm.defaultAllows('assistant_secretary', ShopPerm.bannersSchedule), isFalse);
    expect(ShopPerm.defaultAllows('servant', ShopPerm.bannersView), isTrue);
    expect(ShopPerm.defaultAllows('servant', ShopPerm.bannersEdit), isFalse);
    expect(ShopPerm.defaultAllows('student', ShopPerm.bannersView), isFalse);
  });
}
