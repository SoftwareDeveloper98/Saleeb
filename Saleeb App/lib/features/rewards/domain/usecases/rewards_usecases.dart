import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/rewards/domain/entities/reward.dart';
import 'package:saleeb_app/features/rewards/domain/repositories/rewards_repository.dart';

class GetPointsBalance {
  const GetPointsBalance(this._repo);

  final PointsRepository _repo;

  Future<Result<int>> call(String studentId) => _repo.getBalance(studentId);
}

class GetRewards {
  const GetRewards(this._repo);

  final RewardsRepository _repo;

  Future<Result<List<Reward>>> call() => _repo.getRewards();
}

class RedeemReward {
  const RedeemReward(this._repo);

  final RewardsRepository _repo;

  Future<Result<RedeemReceipt>> call({
    required String studentId,
    required String rewardId,
  }) => _repo.redeem(studentId: studentId, rewardId: rewardId);
}

class GetShopCategories {
  const GetShopCategories(this._repo);

  final RewardsRepository _repo;

  Future<Result<List<ShopCategory>>> call() => _repo.getCategories();
}
