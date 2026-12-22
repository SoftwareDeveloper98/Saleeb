import 'package:equatable/equatable.dart';

/// Base type for every *expected* error that can cross the domain boundary.
///
/// Failures carry no user-facing text: the presentation layer maps them to
/// messages, which keeps the domain independent from the UI.
abstract class Failure extends Equatable {
  const Failure();

  @override
  List<Object?> get props => const [];
}

/// Something unexpected happened (platform error, I/O error, ...).
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([this.cause]);

  final Object? cause;

  @override
  List<Object?> get props => [cause];
}

/// The network is unreachable or timed out (used by the future Dio layer).
final class NetworkFailure extends Failure {
  const NetworkFailure([this.message]);

  final String? message;

  @override
  List<Object?> get props => [message];
}

/// The server rejected the session (HTTP 401/403 in the future API).
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure();
}

/// The server explicitly denied an interaction because it is disabled by
/// family policy. This remains an authorization failure; it is only surfaced
/// with a more helpful localized explanation.
final class InteractionDisabledFailure extends Failure {
  const InteractionDisabledFailure();
}

/// A requested resource does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure([this.what]);

  final String? what;

  @override
  List<Object?> get props => [what];
}

/// User input failed validation (message is shown as is).
final class ValidationFailure extends Failure {
  const ValidationFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// A bundled content pack (Bible text, Agpeya text) has not been imported.
/// The UI explains how to add it; nothing is ever invented.
final class ContentMissingFailure extends Failure {
  const ContentMissingFailure(this.what);

  final String what;

  @override
  List<Object?> get props => [what];
}
