import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Immutable snapshot of the user's real recorded foreground devotion time
/// and rhythm computed from locally persisted sessions.
class SessionSummary {
  const SessionSummary({
    required this.dailySeconds,
    required this.totalSeconds,
    required this.weekSeconds,
    required this.todaySeconds,
    required this.sessionCount,
    required this.morningSeconds,
    required this.afternoonSeconds,
    required this.eveningSeconds,
    required this.nightSeconds,
  });

  final Map<String, int> dailySeconds;
  final int totalSeconds;
  final int weekSeconds;
  final int todaySeconds;
  final int sessionCount;
  final int morningSeconds;
  final int afternoonSeconds;
  final int eveningSeconds;
  final int nightSeconds;

  double get averageSessionMinutes =>
      sessionCount == 0 ? 0 : (totalSeconds / 60.0) / sessionCount;

  static String formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final int totalMinutes = (seconds / 60).round();
    if (totalMinutes < 60) return '${totalMinutes}m';
    final int hours = totalMinutes ~/ 60;
    final int mins = totalMinutes % 60;
    return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
  }
}

/// Lightweight, offline foreground session tracker backed by SharedPreferences.
/// No schema migration required; records real elapsed seconds by day and
/// time-of-day bucket whenever the app transitions between foreground/background.
class SessionTrackerService {
  static const String _dailyKey = 'journey.daily_seconds_json';
  static const String _metaKey = 'journey.session_meta_json';
  static final DateFormat _iso = DateFormat('yyyy-MM-dd');

  DateTime? _sessionStart;

  /// Marks the start of a foreground session (safe to call repeatedly).
  void startSession([DateTime? now]) {
    _sessionStart ??= now ?? DateTime.now();
  }

  /// Flushes the active foreground session (if >= 5 seconds) to storage.
  Future<void> flushSession({DateTime? now, bool restart = false}) async {
    final DateTime? started = _sessionStart;
    if (started == null) {
      if (restart) _sessionStart = now ?? DateTime.now();
      return;
    }

    final DateTime end = now ?? DateTime.now();
    // Cap any single foreground slice at 4 hours to avoid runaway clock jumps.
    final int elapsed = end.difference(started).inSeconds.clamp(0, 4 * 3600);
    _sessionStart = restart ? end : null;

    if (elapsed < 5) return;

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, int> daily = _readIntMap(prefs.getString(_dailyKey));
    final String dayKey = _iso.format(started);
    daily[dayKey] = (daily[dayKey] ?? 0) + elapsed;

    // Keep last 180 days so preferences stay compact.
    if (daily.length > 180) {
      final List<String> sortedKeys = daily.keys.toList()..sort();
      for (final String k in sortedKeys.take(daily.length - 180)) {
        daily.remove(k);
      }
    }

    final Map<String, int> meta = _readIntMap(prefs.getString(_metaKey));
    meta['sessions'] = (meta['sessions'] ?? 0) + 1;
    meta['total'] = (meta['total'] ?? 0) + elapsed;
    final String bucket = _bucketForHour(started.hour);
    meta[bucket] = (meta[bucket] ?? 0) + elapsed;

    await prefs.setString(_dailyKey, jsonEncode(daily));
    await prefs.setString(_metaKey, jsonEncode(meta));
  }

  Future<SessionSummary> getSummary({DateTime? now}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, int> daily = _readIntMap(prefs.getString(_dailyKey));
    final Map<String, int> meta = _readIntMap(prefs.getString(_metaKey));

    final DateTime refDate = now ?? DateTime.now();
    final String todayKey = _iso.format(refDate);

    // Include live active session elapsed time so the UI updates immediately.
    int liveSeconds = 0;
    if (_sessionStart != null) {
      liveSeconds = refDate.difference(_sessionStart!).inSeconds.clamp(0, 4 * 3600);
    }

    final Map<String, int> mergedDaily = Map<String, int>.of(daily);
    if (liveSeconds >= 5) {
      mergedDaily[todayKey] = (mergedDaily[todayKey] ?? 0) + liveSeconds;
    }

    int weekSeconds = 0;
    for (int i = 0; i < 7; i++) {
      final String k = _iso.format(refDate.subtract(Duration(days: i)));
      weekSeconds += mergedDaily[k] ?? 0;
    }

    final String liveBucket = _bucketForHour((_sessionStart ?? refDate).hour);
    int morning = meta['morning'] ?? 0;
    int afternoon = meta['afternoon'] ?? 0;
    int evening = meta['evening'] ?? 0;
    int night = meta['night'] ?? 0;
    if (liveSeconds >= 5) {
      switch (liveBucket) {
        case 'morning':
          morning += liveSeconds;
          break;
        case 'afternoon':
          afternoon += liveSeconds;
          break;
        case 'evening':
          evening += liveSeconds;
          break;
        default:
          night += liveSeconds;
          break;
      }
    }

    final int storedTotal = meta['total'] ?? daily.values.fold<int>(0, (a, b) => a + b);
    final int sessions = meta['sessions'] ?? (daily.isNotEmpty ? daily.length : 0);

    return SessionSummary(
      dailySeconds: mergedDaily,
      totalSeconds: storedTotal + (liveSeconds >= 5 ? liveSeconds : 0),
      weekSeconds: weekSeconds,
      todaySeconds: mergedDaily[todayKey] ?? 0,
      sessionCount: sessions + (liveSeconds >= 5 && sessions == 0 ? 1 : 0),
      morningSeconds: morning,
      afternoonSeconds: afternoon,
      eveningSeconds: evening,
      nightSeconds: night,
    );
  }

  static String _bucketForHour(int hour) {
    if (hour >= 5 && hour < 12) return 'morning';
    if (hour >= 12 && hour < 17) return 'afternoon';
    if (hour >= 17 && hour < 21) return 'evening';
    return 'night';
  }

  static Map<String, int> _readIntMap(String? raw) {
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return <String, int>{};
      return decoded.map<String, int>(
        (String k, dynamic v) => MapEntry<String, int>(k, (v as num?)?.toInt() ?? 0),
      );
    } catch (_) {
      return <String, int>{};
    }
  }
}
