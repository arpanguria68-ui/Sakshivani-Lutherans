import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/app_database.dart';
import '../data/local/local_storage_service.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/bible_repository.dart';
import '../data/repositories/content_repository.dart';
import '../data/repositories/favorites_repository.dart';
import '../data/repositories/planner_repository.dart';
import '../data/repositories/progress_repository.dart';
import '../data/repositories/reflection_repository.dart';
import '../data/repositories/sync_queue_repository.dart';
import '../data/search/search_repository.dart';
import '../features/auth/controller/auth_controller.dart';
import '../features/auth/domain/auth_state.dart';
import '../features/home/controller/verse_background_controller.dart';
import '../features/home/domain/verse_background_settings.dart';
import '../features/onboarding/controller/onboarding_controller.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../services/church_courtesy_service.dart';
import '../services/notification_service.dart';
import '../services/purchase_service.dart';
import '../services/review_prompt_service.dart';
import '../services/bible_asset_service.dart';
import '../services/session_tracker_service.dart';
import '../services/tinyasr_stt_service.dart';
import '../services/sync_service.dart';
import '../services/tts_service.dart';
import '../services/weather_service.dart';
import '../features/reader/controller/reader_settings_controller.dart';
import 'app_runtime.dart';
import 'bootstrap/crashlytics_bootstrap.dart';
import 'bootstrap/firebase_bootstrap.dart';
import 'l10n/app_language_controller.dart';
import 'l10n/app_strings.dart';
import 'theme/theme_mode_controller.dart';

final Provider<LocalStorageService> localStorageServiceProvider =
    Provider<LocalStorageService>((ProviderRef<LocalStorageService> ref) {
  return LocalStorageService();
});

final StateNotifierProvider<ThemeModeController, ThemeMode> themeModeControllerProvider =
    StateNotifierProvider<ThemeModeController, ThemeMode>((ref) {
  return ThemeModeController(ref.read(localStorageServiceProvider));
});

final Provider<ThemeMode> themeModeProvider = Provider<ThemeMode>((ProviderRef<ThemeMode> ref) {
  return ref.watch(themeModeControllerProvider);
});

final StateNotifierProvider<AppLanguageController, AppLanguage> appLanguageControllerProvider =
    StateNotifierProvider<AppLanguageController, AppLanguage>((Ref ref) {
  return AppLanguageController(ref.read(localStorageServiceProvider));
});

final Provider<AppStrings> appStringsProvider = Provider<AppStrings>((Ref ref) {
  return AppStrings(ref.watch(appLanguageControllerProvider));
});

final StateNotifierProvider<VerseBackgroundController, VerseBackgroundSettings>
    verseBackgroundControllerProvider =
    StateNotifierProvider<VerseBackgroundController, VerseBackgroundSettings>((ref) {
  return VerseBackgroundController(ref.read(localStorageServiceProvider));
});

final StateNotifierProvider<OnboardingController, bool> onboardingControllerProvider =
    StateNotifierProvider<OnboardingController, bool>((ref) {
  return OnboardingController(ref.read(localStorageServiceProvider));
});

final Provider<AppDatabase> databaseProvider = Provider<AppDatabase>((ProviderRef<AppDatabase> ref) {
  return AppRuntime.database;
});

final Provider<SyncQueueRepository> syncQueueRepositoryProvider =
    Provider<SyncQueueRepository>((ProviderRef<SyncQueueRepository> ref) {
  return SyncQueueRepository(ref.read(databaseProvider));
});

final Provider<ContentRepository> contentRepositoryProvider =
    Provider<ContentRepository>((ProviderRef<ContentRepository> ref) {
  return ContentRepository(ref.read(databaseProvider));
});

final Provider<BibleAssetService> bibleAssetServiceProvider =
    Provider<BibleAssetService>((Ref ref) {
  return BibleAssetService();
});

final Provider<TinyAsrSttService> tinyAsrSttServiceProvider =
    Provider<TinyAsrSttService>((Ref ref) {
  return TinyAsrSttService();
});

final Provider<SessionTrackerService> sessionTrackerServiceProvider =
    Provider<SessionTrackerService>((Ref ref) {
  return SessionTrackerService();
});

final FutureProvider<void> bibleAssetReadyProvider = FutureProvider<void>((Ref ref) async {
  await ref.read(bibleAssetServiceProvider).ensureDownloaded();
});

final Provider<BibleRepository> bibleRepositoryProvider =
    Provider<BibleRepository>((Ref ref) {
  return BibleRepository(assetService: ref.read(bibleAssetServiceProvider));
});

final Provider<SearchRepository> searchRepositoryProvider =
    Provider<SearchRepository>((ProviderRef<SearchRepository> ref) {
  return SearchRepository(
    ref.read(contentRepositoryProvider),
    ref.read(bibleRepositoryProvider),
  );
});

final Provider<ProgressRepository> progressRepositoryProvider =
    Provider<ProgressRepository>((ProviderRef<ProgressRepository> ref) {
  return ProgressRepository(ref.read(databaseProvider), ref.read(syncQueueRepositoryProvider));
});

final Provider<PlannerRepository> plannerRepositoryProvider =
    Provider<PlannerRepository>((ProviderRef<PlannerRepository> ref) {
  return PlannerRepository(ref.read(databaseProvider));
});

final Provider<ReflectionRepository> reflectionRepositoryProvider =
    Provider<ReflectionRepository>((ProviderRef<ReflectionRepository> ref) {
  return ReflectionRepository(ref.read(databaseProvider), ref.read(syncQueueRepositoryProvider));
});

final Provider<FavoritesRepository> favoritesRepositoryProvider =
    Provider<FavoritesRepository>((ProviderRef<FavoritesRepository> ref) {
  return FavoritesRepository(ref.read(databaseProvider), ref.read(syncQueueRepositoryProvider));
});

final Provider<SyncService> syncServiceProvider = Provider<SyncService>((ProviderRef<SyncService> ref) {
  return SyncService(
    syncQueueRepository: ref.read(syncQueueRepositoryProvider),
    favoritesRepository: ref.read(favoritesRepositoryProvider),
    reflectionRepository: ref.read(reflectionRepositoryProvider),
    progressRepository: ref.read(progressRepositoryProvider),
    firebaseEnabled: AppRuntime.firebaseEnabled,
  );
});

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((ProviderRef<AuthRepository> ref) {
  return AuthRepository(
    localStorageService: ref.read(localStorageServiceProvider),
    firebaseEnabled: AppRuntime.firebaseEnabled,
  );
});

final StateNotifierProvider<AuthController, AuthState> authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(
    ref.read(authRepositoryProvider),
    ref.read(syncServiceProvider),
    ref.read(localStorageServiceProvider),
  );
});

final Provider<ChurchCourtesyService> churchCourtesyServiceProvider =
    Provider<ChurchCourtesyService>((ProviderRef<ChurchCourtesyService> ref) {
  return ChurchCourtesyService(ref.read(localStorageServiceProvider));
});

final StateProvider<String?> pendingNotificationRouteProvider =
    StateProvider<String?>((Ref ref) => null);

final Provider<NotificationService> notificationServiceProvider =
    Provider<NotificationService>((ProviderRef<NotificationService> ref) {
  return NotificationService();
});

final Provider<TtsService> ttsServiceProvider =
    Provider<TtsService>((ProviderRef<TtsService> ref) {
  final TtsService service = TtsService();
  ref.onDispose(service.dispose);
  return service;
});

final Provider<WeatherService> weatherServiceProvider =
    Provider<WeatherService>((ProviderRef<WeatherService> ref) {
  return WeatherService(ref.read(localStorageServiceProvider));
});

final Provider<AnalyticsService> analyticsServiceProvider =
    Provider<AnalyticsService>((ProviderRef<AnalyticsService> ref) {
  return AnalyticsService(firebaseEnabled: AppRuntime.firebaseEnabled);
});

final Provider<AdService> adServiceProvider = Provider<AdService>((ProviderRef<AdService> ref) {
  final AdService service = AdService(ref.read(localStorageServiceProvider));
  ref.onDispose(service.dispose);
  return service;
});

final Provider<PurchaseService> purchaseServiceProvider =
    Provider<PurchaseService>((ProviderRef<PurchaseService> ref) {
  final PurchaseService service = PurchaseService(ref.read(localStorageServiceProvider));
  ref.onDispose(service.dispose);
  return service;
});

final Provider<ReviewPromptService> reviewPromptServiceProvider =
    Provider<ReviewPromptService>((Ref ref) => ReviewPromptService());

final FutureProvider<void> appBootstrapProvider = FutureProvider<void>((FutureProviderRef<void> ref) async {
  AppRuntime.firebaseEnabled = await FirebaseBootstrap.initialize();
  const bool integrationTest = bool.fromEnvironment('INTEGRATION_TEST');
  if (AppRuntime.firebaseEnabled && !integrationTest) {
    CrashlyticsBootstrap.wireErrorReporting();
  }
  final AppDatabase database = await AppDatabase.open();
  AppRuntime.setDatabase(database);

  // Load independent local preference controllers in parallel for faster boot.
  await Future.wait<void>(<Future<void>>[
    ref.read(themeModeControllerProvider.notifier).load(),
    ref.read(appLanguageControllerProvider.notifier).load(),
    ref.read(verseBackgroundControllerProvider.notifier).load(),
    ref.read(onboardingControllerProvider.notifier).load(),
    ref.read(readerSettingsControllerProvider.notifier).load(),
  ]);
  // Apply the saved TTS engine preference in the background so probing
  // OEM/Google TTS engines on cold boot never stalls the splash screen.
  unawaited(
    ref.read(localStorageServiceProvider).getTtsEngine().then(
          (String? engine) => ref.read(ttsServiceProvider).setPreferredEngine(engine),
        ),
  );
  await ref.read(authControllerProvider.notifier).initialize();

  final NotificationService notifications = ref.read(notificationServiceProvider);
  unawaited(() async {
    try {
      // Defer Android 13+ notification permission until after the user's first
      // meaningful action (or when toggling reminders on in Settings).
      await notifications.initialize(
        requestPermission: false,
        onNotificationTap: (String payload) {
          ref.read(analyticsServiceProvider).logNotificationOpened(payload: payload);
          ref.read(pendingNotificationRouteProvider.notifier).state = payload;
        },
      );
      final String? launchPayload = notifications.consumePendingLaunchPayload();
      if (launchPayload != null) {
        ref.read(analyticsServiceProvider).logNotificationOpened(payload: launchPayload);
        ref.read(pendingNotificationRouteProvider.notifier).state = launchPayload;
      }
      final LocalStorageService storage = ref.read(localStorageServiceProvider);
      if (await storage.getReminderEnabled()) {
        final (int h, int m) = await storage.getReminderTime();
        await notifications.scheduleDailyVerseReminderAt(hour: h, minute: m);
      }
      await notifications.scheduleChurchCourtesyReminder();
    } catch (_) {}
  }());

  if (!integrationTest) {
    // Play Billing and Ads/UMP must not block first frame on cold start or
    // offline/emulator devices without Play Store sign-in.
    unawaited(ref.read(purchaseServiceProvider).initialize());
    unawaited(ref.read(adServiceProvider).initialize());
  }
});
