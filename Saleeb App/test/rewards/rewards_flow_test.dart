import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/rewards/data/remote_rewards_repository.dart';
import 'package:saleeb_app/features/rewards/domain/entities/reward.dart';

import '../helpers/test_harness.dart';

const _productGuid = '11111111-1111-4111-8111-111111111111';
const _categoryGuid = '22222222-2222-4222-8222-222222222222';
const _missingGuid = '33333333-3333-4333-8333-333333333333';

Map<String, Object?> _product(
  String id, {
  String status = 'active',
  String? nameAr = 'Pen',
  String? nameEn = 'Pen',
  int price = 100,
  int? originalPrice = 120,
  int? stock = 5,
  String? description = 'A pen',
  String? image = '/p.png',
  String? categoryId = _categoryGuid,
  Object? rowVersion = 'v1',
}) => {
  'id': id,
  'nameAr': nameAr,
  'nameEn': nameEn,
  'description': description,
  'image': image,
  'price': price,
  'originalPrice': originalPrice,
  'stock': stock,
  'status': status,
  'categoryId': categoryId,
  'rowVersion': rowVersion,
};

void main() {
  late FakeApi fake;

  setUp(() => fake = FakeApi());

  test('all calls need a family and return NotFound without HTTP when absent', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => null);

    expect((await repo.getBalance('s1')).failureOrNull, const NotFoundFailure('family'));
    expect((await repo.getRewards()).failureOrNull, const NotFoundFailure('family'));
    expect((await repo.allRewards(adminUser)).failureOrNull, const NotFoundFailure('family'));
    expect((await repo.getCategories()).failureOrNull, const NotFoundFailure('family'));
    expect((await repo.saveReward(adminUser, const Reward(id: 'r1', title: 'T', price: 1, category: '', image: '', stock: 1))).failureOrNull, const NotFoundFailure('family'));
    expect((await repo.deleteReward(adminUser, 'r1')).failureOrNull, const NotFoundFailure('family'));
    expect((await repo.saveCategory(adminUser, const ShopCategory(id: 'c1', name: 'C'))).failureOrNull, const NotFoundFailure('family'));
    expect((await repo.deleteCategory(adminUser, 'c1')).failureOrNull, const NotFoundFailure('family'));
    expect((await repo.redeem(studentId: 's1', rewardId: 'r1')).failureOrNull, const NotFoundFailure('family'));
    expect(fake.requests, isEmpty);
  });

  test('balance and categories map server rows', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.json('GET', 'families/fam-1/shop/me/wallet', {'balance': 250});
    fake.json('GET', 'families/fam-1/shop/categories', [
      {'id': _categoryGuid, 'nameAr': 'Books', 'nameEn': 'Books'},
      {'id': 'c2', 'nameAr': null, 'nameEn': 'Gifts'},
      {'id': 'c3'},
    ]);

    expect((await repo.getBalance('s1')).valueOrNull, 250);
    final cats = (await repo.getCategories()).valueOrNull!;
    expect(cats.map((c) => c.id), [_categoryGuid, 'c2', 'c3']);
    expect(cats.map((c) => c.name), ['Books', 'Gifts', '']);
  });

  test('getRewards pages through products and only returns visible items', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.json('GET', 'families/fam-1/shop/products', {
      'items': [
        _product('r1'),
        _product('r2', status: 'hidden'),
        _product('r3', status: 'archived'),
      ],
      'hasNext': true,
    });
    fake.json('GET', 'families/fam-1/shop/products', {
      'items': [_product('r4', status: 'active', nameAr: null, nameEn: 'Book', description: null, originalPrice: null, stock: null)],
      'hasNext': false,
    });

    final rewards = (await repo.getRewards()).valueOrNull!;
    expect(rewards.map((r) => r.id), ['r1', 'r4']);
    final first = rewards.first;
    expect(first.title, 'Pen');
    expect(first.subtitle, 'A pen');
    expect(first.price, 100);
    expect(first.oldPrice, 120);
    expect(first.image, '/p.png');
    expect(first.stock, 5);
    expect(first.enabled, isTrue);
    expect(first.archived, isFalse);
    final hidden = rewards.last;
    expect(hidden.title, 'Book');
    expect(hidden.subtitle, '');
    expect(hidden.oldPrice, isNull);
    expect(hidden.stock, 0);
    expect(fake.sent('GET', 'families/fam-1/shop/products').map((r) => r.queryParameters['page']), [1, 2]);
  });

  test('allRewards includes hidden and archived items', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.json('GET', 'families/fam-1/shop/products', {
      'items': [_product('r1', status: 'hidden'), _product('r2', status: 'archived')],
      'hasNext': false,
    });
    final all = (await repo.allRewards(adminUser)).valueOrNull!;
    expect(all.map((r) => r.id), ['r1', 'r2']);
    expect(all.first.enabled, isFalse);
    expect(all.first.archived, isFalse);
    expect(all.last.enabled, isFalse);
    expect(all.last.archived, isTrue);
  });

  test('saveReward creates a new product with mapped status and category', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.noContent('POST', 'families/fam-1/shop/products');

    final r = await repo.saveReward(
      adminUser,
      const Reward(
        id: 'new-reward',
        title: 'Book',
        subtitle: 'Useful',
        price: 80,
        category: _categoryGuid,
        image: '/b.png',
        stock: 4,
        enabled: true,
      ),
    );
    expect(r.isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/products')), {
      'nameAr': 'Book',
      'nameEn': 'Book',
      'description': 'Useful',
      'image': '/b.png',
      'price': 80,
      'stock': 4,
      'categoryId': _categoryGuid,
      'status': 'active',
    });
    expect(fake.sent('GET', 'families/fam-1/shop/products'), isEmpty);
  });

  test('saveReward sends null optional fields and non-guid category becomes null', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.noContent('POST', 'families/fam-1/shop/products');
    fake.noContent('POST', 'families/fam-1/shop/products');
    fake.noContent('POST', 'families/fam-1/shop/products');

    await repo.saveReward(adminUser, const Reward(id: 'x', title: 'Hidden', subtitle: '', price: 1, category: 'bad', image: '', stock: 0, enabled: false));
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/products')), {
      'nameAr': 'Hidden',
      'nameEn': 'Hidden',
      'description': null,
      'image': null,
      'price': 1,
      'stock': 0,
      'categoryId': null,
      'status': 'hidden',
    });

    await repo.saveReward(adminUser, const Reward(id: 'x', title: 'Archived', price: 1, category: '', image: '', stock: 0, enabled: true, archived: true));
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/products'))['status'], 'archived');
  });

  test('saveReward updates an existing product with its rowVersion', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.json('GET', 'families/fam-1/shop/products', {
      'items': [_product(_productGuid), _product('other')],
      'hasNext': false,
    });
    fake.noContent('PUT', 'families/fam-1/shop/products/$_productGuid');

    final r = await repo.saveReward(
      adminUser,
      const Reward(id: _productGuid, title: 'Updated', price: 55, category: _categoryGuid, image: '', stock: 2),
    );
    expect(r.isOk, isTrue);
    final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/products/$_productGuid'));
    expect(body['nameAr'], 'Updated');
    expect(body['price'], 55);
    expect(body['rowVersion'], 'v1');
  });

  test('saveReward with a guid not present in products creates a new item', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.json('GET', 'families/fam-1/shop/products', {'items': [], 'hasNext': false});
    fake.noContent('POST', 'families/fam-1/shop/products');

    expect((await repo.saveReward(adminUser, const Reward(id: _missingGuid, title: 'New', price: 2, category: '', image: '', stock: 1))).isOk, isTrue);
    expect(fake.last('POST', 'families/fam-1/shop/products').path, 'families/fam-1/shop/products');
  });

  test('deleteReward, saveCategory, deleteCategory and redeem call shop endpoints', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.noContent('DELETE', 'families/fam-1/shop/products/r1');
    fake.noContent('PUT', 'families/fam-1/shop/categories/$_categoryGuid');
    fake.noContent('POST', 'families/fam-1/shop/categories');
    fake.noContent('DELETE', 'families/fam-1/shop/categories/$_categoryGuid');

    expect((await repo.deleteReward(adminUser, 'r1')).isOk, isTrue);
    expect(fake.sent('DELETE', 'families/fam-1/shop/products/r1'), hasLength(1));

    expect((await repo.saveCategory(adminUser, const ShopCategory(id: _categoryGuid, name: 'Books'))).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/shop/categories/$_categoryGuid')), {'nameAr': 'Books', 'nameEn': 'Books'});

    expect((await repo.saveCategory(adminUser, const ShopCategory(id: 'new', name: 'Gifts'))).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/shop/categories')), {'nameAr': 'Gifts', 'nameEn': 'Gifts'});

    expect((await repo.deleteCategory(adminUser, _categoryGuid)).isOk, isTrue);
    expect(fake.sent('DELETE', 'families/fam-1/shop/categories/$_categoryGuid'), hasLength(1));
  });

  test('redeem posts an idempotent order and returns the reward and new balance', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.json('POST', 'families/fam-1/shop/me/orders', {'newBalance': 40, 'id': 'o1'});
    fake.json('GET', 'families/fam-1/shop/products', {
      'items': [_product('r1', stock: 4)],
      'hasNext': false,
    });

    final receipt = (await repo.redeem(studentId: 's1', rewardId: 'r1')).valueOrNull!;
    expect(receipt.newBalance, 40);
    expect(receipt.reward.id, 'r1');
    expect(receipt.reward.stock, 4);
    final req = fake.last('POST', 'families/fam-1/shop/me/orders');
    expect(FakeApi.bodyOf(req), {'productId': 'r1', 'qty': 1});
    expect(req.headers['Idempotency-Key'], startsWith('legacy-'));
    expect(fake.last('GET', 'families/fam-1/shop/products').queryParameters, {'pageSize': 100});
  });

  test('errors map API problems to failures', () async {
    final repo = RemoteRewardsRepository(testDio(fake), () => 'fam-1');
    fake.problem('GET', 'families/fam-1/shop/me/wallet', 403, 'forbidden');
    expect((await repo.getBalance('s1')).failureOrNull, isA<UnauthorizedFailure>());

    fake.routes.clear();
    fake.problem('GET', 'families/fam-1/shop/products', 404, 'not_found');
    expect((await repo.getRewards()).failureOrNull, isA<NotFoundFailure>());

    fake.routes.clear();
    fake.problem('POST', 'families/fam-1/shop/products', 400, 'validation_failed', errors: {
      'nameAr': ['Required'],
    });
    expect(
      (await repo.saveReward(adminUser, const Reward(id: 'x', title: '', price: 1, category: '', image: '', stock: 0))).failureOrNull,
      const ValidationFailure('Required'),
    );
  });
}
