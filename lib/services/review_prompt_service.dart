import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Requests the native Google Play / App Store in-app review prompt strictly
/// after positive win moments (e.g. Sunday Church Check-In or Study Plan day
/// completion), capped at once every [kCooldownDays] days (90 days).
class ReviewPromptService {
  ReviewPromptService({
    DateTime Function()? clock,
    Future<bool> Function()? isAvailable,
    Future<void> Function()? requestReview,
  })  : _clock = clock ?? DateTime.now,
        _isAvailable = isAvailable ?? _defaultIsAvailable,
        _requestReview = requestReview ?? _defaultRequestReview;

  static const int kCooldownDays = 90;
  static const String _kLastPromptMs = 'review.last_prompt_ms';

  final DateTime Function() _clock;
  final Future<bool> Function() _isAvailable;
  final Future<void> Function() _requestReview;

  static Future<bool> _defaultIsAvailable() async {
    try {
      return await InAppReview.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  static Future<void> _defaultRequestReview() async {
    try {
      await InAppReview.instance.requestReview();
    } catch (_) {
      // Non-critical: never interrupt the user flow if the store declines.
    }
  }

  Future<bool> canPromptNow({SharedPreferences? prefs}) async {
    final SharedPreferences p = prefs ?? await SharedPreferences.getInstance();
    final int? lastMs = p.getInt(_kLastPromptMs);
    if (lastMs == null) return true;
    final DateTime last = DateTime.fromMillisecondsSinceEpoch(lastMs);
    return _clock().difference(last).inDays >= kCooldownDays;
  }

  Future<bool> maybeRequestReviewAfterWin({SharedPreferences? prefs}) async {
    final SharedPreferences p = prefs ?? await SharedPreferences.getInstance();
    if (!await canPromptNow(prefs: p)) return false;
    if (!await _isAvailable()) return false;
    await _requestReview();
    await p.setInt(_kLastPromptMs, _clock().millisecondsSinceEpoch);
    return true;
  }
}
