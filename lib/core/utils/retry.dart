import 'dart:async';
import 'dart:math' as math;

/// Retries a safe, idempotent async operation with exponential backoff and
/// jitter. Stops after [maxAttempts] and rethrows the final error.
Future<T> retryWithBackoff<T>(
  Future<T> Function() action, {
  int maxAttempts = 3,
  Duration baseDelay = const Duration(milliseconds: 250),
  Duration maxDelay = const Duration(seconds: 4),
  bool Function(Object error)? retryIf,
  math.Random? random,
}) async {
  assert(maxAttempts >= 1);
  final math.Random rng = random ?? math.Random();
  Object? lastError;
  StackTrace? lastStack;

  for (int attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      return await action();
    } catch (e, st) {
      lastError = e;
      lastStack = st;
      final bool canRetry = attempt < maxAttempts && (retryIf?.call(e) ?? true);
      if (!canRetry) {
        rethrow;
      }
      final int expMs = (baseDelay.inMilliseconds * math.pow(2, attempt - 1)).round();
      final int cappedMs = math.min(expMs, maxDelay.inMilliseconds);
      final int jitterMs = rng.nextInt(math.max(1, cappedMs ~/ 2));
      await Future<void>.delayed(Duration(milliseconds: cappedMs + jitterMs));
    }
  }

  Error.throwWithStackTrace(lastError!, lastStack!);
}
