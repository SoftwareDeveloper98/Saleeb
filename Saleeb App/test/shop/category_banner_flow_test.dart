import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/shop/data/remote_shop_repository.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _page(List<Map<String, Object?>> items, {bool hasNext = false}) => {
  'items': items,
  'hasNext': hasNext,
};

Map<String, Object?> _configJson() => {
  'familyId': '',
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
  'orderExpiryDays': 14,
};

Map<String, Object?> _productJson(
  String id, {
  String? categoryId = 'c1',
  int price = 100,
  int? originalPrice,
  int stock = 5,
  String status = 'active',
  String? image = '/img.png',
}) => {
  'id': id,
  'nameAr': 'منتج $id',
  'nameEn': 'Product $id',
  'description': 'Description $id',
  'image': image,
  'categoryId': categoryId,
  'price': price,
  'originalPrice': originalPrice,
  'stock': stock,
  'status': status,
  'rowVersion': 1,
};

Map<String, Object?> _offerJson(
  String id, {
  String? productId,
  String? categoryId,
  int? discountPercent = 20,
  int? discountedPrice,
  String startsAt = '2026-12-19T00:00:00Z',
  String endsAt = '2026-12-20T00:00:00Z',
  String status = 'active',
  List<String> gradeIds = const [],
}) => {
  'id': id,
  'productId': ?productId,
  if (productId == null) 'categoryId': categoryId ?? 'c1',
  'titleAr': '',
  'titleEn': '',
  'descAr': '',
  'descEn': '',
  'image': null,
  'discountPercent': discountPercent,
  'discountedPrice': discountedPrice,
  'startsAt': startsAt,
  'endsAt': endsAt,
  'status': status,
  'gradeIds': gradeIds,
  'maxPerUser': null,
  'limit': null,
  'sold': 0,
  'showOnDashboard': true,
};

Map<String, Object?> _bannerJson(
  String id, {
  String categoryId = 'c1',
  String titleEn = 'Featured books',
  String titleAr = '',
  String subtitleEn = 'Pick one',
  String subtitleAr = '',
  String image = '/banner.png',
  List<String> productIds = const [],
  bool featuredOnly = false,
  bool discountedOnly = false,
  bool availableOnly = true,
  String sort = 'featured',
  int maxItems = 8,
  bool autoPlay = true,
  int intervalSeconds = 4,
  bool swipe = true,
  String animation = 'slide',
  bool showCountdown = true,
  String cta = 'viewCategory',
  String ctaAr = '',
  String ctaEn = 'Open',
  String status = 'published',
  String? start,
  String? end,
  int priority = 0,
}) => {
  'id': id,
  'categoryId': categoryId,
  'titleAr': titleAr,
  'titleEn': titleEn,
  'subtitleAr': subtitleAr,
  'subtitleEn': subtitleEn,
  'image': image,
  'productIds': productIds,
  'featuredOnly': featuredOnly,
  'discountedOnly': discountedOnly,
  'availableOnly': availableOnly,
  'sort': sort,
  'maxItems': maxItems,
  'autoPlay': autoPlay,
  'intervalSeconds': intervalSeconds,
  'swipe': swipe,
  'animation': animation,
  'showCountdown': showCountdown,
  'cta': cta,
  'ctaAr': ctaAr,
  'ctaEn': ctaEn,
  'status': status,
  'start': start,
  'end': end,
  'priority': priority,
};

void main() {
  late FakeApi fake;
  late RemoteShopRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteShopRepository(testDio(fake), now: () => fixedNow());
  });

  group('banner lifecycle through the shop API', () {
    test('manager creates, publishes and reorders banners then sees them on the student home', () async {
      final banners = <Map<String, Object?>>[];
      final liveBanners = <Map<String, Object?>>[];

      fake.on('POST', 'families/fam-1/shop/banners', (req) {
        final body = Map<String, dynamic>.from(req.data as Map);
        final saved = {...body, 'id': 'b1'};
        banners.add(saved);
        return FakeApi.jsonBody(null, 204);
      });
      fake.on('GET', 'families/fam-1/shop/banners', (_) => FakeApi.jsonBody(banners));
      fake.on('PUT', 'families/fam-1/shop/banners/b1', (req) {
        final body = Map<String, dynamic>.from(req.data as Map);
        banners[banners.indexWhere((b) => b['id'] == 'b1')] = {...body, 'id': 'b1', 'familyId': 'fam-1'};
        return ResponseBody.fromString('', 204);
      });
      fake.on('POST', 'families/fam-1/shop/banners/b1/status', (req) {
        final status = FakeApi.bodyOf(req)['status'] as String;
        final idx = banners.indexWhere((b) => b['id'] == 'b1');
        banners[idx] = {...banners[idx], 'status': status};
        if (status == 'published') {
          liveBanners
            ..clear()
            ..add(Map<String, Object?>.from(banners[idx]));
        } else {
          liveBanners.clear();
        }
        return ResponseBody.fromString('', 204);
      });
      fake.on('PUT', 'families/fam-1/shop/banners/order', (_) => ResponseBody.fromString('', 204));

      // Student-view catalog endpoints.
      fake.json('GET', 'families/fam-1/shop/categories', [
        {'id': 'c1', 'nameAr': 'كتب', 'nameEn': 'Books', 'order': 1},
      ]);
      fake.json('GET', 'families/fam-1/shop/products', _page([
        _productJson('p1', price: 100),
        _productJson('p2', price: 60, originalPrice: 80),
        _productJson('p3', price: 40),
      ]));
      fake.json('GET', 'families/fam-1/shop/offers', _page([
        _offerJson('o-p2', productId: 'p2', discountPercent: 25, discountedPrice: null),
      ]));
      fake.json('GET', 'families/fam-1/shop/config', _configJson());
      fake.json('GET', 'families/fam-1/shop/me/wallet', {'balance': 0});
      fake.on('GET', 'families/fam-1/shop/banners/live', (_) => FakeApi.jsonBody(liveBanners));

      // Before anything is created the student home has no banners.
      final before = (await repo.home(studentUser)).valueOrNull!;
      expect(before.banners, isEmpty);

      // Create a draft banner.
      final draft = CategoryBanner(
        id: '',
        familyId: 'fam-1',
        categoryId: 'c1',
        titleAr: 'كتب مميزة',
        titleEn: 'Featured books',
        subtitleAr: 'اختر كتابك',
        subtitleEn: 'Pick your book',
        image: '/banner.png',
        productIds: const ['p2', 'p1'],
        discountedOnly: true,
        sort: BannerSort.highestDiscount,
        maxItems: 2,
        autoPlay: false,
        intervalSeconds: 6,
        swipe: false,
        animation: BannerAnimation.fade,
        showCountdown: true,
        cta: BannerCta.offers,
        ctaAr: 'العروض',
        ctaEn: 'Offers',
        stored: BannerStatus.draft,
        priority: 5,
      );
      expect((await repo.saveBanner(staffUser, draft)).isOk, isTrue);
      final createdBody = FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/banners'));
      expect(createdBody['id'], '');
      expect(createdBody['familyId'], 'fam-1');
      expect(createdBody['status'], 'draft');

      final listed = (await repo.banners(staffUser, 'fam-1')).valueOrNull!;
      expect(listed, hasLength(1));
      expect(listed.single.id, 'b1');
      expect(listed.single.familyId, 'fam-1');
      expect(listed.single.titleAr, 'كتب مميزة');
      expect(listed.single.titleEn, 'Featured books');
      expect(listed.single.subtitleAr, 'اختر كتابك');
      expect(listed.single.subtitleEn, 'Pick your book');
      expect(listed.single.image, '/banner.png');
      expect(listed.single.productIds, ['p2', 'p1']);
      expect(listed.single.discountedOnly, isTrue);
      expect(listed.single.availableOnly, isTrue);
      expect(listed.single.sort, BannerSort.highestDiscount);
      expect(listed.single.maxItems, 2);
      expect(listed.single.autoPlay, isFalse);
      expect(listed.single.intervalSeconds, 6);
      expect(listed.single.swipe, isFalse);
      expect(listed.single.animation, BannerAnimation.fade);
      expect(listed.single.cta, BannerCta.offers);
      expect(listed.single.ctaEn, 'Offers');
      expect(listed.single.stored, BannerStatus.draft);
      expect(listed.single.priority, 5);
      expect(listed.single.title(true), 'كتب مميزة');
      expect(listed.single.subtitle(false), 'Pick your book');
      expect(listed.single.ctaLabel(true), 'العروض');

      // Draft banners are never shown to students.
      final whileDraft = (await repo.home(studentUser)).valueOrNull!;
      expect(whileDraft.banners, isEmpty);

      // Edit the banner (PUT) and keep it a draft.
      expect((await repo.saveBanner(staffUser, listed.single.copyWith(titleEn: 'Featured books 2'))).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/banners/b1'))['titleEn'], 'Featured books 2');

      // Publish it.
      expect((await repo.setBannerStatus(staffUser, 'fam-1', 'b1', BannerStatus.published)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/banners/b1/status')), {'status': 'published'});

      // Student home now resolves the banner. It is discounted-only and the
      // manual pick only contains p2 (p1 has no offer), capped at maxItems.
      final live = (await repo.home(studentUser)).valueOrNull!;
      expect(live.banners, hasLength(1));
      final view = live.banners.single;
      expect(view.banner.id, 'b1');
      expect(view.banner.familyId, 'fam-1');
      expect(view.banner.titleEn, 'Featured books 2');
      expect(view.items.map((i) => i.product.id), ['p2']);
      expect(view.items.single.quote.unit, 60);
      expect(view.items.single.quote.regular, 80);
      expect(view.items.single.quote.discounted, isTrue);
      expect(view.items.single.offerEnd, DateTime.utc(2026, 12, 20));

      // Reorder forwards the ids list verbatim.
      expect((await repo.reorderBanners(staffUser, 'fam-1', ['b1'])).isOk, isTrue);
      expect(FakeApi.listBodyOf(fake.last('PUT', 'families/fam-1/shop/banners/order')), ['b1']);

      // Disabling removes it from the live home immediately.
      expect((await repo.setBannerStatus(staffUser, 'fam-1', 'b1', BannerStatus.disabled)).isOk, isTrue);
      final afterDisable = (await repo.home(studentUser)).valueOrNull!;
      expect(afterDisable.banners, isEmpty);

      // Delete hits the documented endpoint.
      fake.on('DELETE', 'families/fam-1/shop/banners/b1', (_) => ResponseBody.fromString('', 204));
      expect((await repo.deleteBanner(staffUser, 'fam-1', 'b1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/shop/banners/b1'), hasLength(1));
    });

    test('home keeps only live banners in priority order and drops empty ones', () async {
      fake.json('GET', 'families/fam-1/shop/categories', []);
      fake.json('GET', 'families/fam-1/shop/products', _page([
        _productJson('p1', price: 50),
        _productJson('p2', price: 80, stock: 0),
        _productJson('p3', price: 30, status: 'hidden'),
      ]));
      fake.json('GET', 'families/fam-1/shop/offers', _page([]));
      fake.json('GET', 'families/fam-1/shop/config', _configJson());
      fake.json('GET', 'families/fam-1/shop/me/wallet', {'balance': 0});
      fake.json('GET', 'families/fam-1/shop/banners/live', [
        _bannerJson('b-late', priority: 1, start: '2026-12-20T00:00:00Z'),
        _bannerJson('b-second', categoryId: 'c1', priority: 3, titleEn: 'Second'),
        _bannerJson('b-first', categoryId: 'c1', priority: 2, titleEn: 'First'),
        _bannerJson('b-draft', status: 'draft', priority: 0),
        _bannerJson('b-disabled', status: 'disabled', priority: 0),
        _bannerJson('b-empty', categoryId: 'c2', priority: 0),
        _bannerJson('b-soldout-only', categoryId: 'c1', productIds: ['p2'], availableOnly: true, priority: 0),
        _bannerJson('b-hidden-only', categoryId: 'c1', productIds: ['p3'], availableOnly: true, priority: 0),
        _bannerJson('b-expired', end: '2026-12-19T09:59:59Z', priority: 0),
      ]);

      final home = (await repo.home(studentUser)).valueOrNull!;

      expect(home.banners.map((v) => v.banner.id), ['b-first', 'b-second']);
      expect(home.banners.first.banner.titleEn, 'First');
      expect(home.banners.first.items.map((i) => i.product.id), ['p1']);
      expect(home.banners.last.banner.titleEn, 'Second');
      expect(home.banners.last.items.map((i) => i.product.id), ['p1']);
      expect(home.banners.every((v) => v.items.every((i) => i.product.categoryId == 'c1')), isTrue);
    });

    test('banner fields drive filtering, tracking-free sorting and caps on the preview endpoint', () async {
      fake.json('GET', 'families/fam-1/shop/products', _page([
        _productJson('p1', price: 100, originalPrice: 125),
        _productJson('p2', price: 60, originalPrice: 60),
        _productJson('p3', price: 40, originalPrice: 50),
        _productJson('p4', price: 81, originalPrice: 90, stock: 0),
        _productJson('p-other', categoryId: 'c2', price: 10, originalPrice: 10),
      ]));
      fake.json('GET', 'families/fam-1/shop/offers', _page([
        _offerJson('o1', productId: 'p1', discountPercent: 20),
        _offerJson('o3', productId: 'p3', discountPercent: null, discountedPrice: 40),
        _offerJson('o4', productId: 'p4', discountPercent: 10),
      ]));

      // Manual picks in the management order; p-other is another category so
      // it can never leak into the preview even when requested manually.
      final manual = CategoryBanner(
        id: '',
        familyId: 'fam-1',
        categoryId: 'c1',
        titleEn: 'Manual',
        productIds: const ['p3', 'p-other', 'p1'],
        sort: BannerSort.custom,
      );
      final items = (await repo.previewBanner(staffUser, manual)).valueOrNull!;
      expect(items.map((i) => i.product.id), ['p3', 'p1']);
      expect(items.first.quote.unit, 40);
      expect(items.first.offerEnd, DateTime.utc(2026, 12, 20));
      expect(items.last.quote.unit, 100);
      expect(items.last.quote.regular, 125);

      // Discounted-only excludes products without an offer and sold-out items
      // when availableOnly stays on.
      final discounted = manual.copyWith(
        productIds: const [],
        discountedOnly: true,
        availableOnly: true,
        sort: BannerSort.highestDiscount,
      );
      final onlyDiscounted = (await repo.previewBanner(staffUser, discounted)).valueOrNull!;
      expect(onlyDiscounted.map((i) => i.product.id), ['p1', 'p3']);

      // availableOnly false still never shows hidden/draft/archived products,
      // while then zero-stock active products become visible.
      final withUnavailable = discounted.copyWith(availableOnly: false);
      final allDiscounted = (await repo.previewBanner(staffUser, withUnavailable)).valueOrNull!;
      expect(allDiscounted.map((i) => i.product.id), ['p1', 'p3', 'p4']);

      // Lowest price and maxItems cap.
      final cheapest = manual.copyWith(
        productIds: const [],
        sort: BannerSort.lowestPrice,
        maxItems: 1,
      );
      final low = (await repo.previewBanner(staffUser, cheapest)).valueOrNull!;
      expect(low.map((i) => i.product.id), ['p3']);
    });

    test('saveBanner validation blocks invalid schedules, intervals and limits before any request', () async {
      final base = CategoryBanner(
        id: '',
        familyId: 'fam-1',
        categoryId: 'c1',
        titleEn: 'Banner',
        start: DateTime.utc(2026, 12, 20),
        end: DateTime.utc(2026, 12, 19),
      );
      expect((await repo.saveBanner(staffUser, base)).failureOrNull, const ValidationFailure('shop.v.dates'));
      expect(
        (await repo.saveBanner(staffUser, base.copyWith(clearSchedule: true, intervalSeconds: 31))).failureOrNull,
        const ValidationFailure('shop.v.interval'),
      );
      expect(
        (await repo.saveBanner(staffUser, base.copyWith(clearSchedule: true, maxItems: 21))).failureOrNull,
        const ValidationFailure('shop.v.maxItems'),
      );
      expect(fake.requests, isEmpty);

      fake.on('POST', 'families/fam-1/shop/banners', (_) => ResponseBody.fromString('', 204));
      final valid = CategoryBanner(
        id: '',
        familyId: 'fam-1',
        categoryId: 'c1',
        titleEn: 'Scheduled',
        start: DateTime.utc(2026, 12, 20),
        end: DateTime.utc(2026, 12, 22),
        stored: BannerStatus.draft,
        priority: 1,
      );
      expect((await repo.saveBanner(staffUser, valid)).isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/banners'));
      expect(body['start'], '2026-12-20T00:00:00.000Z');
      expect(body['end'], '2026-12-22T00:00:00.000Z');
      expect(body['status'], 'draft');
    });

    test('banner endpoints map transport and server failures', () async {
      fake.problem('GET', 'families/fam-1/shop/banners', 403, 'forbidden');
      expect((await repo.banners(staffUser, 'fam-1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('POST', 'families/fam-1/shop/banners/b1/status', 404, 'not_found');
      expect((await repo.setBannerStatus(staffUser, 'fam-1', 'b1', BannerStatus.published)).failureOrNull, isA<NotFoundFailure>());

      fake.problem('PUT', 'families/fam-1/shop/banners/order', 500, 'server_error');
      expect((await repo.reorderBanners(staffUser, 'fam-1', ['b1'])).failureOrNull, isA<UnexpectedFailure>());
    });
  });
}

