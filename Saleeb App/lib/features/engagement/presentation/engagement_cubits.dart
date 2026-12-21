import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/engagement/domain/engagement_domain.dart';
import 'package:saleeb_app/features/rewards/domain/entities/reward.dart';

class EventsCubit extends AsyncCubit<List<EventItem>> {
  EventsCubit(this.repo);

  final EngagementRepository repo;

  @override
  Future<Result<List<EventItem>>> fetch() => repo.events();

  Future<Failure?> delete(String actorId, String id) => mutate(() => repo.deleteEvent(actorId, id));
}

class EventCubit extends AsyncCubit<EventItem> {
  EventCubit(this.repo, this.userId, this.id);

  final EngagementRepository repo;
  final String userId;
  final String id;

  @override
  Future<Result<EventItem>> fetch() => repo.event(id);

  Future<Failure?> toggle() => mutate(() => repo.toggleRsvp(userId, id));
}

class AchievementsCubit extends AsyncCubit<List<Achievement>> {
  AchievementsCubit(this.repo, this.userId);

  final EngagementRepository repo;
  final String userId;

  @override
  Future<Result<List<Achievement>>> fetch() => repo.achievements(userId);
}

class ChallengesCubit extends AsyncCubit<List<Challenge>> {
  ChallengesCubit(this.repo, this.userId);

  final EngagementRepository repo;
  final String userId;

  @override
  Future<Result<List<Challenge>>> fetch() => repo.challenges(userId);

  Future<Failure?> join(String id) => mutate(() => repo.joinChallenge(userId, id));

  Future<Failure?> complete(String id) => mutate(() => repo.completeChallenge(userId, id));
}

class SpinCubit extends AsyncCubit<SpinStatus> {
  SpinCubit(this.repo, this.userId);

  final EngagementRepository repo;
  final String userId;

  @override
  Future<Result<SpinStatus>> fetch() => repo.spinStatus(userId);
}

class OffersCubit extends AsyncCubit<List<Offer>> {
  OffersCubit(this.repo);

  final EngagementRepository repo;

  @override
  Future<Result<List<Offer>>> fetch() => repo.offers();
}

class ProductCubit extends AsyncCubit<Reward> {
  ProductCubit(this.repo, this.id);

  final EngagementRepository repo;
  final String id;

  @override
  Future<Result<Reward>> fetch() => repo.reward(id);
}

class RedemptionsCubit extends AsyncCubit<List<Redemption>> {
  RedemptionsCubit(this.repo, this.userId);

  final EngagementRepository repo;
  final String userId;

  @override
  Future<Result<List<Redemption>>> fetch() => repo.redemptions(userId);
}

class CouponCubit extends AsyncCubit<Redemption> {
  CouponCubit(this.repo, this.id);

  final EngagementRepository repo;
  final String id;

  @override
  Future<Result<Redemption>> fetch() => repo.redemption(id);
}
