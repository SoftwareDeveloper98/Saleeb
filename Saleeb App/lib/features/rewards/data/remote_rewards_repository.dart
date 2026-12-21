import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/rewards/domain/entities/reward.dart';
import 'package:saleeb_app/features/rewards/domain/repositories/rewards_repository.dart';

/// Legacy points/rewards interfaces on top of the shop API
/// (`families/{f}/shop/*`). The current shop UI uses `ShopRepository`
/// (`RemoteShopRepository`); this keeps the older read paths on the same
/// server data. Reward and category writes go to the same shop endpoints the
/// shop admin repository uses.
class RemoteRewardsRepository implements PointsRepository, RewardsRepository {
  RemoteRewardsRepository(this._dio, this._familyId);

  final Dio _dio;
  final String? Function() _familyId;

  String? get _base => _familyId() == null ? null : 'families/${_familyId()}/shop';

  Future<Result<T>> _run<T>(Future<T> Function(String base) body) async {
    final base = _base;
    if (base == null) return const Result.err(NotFoundFailure('family'));
    try {
      return Result.ok(await body(base));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  Future<List<Map<String, dynamic>>> _pages(String path) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 50; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List? ?? const [])) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  static Reward _reward(Map<String, dynamic> m) => Reward(
    id: '${m['id']}',
    title: '${m['nameAr'] ?? m['nameEn'] ?? ''}',
    subtitle: '${m['description'] ?? ''}',
    price: (m['price'] as num).toInt(),
    oldPrice: (m['originalPrice'] as num?)?.toInt(),
    category: '${m['categoryId'] ?? ''}',
    image: '${m['image'] ?? ''}',
    stock: (m['stock'] as num?)?.toInt() ?? 0,
    enabled: m['status'] == 'active',
    archived: m['status'] == 'archived',
  );

  @override
  Future<Result<int>> getBalance(String studentId) => _run((b) async => ((await _dio.get<Map<String, dynamic>>('$b/me/wallet')).data!['balance'] as num).toInt());

  @override
  Future<Result<List<Reward>>> getRewards() => _run((b) async => [for (final m in await _pages('$b/products')) _reward(m)].where((r) => r.visibleToStudents).toList());

  @override
  Future<Result<List<Reward>>> allRewards(AppUser actor) => _run((b) async => [for (final m in await _pages('$b/products')) _reward(m)]);

  @override
  Future<Result<List<ShopCategory>>> getCategories() => _run((b) async {
    final res = await _dio.get<List<dynamic>>('$b/categories');
    return [for (final c in res.data!.cast<Map>()) ShopCategory(id: '${c['id']}', name: '${c['nameAr'] ?? c['nameEn'] ?? ''}')];
  });

  static bool _isGuid(String v) => RegExp(r'^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$').hasMatch(v);

  @override
  Future<Result<void>> saveReward(AppUser actor, Reward reward) => _run((b) async {
    final body = {
      'nameAr': reward.title,
      'nameEn': reward.title,
      'description': reward.subtitle.isEmpty ? null : reward.subtitle,
      'image': reward.image.isEmpty ? null : reward.image,
      'price': reward.price,
      'stock': reward.stock,
      'categoryId': _isGuid(reward.category) ? reward.category : null,
      'status': reward.archived ? 'archived' : (reward.enabled ? 'active' : 'hidden'),
    };
    final existing = _isGuid(reward.id) ? (await _pages('$b/products')).where((m) => '${m['id']}' == reward.id).firstOrNull : null;
    if (existing == null) {
      await _dio.post<void>('$b/products', data: body);
    } else {
      await _dio.put<void>('$b/products/${reward.id}', data: {...body, 'rowVersion': existing['rowVersion']});
    }
  });

  @override
  Future<Result<void>> deleteReward(AppUser actor, String rewardId) => _run((b) async {
    await _dio.delete<void>('$b/products/$rewardId');
  });

  @override
  Future<Result<void>> saveCategory(AppUser actor, ShopCategory category) => _run((b) async {
    final body = {'nameAr': category.name, 'nameEn': category.name};
    if (_isGuid(category.id)) {
      await _dio.put<void>('$b/categories/${category.id}', data: body);
    } else {
      await _dio.post<void>('$b/categories', data: body);
    }
  });

  @override
  Future<Result<void>> deleteCategory(AppUser actor, String categoryId) => _run((b) async {
    await _dio.delete<void>('$b/categories/$categoryId');
  });

  @override
  Future<Result<RedeemReceipt>> redeem({required String studentId, required String rewardId}) => _run((b) async {
    final key = 'legacy-${DateTime.now().microsecondsSinceEpoch}';
    final d = (await _dio.post<Map<String, dynamic>>('$b/me/orders', data: {'productId': rewardId, 'qty': 1}, options: Options(headers: {'Idempotency-Key': key}))).data!;
    final product = (await _dio.get<Map<String, dynamic>>('$b/products', queryParameters: {'pageSize': 100})).data!;
    final match = (product['items'] as List).cast<Map>().firstWhere((p) => '${p['id']}' == rewardId);
    return RedeemReceipt(reward: _reward(match.cast<String, dynamic>()), newBalance: (d['newBalance'] as num).toInt());
  });
}
