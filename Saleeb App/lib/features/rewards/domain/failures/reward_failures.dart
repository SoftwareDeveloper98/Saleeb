import 'package:saleeb_app/core/error/failures.dart';

sealed class RewardFailure extends Failure {
  const RewardFailure();
}

final class InsufficientPointsFailure extends RewardFailure {
  const InsufficientPointsFailure();
}

final class OutOfStockFailure extends RewardFailure {
  const OutOfStockFailure();
}

final class RewardNotFoundFailure extends RewardFailure {
  const RewardNotFoundFailure();
}
