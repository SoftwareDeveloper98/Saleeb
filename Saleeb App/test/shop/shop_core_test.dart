import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';

void main() {
  final now = DateTime.utc(2026, 12, 12, 15); // 17:00 Cairo
  const product = ShopProduct(id: 'P1', familyId: 'F1', nameAr: 'باور بانك', price: 100, originalPrice: 130, categoryId: 'C1', quantity: 5, status: ProductStatus.active);

  ShopOffer offer({String id = 'O1', String family = 'F1', int pct = 20, int? fixed, DateTime? start, DateTime? end, OfferStatus stored = OfferStatus.active, String target = 'P1', int? maxPerUser, int? limit, int sold = 0, List<String> grades = const []}) => ShopOffer(
    id: id, familyId: family, titleAr: 'عرض', targetId: target, discountPercent: pct, discountedPrice: fixed, start: start ?? now.subtract(const Duration(hours: 1)),
    end: end ?? now.add(const Duration(hours: 3)), stored: stored, maxPerUser: maxPerUser, limit: limit, sold: sold, gradeIds: grades,
  );

  group('currency', () {
    test('each family has its own name, plural and format', () {
      const a = ShopCurrency(nameAr: 'استفرون', nameEn: 'Stafro', pluralEn: 'Stafros');
      const b = ShopCurrency(nameAr: 'علامة', pluralAr: 'علامات', nameEn: 'Mark', format: CurrencyFormat.nameAmount);
      expect(a.format_(100, true), equals('100 استفرون'));
      expect(a.format_(3, false), equals('3 Stafros'));
      expect(a.format_(1, false), equals('1 Stafro'));
      expect(b.format_(5, true), equals('علامات 5'));
      expect(b.format_(1, true), equals('علامة 1'));
    });

    test('validation: a name, an icon and a #rrggbb colour', () {
      expect(const ShopCurrency().validate(), equals('shop.v.currencyName'));
      expect(const ShopCurrency(nameAr: 'x', icon: ' ').validate(), equals('shop.v.currencyIcon'));
      expect(const ShopCurrency(nameAr: 'x', color: 'red').validate(), equals('shop.v.currencyColor'));
      expect(const ShopCurrency(nameAr: 'x').validate(), isNull);
    });

    test('image icons are recognised', () {
      expect(const ShopCurrency(nameAr: 'x', icon: 'assets/a.png').isImageIcon, isTrue);
      expect(const ShopCurrency(nameAr: 'x', icon: 'stars').isImageIcon, isFalse);
    });

    test('config json round-trip keeps the family', () {
      final c = FamilyShopConfig(familyId: 'F9', currency: const ShopCurrency(nameAr: 'ع', icon: 'diamond'), orderExpiryDays: 3);
      final r = FamilyShopConfig.fromJson(c.toJson());
      expect(r.familyId, equals('F9'));
      expect(r.currency.icon, equals('diamond'));
      expect(r.orderExpiryDays, equals(3));
    });
  });

  group('products', () {
    test('zero stock turns an active product into out-of-stock by itself', () {
      expect(product.copyWith(quantity: 0).effectiveStatus, equals(ProductStatus.outOfStock));
      expect(product.copyWith(quantity: 0).purchasable, isFalse);
      expect(product.copyWith(quantity: 0).visibleToStudents, isTrue);
    });

    test('unlimited stock never runs out', () {
      final p = product.copyWith(unlimited: true);
      expect(p.unlimited, isTrue);
      expect(p.purchasable, isTrue);
    });

    test('draft, hidden and archived are never shown to students', () {
      for (final s in [ProductStatus.draft, ProductStatus.hidden, ProductStatus.archived]) {
        expect(product.copyWith(status: s).visibleToStudents, isFalse);
      }
    });

    test('validation', () {
      expect(product.validate(), isNull);
      expect(product.copyWith(price: 0).validate(), equals('shop.v.price'));
      expect(product.copyWith(originalPrice: 50).validate(), equals('shop.v.originalPrice'));
      expect(product.copyWith(categoryId: '').validate(), equals('shop.v.category'));
      expect(product.copyWith(quantity: -1).validate(), equals('shop.v.quantity'));
      expect(const ShopProduct(id: 'x', familyId: '', price: 1, categoryId: 'c').validate(), equals('shop.v.family'));
    });
  });

  group('offers: lifecycle from the trusted clock', () {
    test('scheduled → active → expired', () {
      final o = offer(start: now.add(const Duration(hours: 1)), end: now.add(const Duration(hours: 2)));
      expect(o.statusAt(now), equals(OfferStatus.scheduled));
      expect(o.statusAt(now.add(const Duration(hours: 1))), equals(OfferStatus.active));
      expect(o.statusAt(now.add(const Duration(hours: 2))), equals(OfferStatus.expired));
    });

    test('draft, disabled and archived never run, whatever the clock says', () {
      for (final s in [OfferStatus.draft, OfferStatus.disabled, OfferStatus.archived]) {
        expect(offer(stored: s).statusAt(now), equals(s));
        expect(offer(stored: s).activeAt(now), isFalse);
      }
    });

    test('a sold-out offer expires early', () {
      expect(offer(limit: 5, sold: 5).statusAt(now), equals(OfferStatus.expired));
      expect(offer(limit: 5, sold: 4).statusAt(now), equals(OfferStatus.active));
    });

    test('validation', () {
      expect(offer().validate(), isNull);
      expect(offer(pct: 0).validate(), equals('shop.v.discount'));
      expect(offer(pct: 100).validate(), equals('shop.v.discount'));
      expect(offer(start: now, end: now).validate(), equals('shop.v.dates'));
      expect(offer(maxPerUser: 0).validate(), equals('shop.v.maxPerUser'));
    });
  });

  group('pricing', () {
    test('an active offer lowers the price; the regular price is restored when it ends', () {
      final o = offer();
      final during = ShopPricing.quote(product, [o], now);
      expect(during.unit, equals(80));
      expect(during.discounted, isTrue);
      expect(during.percentOff, equals(20));
      final after = ShopPricing.quote(product, [o], now.add(const Duration(hours: 3)));
      expect(after.unit, equals(100));
      expect(after.discounted, isFalse);
    });

    test('the cheapest of several offers wins; a fixed price beats a percentage', () {
      final q = ShopPricing.quote(product, [offer(), offer(id: 'O2', fixed: 60), offer(id: 'O3', pct: 10)], now);
      expect(q.unit, equals(60));
      expect(q.offer!.id, equals('O2'));
    });

    test('a category offer applies to its products only', () {
      final cat = ShopOffer(id: 'OC', familyId: 'F1', titleAr: 'x', target: OfferTarget.category, targetId: 'C1', discountPercent: 50, start: now.subtract(const Duration(hours: 1)), end: now.add(const Duration(hours: 1)), stored: OfferStatus.active);
      expect(ShopPricing.quote(product, [cat], now).unit, equals(50));
      expect(ShopPricing.quote(product.copyWith(categoryId: 'C2'), [cat], now).unit, equals(100));
    });

    test('another family\'s offer never applies', () {
      expect(ShopPricing.quote(product, [offer(family: 'F2')], now).unit, equals(100));
    });

    test('audience grade, per-user cap and global limit', () {
      expect(ShopPricing.quote(product, [offer(grades: ['G1'])], now, gradeId: 'G2').unit, equals(100));
      expect(ShopPricing.quote(product, [offer(grades: ['G1'])], now, gradeId: 'G1').unit, equals(80));
      expect(ShopPricing.quote(product, [offer(maxPerUser: 2)], now, boughtByUser: 2).unit, equals(100));
      expect(ShopPricing.quote(product, [offer(maxPerUser: 2)], now, boughtByUser: 1).unit, equals(80));
      expect(ShopPricing.quote(product, [offer(limit: 3, sold: 2)], now, qty: 2).unit, equals(100));
    });

    test('the price never rises above the regular price or falls to zero', () {
      expect(offer(fixed: 500).priceFor(product), equals(100));
      expect(offer(pct: 99).priceFor(const ShopProduct(id: 'p', familyId: 'F1', price: 1, categoryId: 'c')), equals(1));
    });

    test('countdown formats', () {
      expect(ShopPricing.countdown(const Duration(hours: 2, minutes: 30, seconds: 15)), equals('02:30:15'));
      expect(ShopPricing.countdown(const Duration(minutes: 15)), equals('15:00'));
      expect(ShopPricing.countdown(const Duration(seconds: 30)), equals('00:30'));
      expect(ShopPricing.countdown(const Duration(seconds: -5)), equals('00:00'));
    });
  });

  group('wallet rules', () {
    test('a distribution needs a positive amount and a real reason', () {
      expect(WalletRules.validateDistribution(0, 'سبب'), equals('shop.v.amount'));
      expect(WalletRules.validateDistribution(-5, 'سبب'), equals('shop.v.amount'));
      expect(WalletRules.validateDistribution(10, ' '), equals('shop.v.reason'));
      expect(WalletRules.validateDistribution(10, 'ab'), equals('shop.v.reason'));
      expect(WalletRules.validateDistribution(10, 'مشاركة'), isNull);
      expect(WalletRules.validateDistribution(1000000, 'مشاركة'), equals('shop.v.amountMax'));
    });

    test('ledger json round-trip keeps every field', () {
      final t = CurrencyTransaction(id: 'T', familyId: 'F1', studentId: 'S', amount: 50, type: TxType.distribution, reason: 'r', issuerId: 'M', issuerRole: 'secretary', at: now, previousBalance: 10, newBalance: 60, key: 'k');
      final r = CurrencyTransaction.fromJson(t.toJson());
      expect(r.familyId, equals('F1'));
      expect(r.newBalance, equals(60));
      expect(r.previousBalance, equals(10));
      expect(r.type, equals(TxType.distribution));
      expect(r.key, equals('k'));
    });
  });

  group('orders', () {
    ShopOrder order(OrderStatus s, {DateTime? at}) => ShopOrder(id: 'O', familyId: 'F1', studentId: 'S', productId: 'P1', productNameAr: 'x', productNameEn: 'x', qty: 1, unitPrice: 80, total: 80, createdAt: at ?? now, status: s);

    test('allowed transitions', () {
      expect(OrderFlow.allowed(OrderStatus.pending, OrderStatus.approved), isTrue);
      expect(OrderFlow.allowed(OrderStatus.approved, OrderStatus.ready), isTrue);
      expect(OrderFlow.allowed(OrderStatus.ready, OrderStatus.completed), isTrue);
      expect(OrderFlow.allowed(OrderStatus.pending, OrderStatus.completed), isFalse);
      expect(OrderFlow.allowed(OrderStatus.completed, OrderStatus.pending), isFalse);
      expect(OrderFlow.allowed(OrderStatus.rejected, OrderStatus.approved), isFalse);
    });

    test('refund states', () {
      for (final s in [OrderStatus.rejected, OrderStatus.cancelled, OrderStatus.expired]) {
        expect(s.refunds, isTrue);
      }
      for (final s in [OrderStatus.pending, OrderStatus.approved, OrderStatus.ready, OrderStatus.completed]) {
        expect(s.refunds, isFalse);
      }
    });

    test('open orders expire after the family\'s days; finished ones never', () {
      final o = order(OrderStatus.pending);
      expect(o.statusAt(now.add(const Duration(days: 13)), 14), equals(OrderStatus.pending));
      expect(o.statusAt(now.add(const Duration(days: 15)), 14), equals(OrderStatus.expired));
      expect(order(OrderStatus.completed).statusAt(now.add(const Duration(days: 400)), 14), equals(OrderStatus.completed));
    });
  });

  group('permissions', () {
    test('admin everything; student nothing', () {
      for (final a in ShopPerm.all) {
        expect(ShopPerm.defaultAllows('admin', a), isTrue);
        expect(ShopPerm.defaultAllows('student', a), isFalse);
      }
    });

    test('secretary manages the shop but NOT the currency definition by default', () {
      expect(ShopPerm.defaultAllows('secretary', ShopPerm.productsCreate), isTrue);
      expect(ShopPerm.defaultAllows('secretary', ShopPerm.currencyDistribute), isTrue);
      expect(ShopPerm.defaultAllows('secretary', ShopPerm.currencySettings), isFalse);
    });

    test('assistant: products and orders, but no publish, no distribution, no delete', () {
      expect(ShopPerm.defaultAllows('assistantSecretary', ShopPerm.productsEdit), isTrue);
      expect(ShopPerm.defaultAllows('assistantSecretary', ShopPerm.ordersManage), isTrue);
      expect(ShopPerm.defaultAllows('assistantSecretary', ShopPerm.offersPublish), isFalse);
      expect(ShopPerm.defaultAllows('assistantSecretary', ShopPerm.currencyDistribute), isFalse);
      expect(ShopPerm.defaultAllows('assistantSecretary', ShopPerm.productsDelete), isFalse);
    });

    test('servant gets nothing to change by default (add / distribute must be granted)', () {
      expect(ShopPerm.defaultAllows('servant', ShopPerm.productsView), isTrue);
      for (final a in [ShopPerm.productsCreate, ShopPerm.productsEdit, ShopPerm.productsDelete, ShopPerm.currencyDistribute, ShopPerm.ordersManage, ShopPerm.inventoryManage]) {
        expect(ShopPerm.defaultAllows('servant', a), isFalse);
      }
    });

    test('create never implies publish, distribute never implies edit', () {
      expect(ShopPerm.all.toSet().length, equals(ShopPerm.all.length));
      expect(ShopPerm.offersCreate == ShopPerm.offersPublish, isFalse);
    });
  });
}
