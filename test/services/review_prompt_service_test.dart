import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/services/review_prompt_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReviewPromptService 90-day cooldown', () {
    test('prompts on first win, blocks within 90 days, allows at day 90', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      DateTime now = DateTime(2026, 12, 27, 12, 0);
      int calls = 0;

      final ReviewPromptService service = ReviewPromptService(
        clock: () => now,
        isAvailable: () async => true,
        requestReview: () async => calls++,
      );

      expect(await service.maybeRequestReviewAfterWin(), isTrue);
      expect(calls, 1);

      // Day 30 and Day 89 stay inside cooldown
      now = now.add(const Duration(days: 30));
      expect(await service.maybeRequestReviewAfterWin(), isFalse);
      expect(calls, 1);

      now = now.add(const Duration(days: 59)); // total 89 days
      expect(await service.maybeRequestReviewAfterWin(), isFalse);
      expect(calls, 1);

      // Day 90 opens a new review window
      now = now.add(const Duration(days: 1));
      expect(await service.maybeRequestReviewAfterWin(), isTrue);
      expect(calls, 2);
    });

    test('does not record cooldown when store review API is unavailable', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final DateTime now = DateTime(2026, 12, 27, 12, 0);
      int calls = 0;

      final ReviewPromptService service = ReviewPromptService(
        clock: () => now,
        isAvailable: () async => false,
        requestReview: () async => calls++,
      );

      expect(await service.maybeRequestReviewAfterWin(), isFalse);
      expect(calls, 0);
      expect(await service.canPromptNow(), isTrue);
    });
  });
}
