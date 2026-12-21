import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/result/result.dart';

/// A single unit of business logic that completes once.
abstract interface class UseCase<Output, Params> {
  Future<Result<Output>> call(Params params);
}

/// A unit of business logic that exposes values over time.
abstract interface class StreamUseCase<Output, Params> {
  Stream<Output> call(Params params);
}

/// Used by use cases that need no input.
final class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => const [];
}
