import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/rewards/domain/entities/reward.dart';

abstract interface class PointsRepository {
  Future<Result<int>> getBalance(String studentId);
}

abstract interface class RewardsRepository {
  /// What students see: enabled, not archived.
  Future<Result<List<Reward>>> getRewards();

  /// Every item including hidden and archived ones (needs `store.view`).
  Future<Result<List<Reward>>> allRewards(AppUser actor);

  Future<Result<List<ShopCategory>>> getCategories();

  /// Needs `store.create` (new item) or `store.edit`, re-checked here.
  Future<Result<void>> saveReward(AppUser actor, Reward reward);

  Future<Result<void>> deleteReward(AppUser actor, String rewardId);

  Future<Result<void>> saveCategory(AppUser actor, ShopCategory category);

  /// Refused while a reward still uses the category.
  Future<Result<void>> deleteCategory(AppUser actor, String categoryId);

  /// Spends Stavro. The reward is handed over by a servant at the meeting.
  Future<Result<RedeemReceipt>> redeem({
    required String studentId,
    required String rewardId,
  });
}
