@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/shop/data/remote_shop_repository.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _admin = String.fromEnvironment('LIVE_ADMIN');
const _pw = String.fromEnvironment('LIVE_PASSWORD');
const _adminPw = String.fromEnvironment('LIVE_ADMIN_PASSWORD');

Future<(RemoteShopRepository, dynamic)> _login(String id, String pw) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: pw)).valueOrNull!;
  return (RemoteShopRepository(dio), user);
}

void main() {
  test('live shop extras: config, category edit, category offer, banner, order flow, audit',
      skip: _student.isEmpty || _staff.isEmpty || _admin.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (stu, su) = await _login(_student, _pw);
    final (sec, au) = await _login(_staff, _pw);
    final (adm, ad) = await _login(_admin, _adminPw);
    final fam = su.familyId as String;

    // config: defaults/seeded readable by the student; saved by admin
    final c0 = (await stu.config(su, fam)).valueOrNull!;
    final saved = await adm.saveConfig(ad, FamilyShopConfig(familyId: fam, titleAr: 'متجر', titleEn: 'Live Shop', accent: '#112233', currency: c0.currency, orderExpiryDays: 10));
    expect(saved.failureOrNull, isNull);
    expect((await stu.config(su, fam)).valueOrNull!.titleEn, 'Live Shop');
    expect((await stu.saveConfig(su, c0)).isErr, isTrue, reason: 'a student may not save the shop settings');
    await adm.saveConfig(ad, c0);

    // category create + edit
    final suffix = DateTime.now().millisecondsSinceEpoch;
    expect((await sec.saveCategory(au, ShopCategory(id: '', familyId: fam, nameAr: 'فئة', nameEn: 'Live $suffix', order: 90))).failureOrNull, isNull);
    var cat = (await sec.categories(au, fam)).valueOrNull!.firstWhere((c) => c.nameEn == 'Live $suffix');
    expect((await sec.saveCategory(au, ShopCategory(id: cat.id, familyId: fam, nameAr: 'معدل', nameEn: 'Edited $suffix', order: 91))).failureOrNull, isNull);
    cat = (await sec.categories(au, fam)).valueOrNull!.firstWhere((c) => c.id == cat.id);
    expect(cat.nameEn, 'Edited $suffix');

    // a product in it, then a category-wide offer
    final prod = await sec.saveProduct(au, ShopProduct(id: '', familyId: fam, nameAr: 'منتج', nameEn: 'P$suffix', categoryId: cat.id, price: 100, quantity: 5, status: ProductStatus.active));
    expect(prod.failureOrNull, isNull);
    final now = DateTime.now().toUtc();
    final offer = ShopOffer(id: '', familyId: fam, titleEn: 'Cat deal', titleAr: 'عرض', target: OfferTarget.category, targetId: cat.id, discountPercent: 25, start: now.subtract(const Duration(hours: 1)), end: now.add(const Duration(hours: 4)), stored: OfferStatus.active);
    expect((await sec.saveOffer(au, offer)).failureOrNull, isNull);
    final offers = (await sec.offers(au, fam)).valueOrNull!;
    final mine = offers.firstWhere((o) => o.targetId == cat.id);
    expect(mine.target, OfferTarget.category);
    expect(mine.statusAt(now), OfferStatus.active);
    final home = (await stu.home(su)).valueOrNull!;
    final p = home.products.firstWhere((p) => p.nameEn == 'P$suffix');
    expect(home.quotes[p.id]!.unit, 75);

    // banner on that category: create draft -> publish -> visible on the home
    final b = CategoryBanner(id: '', familyId: fam, categoryId: cat.id, titleEn: 'Live banner', titleAr: 'بانر');
    expect((await sec.saveBanner(au, b)).failureOrNull, isNull);
    final created = (await sec.banners(au, fam)).valueOrNull!.firstWhere((x) => x.categoryId == cat.id);
    expect((await sec.previewBanner(au, created)).valueOrNull!.map((i) => i.product.nameEn), contains('P$suffix'));
    expect((await stu.home(su)).valueOrNull!.banners.any((v) => v.banner.id == created.id), isFalse, reason: 'a draft is not shown');
    expect((await sec.setBannerStatus(au, fam, created.id, BannerStatus.published)).failureOrNull, isNull);
    expect((await stu.home(su)).valueOrNull!.banners.any((v) => v.banner.id == created.id), isTrue);

    // offer state: disabling removes the discount
    expect((await sec.setOfferState(au, fam, mine.id, OfferStatus.disabled)).failureOrNull, isNull);
    expect((await stu.home(su)).valueOrNull!.quotes[p.id]!.unit, 100);

    // order status flow: buy -> approved -> ready -> completed
    final bal = (await stu.wallet(su)).valueOrNull!.balance;
    if (bal < 100) await sec.distribute(au, familyId: fam, studentId: su.id, amount: 200, reason: 'live', key: 'x$suffix');
    final r = (await stu.purchase(su, productId: p.id, qty: 1, key: 'ord$suffix')).valueOrNull!;
    for (final s in [OrderStatus.approved, OrderStatus.ready, OrderStatus.completed]) {
      expect((await sec.setOrderStatus(au, fam, r.order.id, s)).failureOrNull, isNull, reason: s.name);
    }
    expect((await sec.orders(au, fam, status: OrderStatus.completed)).valueOrNull!.any((o) => o.id == r.order.id), isTrue);

    // the audit trail has it all; cleanup
    final audit = (await sec.audit(au, fam)).valueOrNull!;
    expect(audit.map((a) => a.action), containsAll(['category.edit', 'offer.create', 'banner.create', 'order.status']));
    expect((await sec.deleteBanner(au, fam, created.id)).failureOrNull, isNull);
    expect((await sec.deleteOffer(au, fam, mine.id)).failureOrNull, isNull);
  });
}
