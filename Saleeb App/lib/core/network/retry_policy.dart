import 'dart:math';

/// Retry/backoff settings for transient, idempotent API failures.
///
/// Only methods in [retryableMethods] (safe reads by default) are retried, so
/// a timed-out POST (login, password change, attendance scan) is never
/// replayed. [RetryPolicy.none] disables retries.
class RetryPolicy {
  const RetryPolicy({
    this.maxAttempts = 3,
    this.baseDelay = const Duration(milliseconds: 250),
    this.maxDelay = const Duration(seconds: 4),
    this.jitter = 0.2,
    this.retryableMethods = const {'GET', 'HEAD', 'OPTIONS'},
    this.retryableStatusCodes = const {408, 429, 502, 503, 504},
  }) : assert(maxAttempts >= 1),
       assert(jitter >= 0 && jitter <= 1);

  static const none = RetryPolicy(maxAttempts: 1);

  /// Total attempts including the original request.
  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;

  /// Fraction (0..1) of the delay randomly added or removed to avoid
  /// synchronized retries across clients.
  final double jitter;

  final Set<String> retryableMethods;
  final Set<int> retryableStatusCodes;

  bool get enabled => maxAttempts > 1;

  /// Delay before retry number [retryNumber] (1-based).
  ///
  /// Exponential backoff capped at [maxDelay], with optional jitter. A server
  /// `Retry-After` (in seconds) takes precedence and is also capped at
  /// [maxDelay] so the UI never hangs on a huge server hint.
  Duration delayFor(
    int retryNumber, {
    int? retryAfterSeconds,
    Random? random,
  }) {
    if (retryAfterSeconds != null && retryAfterSeconds >= 0) {
      final ms = min(retryAfterSeconds * 1000, maxDelay.inMilliseconds);
      return Duration(milliseconds: ms);
    }
    if (retryNumber < 1) return Duration.zero;
    final baseMs = baseDelay.inMilliseconds * pow(2, retryNumber - 1);
    final cappedMs = min(baseMs, maxDelay.inMilliseconds).toDouble();
    if (jitter == 0 || cappedMs == 0) {
      return Duration(milliseconds: cappedMs.round());
    }
    final randomValue = (random ?? Random()).nextDouble();
    final factor = 1 - jitter + (2 * jitter * randomValue);
    final ms = min((cappedMs * factor).round(), maxDelay.inMilliseconds);
    return Duration(milliseconds: ms);
  }
}
