import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/retry_policy.dart';

class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final double value;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}

void main() {
  group('RetryPolicy', () {
    test('defaults retry only safe methods and transient statuses', () {
      const policy = RetryPolicy();
      expect(policy.enabled, isTrue);
      expect(policy.maxAttempts, 3);
      expect(policy.retryableMethods, {'GET', 'HEAD', 'OPTIONS'});
      expect(policy.retryableStatusCodes, {408, 429, 502, 503, 504});
      expect(policy.retryableStatusCodes.contains(500), isFalse);
      expect(policy.retryableStatusCodes.contains(401), isFalse);
      expect(policy.retryableStatusCodes.contains(400), isFalse);
    });

    test('none disables retries', () {
      const policy = RetryPolicy.none;
      expect(policy.enabled, isFalse);
      expect(policy.maxAttempts, 1);
    });

    test('exponential backoff is capped at maxDelay', () {
      const policy = RetryPolicy(
        baseDelay: Duration(milliseconds: 100),
        maxDelay: Duration(milliseconds: 500),
        jitter: 0,
      );
      expect(policy.delayFor(0), Duration.zero);
      expect(policy.delayFor(1), const Duration(milliseconds: 100));
      expect(policy.delayFor(2), const Duration(milliseconds: 200));
      expect(policy.delayFor(3), const Duration(milliseconds: 400));
      expect(policy.delayFor(4), const Duration(milliseconds: 500));
      expect(policy.delayFor(10), const Duration(milliseconds: 500));
    });

    test('jitter stays within the configured band', () {
      const policy = RetryPolicy(
        baseDelay: Duration(milliseconds: 100),
        maxDelay: Duration(seconds: 1),
        jitter: 0.2,
      );
      expect(
        policy.delayFor(1, random: _FixedRandom(0)),
        const Duration(milliseconds: 80),
      );
      expect(
        policy.delayFor(1, random: _FixedRandom(0.5)),
        const Duration(milliseconds: 100),
      );
      expect(
        policy.delayFor(1, random: _FixedRandom(1)),
        const Duration(milliseconds: 120),
      );
    });

    test('Retry-After wins over exponential backoff and is capped', () {
      const policy = RetryPolicy(
        baseDelay: Duration(milliseconds: 100),
        maxDelay: Duration(seconds: 4),
        jitter: 0,
      );
      expect(
        policy.delayFor(1, retryAfterSeconds: 2),
        const Duration(seconds: 2),
      );
      expect(policy.delayFor(1, retryAfterSeconds: 0), Duration.zero);
      expect(
        policy.delayFor(1, retryAfterSeconds: 30),
        const Duration(seconds: 4),
      );
      expect(
        policy.delayFor(1, retryAfterSeconds: -1, random: _FixedRandom(0.5)),
        const Duration(milliseconds: 100),
      );
    });
  });
}
