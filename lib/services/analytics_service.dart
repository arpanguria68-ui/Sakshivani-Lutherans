import 'package:firebase_analytics/firebase_analytics.dart';

/// Thin wrapper over [FirebaseAnalytics] for this app's core interaction
/// events. A no-op when Firebase isn't configured (local-only builds, or
/// `firebase_options.dart` still has placeholder values) — mirrors the
/// `firebaseEnabled` guard already used by `AuthRepository`/`SyncService`.
class AnalyticsService {
  AnalyticsService({required bool firebaseEnabled}) : _firebaseEnabled = firebaseEnabled;

  final bool _firebaseEnabled;

  Future<void> _log(String name, [Map<String, Object>? parameters]) async {
    if (!_firebaseEnabled) {
      return;
    }
    try {
      await FirebaseAnalytics.instance.logEvent(name: name, parameters: parameters);
    } catch (_) {
      // Analytics is best-effort; never let a logging failure surface to the user.
    }
  }

  Future<void> logSongOpened({required int songId, required String book}) {
    return _log('song_opened', <String, Object>{'song_id': songId, 'book': book});
  }

  Future<void> logDailyVerseViewed({required String reference}) {
    return _log('daily_verse_viewed', <String, Object>{'reference': reference});
  }

  Future<void> logBibleChapterRead({
    required String language,
    required int bookIndex,
    required int chapterIndex,
  }) {
    return _log('bible_chapter_read', <String, Object>{
      'language': language,
      'book_index': bookIndex,
      'chapter_index': chapterIndex,
    });
  }

  Future<void> logQuizCompleted({required int score, required int total}) {
    return _log('quiz_completed', <String, Object>{'score': score, 'total': total});
  }

  Future<void> logReadingPlanStarted({required String planKey}) {
    return _log('reading_plan_started', <String, Object>{'plan_key': planKey});
  }

  Future<void> logReadingPlanDayCompleted({required String planKey, required int dayIndex}) {
    return _log('reading_plan_day_completed', <String, Object>{
      'plan_key': planKey,
      'day_index': dayIndex,
    });
  }

  Future<void> logPrayerLogged({required int count}) {
    return _log('prayer_logged', <String, Object>{'count': count});
  }

  Future<void> logReflectionSaved({required bool isPrivate}) {
    return _log('reflection_saved', <String, Object>{'is_private': isPrivate ? 1 : 0});
  }

  Future<void> logOnboardingCompleted({required bool skipped}) {
    return _log('onboarding_completed', <String, Object>{'skipped': skipped ? 1 : 0});
  }

  Future<void> logNotificationOpened({required String payload}) {
    return _log('notification_opened', <String, Object>{'payload': payload});
  }

  Future<void> logJournalExported({required int count}) {
    return _log('journal_exported', <String, Object>{'count': count});
  }
}
