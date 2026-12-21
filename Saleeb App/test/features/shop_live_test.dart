@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/shop/data/remote_shop_repository.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';

const _student = String.fromEnvironment('LIVE_USER');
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
  test('live shop + wallet', skip: _student.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (stu, su) = await _login(_student, _pw);
    final (adm, au) = await _login(_admin, _adminPw);

    // --- student sees the catalogue
    final home = (await stu.home(su)).valueOrNull!;
    expect(home.products, isNotEmpty);
    expect(home.categories, isNotEmpty);
    // ignore: avoid_print
    print('home: ${home.products.length} products, ${home.categories.length} categories, balance=${home.balance}, offers=${home.offers.length}');
    final discounted = home.quotes.values.where((q) => q.discounted).length;
    // ignore: avoid_print
    print('discounted quotes: $discounted');

    // --- student wallet history adds up
    final w = (await stu.wallet(su)).valueOrNull!;
    expect(w.transactions.fold<int>(0, (a, t) => a + t.amount), w.balance);
    expect(w.transactions.first.newBalance, w.balance);

    // --- admin hands out currency, student sees it
    final students = (await adm.students(au, su.familyId!)).valueOrNull!;
    expect(students.any((s) => s.id == su.id), isTrue);
    final before = w.balance;
    final tx = await adm.distribute(au, familyId: su.familyId!, studentId: su.id, amount: 500, reason: 'live test', key: 'k');
    expect(tx.failureOrNull, isNull);
    expect((await stu.wallet(su)).valueOrNull!.balance, before + 500);

    // --- purchase: charged once, repeat with the same key is not charged again
    final p = home.products.firstWhere((p) => p.purchasable && (p.quantity ?? 0) > 2);
    final unit = home.quotes[p.id]!.unit;
    final key = 'live-${DateTime.now().microsecondsSinceEpoch}';
    final r1 = (await stu.purchase(su, productId: p.id, qty: 1, key: key)).valueOrNull!;
    expect(r1.order.unitPrice, unit);
    expect(r1.newBalance, before + 500 - unit);
    final r2 = (await stu.purchase(su, productId: p.id, qty: 1, key: key)).valueOrNull!;
    expect(r2.order.id, r1.order.id);
    expect((await stu.wallet(su)).valueOrNull!.balance, before + 500 - unit);

    // --- insufficient balance / bad qty
    final big = home.products.reduce((a, b) => a.price >= b.price ? a : b);
    final broke = await stu.purchase(su, productId: big.id, qty: 10, key: 'k-${DateTime.now().microsecondsSinceEpoch}');
    expect(broke.failureOrNull, isA<ValidationFailure>());
    expect((await stu.purchase(su, productId: p.id, qty: 99, key: 'x')).failureOrNull, isA<ValidationFailure>());

    // --- orders + admin completes one
    final mine = (await stu.myOrders(su)).valueOrNull!;
    expect(mine.any((o) => o.id == r1.order.id), isTrue);
    expect((await adm.setOrderStatus(au, su.familyId!, r1.order.id, OrderStatus.completed)).failureOrNull, isNull);
    expect((await stu.myOrders(su)).valueOrNull!.firstWhere((o) => o.id == r1.order.id).status, OrderStatus.completed);

    // --- student can not use staff endpoints; unsupported ops are explicit
    expect((await stu.distribute(su, familyId: su.familyId!, studentId: su.id, amount: 5, reason: 'cheat!', key: 'z')).failureOrNull, isA<UnauthorizedFailure>());
    expect((await adm.banners(au, su.familyId!)).failureOrNull, isNull);
    expect((await stu.banners(su, su.familyId!)).failureOrNull, isA<UnauthorizedFailure>());

    // --- admin catalogue management round trip
    final cat = (await adm.categories(au, su.familyId!)).valueOrNull!.first;
    expect((await adm.saveProduct(au, ShopProduct(id: '', familyId: su.familyId!, nameAr: 'منتج اختبار', nameEn: 'Live test', categoryId: cat.id, price: 7, quantity: 3, status: ProductStatus.active))).failureOrNull, isNull);
    final created = (await adm.products(au, su.familyId!)).valueOrNull!.firstWhere((x) => x.nameEn == 'Live test');
    expect((await adm.adjustStock(au, su.familyId!, created.id, 4)).failureOrNull, isNull);
    expect((await adm.products(au, su.familyId!)).valueOrNull!.firstWhere((x) => x.id == created.id).quantity, 7);
    expect((await adm.deleteProduct(au, su.familyId!, created.id)).failureOrNull, isNull);
    final stats = (await adm.stats(au, su.familyId!)).valueOrNull!;
    expect(stats.totalOrders, greaterThan(0));
    // ignore: avoid_print
    print('stats: orders=${stats.totalOrders} distributed=${stats.distributed} spent=${stats.spent}');
  });
}
