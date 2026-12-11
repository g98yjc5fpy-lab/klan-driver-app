import 'dart:math';

import '../error/failure.dart';

class RetryPolicy {
  const RetryPolicy({
    this.maxAttempts = 3,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 8),
    this.maxRetryAfter = const Duration(seconds: 20),
    this.retryOnNetworkFailure = true,
  });

  static const none = RetryPolicy(maxAttempts: 1);

  static const serverRespondedOnly = RetryPolicy(retryOnNetworkFailure: false);

  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;
  final Duration maxRetryAfter;
  final bool retryOnNetworkFailure;

  bool allowsRetryAfter(Failure failure, int attempt) {
    if (attempt >= maxAttempts) return false;
    return switch (failure) {
      ServiceUnavailable() => true,
      RateLimited(:final retryAfter) => retryAfter <= maxRetryAfter,
      NoConnection() || RequestTimedOut() => retryOnNetworkFailure,
      _ => false,
    };
  }

  Duration delayFor(Failure failure, int attempt, Random random) {
    if (failure case RateLimited(:final retryAfter)) {
      return retryAfter;
    }
    final exponential = baseDelay.inMilliseconds * pow(2, attempt - 1).toInt();
    final capped = min(exponential, maxDelay.inMilliseconds);
    final half = capped ~/ 2;
    return Duration(milliseconds: half + random.nextInt(half + 1));
  }
}
