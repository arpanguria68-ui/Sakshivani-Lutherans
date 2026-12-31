import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/data/local/local_storage_service.dart';
import 'package:sakshi_vani/services/ad_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AdService once-per-day interstitial cap', () {
    test('allows one interstitial on a fresh day and blocks repeats same day', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalStorageService storage = LocalStorageService();
      DateTime now = DateTime(2026, 12, 27, 10, 0);
      final AdService service = AdService(storage, clock: () => now);

      expect(await service.canShowInterstitialToday(), isTrue);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('ads.last_interstitial_iso', '2026-12-27');
      expect(await service.canShowInterstitialToday(prefs: prefs), isFalse);

      // Next day opens a fresh window
      now = DateTime(2026, 12, 28, 10, 0);
      expect(await service.canShowInterstitialToday(prefs: prefs), isTrue);
    });

    test('always blocks interstitial when user is ad-free supporter', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalStorageService storage = LocalStorageService();
      await storage.setAdFree(true);
      final AdService service = AdService(
        storage,
        clock: () => DateTime(2026, 12, 27, 10, 0),
      );

      expect(await service.shouldShowAds(), isFalse);
      expect(await service.canShowInterstitialToday(), isFalse);
    });
  });
}
