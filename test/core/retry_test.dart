import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/core/utils/retry.dart';

void main() {
  test('retryWithBackoff succeeds after transient failures', () async {
    int attempts = 0;
    final String value = await retryWithBackoff<String>(
      () async {
        attempts++;
        if (attempts < 3) throw StateError('transient');
        return 'ok';
      },
      maxAttempts: 3,
      baseDelay: const Duration(milliseconds: 1),
      maxDelay: const Duration(milliseconds: 5),
      random: math.Random(42),
    );
    expect(value, 'ok');
    expect(attempts, 3);
  });

  test('retryWithBackoff stops after maxAttempts and rethrows', () async {
    int attempts = 0;
    await expectLater(
      retryWithBackoff<void>(
        () async {
          attempts++;
          throw StateError('always-fails');
        },
        maxAttempts: 2,
        baseDelay: const Duration(milliseconds: 1),
        maxDelay: const Duration(milliseconds: 2),
      ),
      throwsA(isA<StateError>()),
    );
    expect(attempts, 2);
  });

  test('retryWithBackoff respects retryIf predicate', () async {
    int attempts = 0;
    await expectLater(
      retryWithBackoff<void>(
        () async {
          attempts++;
          throw ArgumentError('bad-input');
        },
        maxAttempts: 3,
        baseDelay: const Duration(milliseconds: 1),
        retryIf: (Object e) => e is! ArgumentError,
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(attempts, 1);
  });
}
