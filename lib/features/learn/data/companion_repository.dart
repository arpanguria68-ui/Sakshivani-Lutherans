import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Authentic tri-language stepping-stone node in the Learn tab learning path.
/// Sacred texts are preserved verbatim and never altered by UI language switches.
class LearningPathNode {
  const LearningPathNode({
    required this.id,
    required this.unit,
    required this.title,
    required this.titleHi,
    required this.reference,
    required this.languageCode,
    required this.category,
    required this.text,
  });

  final String id;
  final int unit;
  final String title;
  final String titleHi;
  final String reference;
  final String languageCode; // 'en' or 'hi'
  final String category; // 'word' | 'song' | 'prayer'
  final String text;
}

const List<LearningPathNode> kLearningPathNodes = <LearningPathNode>[
  // ── Unit 1: Psalms of Peace (4 stones) ───────────────────────────────────
  LearningPathNode(
    id: 'psalm_23_1_hi',
    unit: 1,
    title: 'भजन संहिता 23:1',
    titleHi: 'भजन संहिता 23:1',
    reference: 'भजन 23:1',
    languageCode: 'hi',
    category: 'word',
    text: 'यहोवा मेरा चरवाहा है मुझे कुछ घटी न होगी',
  ),
  LearningPathNode(
    id: 'psalm_23_1_en',
    unit: 1,
    title: 'Psalm 23:1',
    titleHi: 'भजन 23:1 (EN)',
    reference: 'Psalm 23:1',
    languageCode: 'en',
    category: 'word',
    text: 'The Lord is my shepherd I shall not want',
  ),
  LearningPathNode(
    id: 'psalm_23_2_hi',
    unit: 1,
    title: 'Still Waters',
    titleHi: 'सुखदाई जल',
    reference: 'भजन 23:2',
    languageCode: 'hi',
    category: 'word',
    text: 'वह मुझे हरी घास के मैदानों में बिठाता है',
  ),
  LearningPathNode(
    id: 'psalm_46_1_en',
    unit: 1,
    title: 'Refuge & Strength',
    titleHi: 'हमारा शरणस्थान',
    reference: 'Psalm 46:1',
    languageCode: 'en',
    category: 'word',
    text: 'God is our refuge and strength a very present help',
  ),

  // ── Unit 2: Small Catechism (4 stones) ───────────────────────────────────
  LearningPathNode(
    id: 'catechism_cmd_1',
    unit: 2,
    title: 'First Commandment',
    titleHi: 'पहली आज्ञा',
    reference: 'Catechism · I',
    languageCode: 'hi',
    category: 'word',
    text: 'तू मुझे छोड़ दूसरों को ईश्वर करके न मानना',
  ),
  LearningPathNode(
    id: 'catechism_cmd_3',
    unit: 2,
    title: 'Sabbath Rest',
    titleHi: 'विश्रामदिन पवित्र',
    reference: 'Catechism · I.3',
    languageCode: 'hi',
    category: 'word',
    text: 'तू विश्रामदिन को पवित्र करने के लिए स्मरण रखना',
  ),
  LearningPathNode(
    id: 'catechism_creed_1',
    unit: 2,
    title: 'Apostles’ Creed',
    titleHi: 'प्रेरितों का विश्वास',
    reference: 'Catechism · II',
    languageCode: 'hi',
    category: 'word',
    text: 'मैं विश्वास करता हूँ परमेश्वर पिता सर्वशक्तिमान पर',
  ),
  LearningPathNode(
    id: 'catechism_baptism',
    unit: 2,
    title: 'Holy Baptism',
    titleHi: 'पवित्र बपतिस्मा',
    reference: 'Catechism · IV',
    languageCode: 'hi',
    category: 'word',
    text: 'जाओ और सब जातियों के लोगों को चेला बनाओ',
  ),

  // ── Unit 3: Sakshi Vani Hymns (4 stones) ─────────────────────────────────
  LearningPathNode(
    id: 'sv_1_chorus',
    unit: 3,
    title: 'Sakshi Vani #1',
    titleHi: 'साक्षी वाणी गीत 1',
    reference: 'SV-1',
    languageCode: 'hi',
    category: 'song',
    text: 'हल्लेलूयाह धन स्तुति जय',
  ),
  LearningPathNode(
    id: 'sv_morning_praise',
    unit: 3,
    title: 'Morning Praise',
    titleHi: 'प्रभात स्तुति',
    reference: 'SV-2',
    languageCode: 'hi',
    category: 'song',
    text: 'ईश्वर पिता को जो सदैव राज्य सर्वथा से करता',
  ),
  LearningPathNode(
    id: 'sv_shepherd_song',
    unit: 3,
    title: 'Life Redeemer',
    titleHi: 'हमारा जीवन नाथ',
    reference: 'SV-3',
    languageCode: 'hi',
    category: 'song',
    text: 'तू है हमारा जीवन नाथ हम तेरी स्तुति गाते',
  ),
  LearningPathNode(
    id: 'sv_sunday_doxology',
    unit: 3,
    title: 'Sunday Doxology',
    titleHi: 'रविवार जयगान',
    reference: 'SV-4',
    languageCode: 'hi',
    category: 'song',
    text: 'धन्य हो पिता और पुत्र और पवित्र आत्मा आमीन',
  ),

  // ── Unit 4: Durang Puthi & Prayer (4 stones) ─────────────────────────────
  LearningPathNode(
    id: 'dp_1_opening',
    unit: 4,
    title: 'Durang Puthi #1',
    titleHi: 'दुरंग पुथी गीत 1',
    reference: 'DP-1',
    languageCode: 'hi',
    category: 'song',
    text: 'जोहार जोहार प्रभु यीशु मसीह',
  ),
  LearningPathNode(
    id: 'dp_peace_greeting',
    unit: 4,
    title: 'Fellowship Song',
    titleHi: 'संगति स्तुति',
    reference: 'DP-2',
    languageCode: 'hi',
    category: 'song',
    text: 'प्रभु तोरे दया से हम सब एक संग आए',
  ),
  LearningPathNode(
    id: 'lord_prayer_hi',
    unit: 4,
    title: 'The Lord’s Prayer',
    titleHi: 'प्रभु की प्रार्थना',
    reference: 'Catechism · III',
    languageCode: 'hi',
    category: 'prayer',
    text: 'हे हमारे पिता तू जो स्वर्ग में है तेरा नाम पवित्र माना जाए',
  ),
  LearningPathNode(
    id: 'aaronic_blessing_en',
    unit: 4,
    title: 'Benediction',
    titleHi: 'आशीष वचन',
    reference: 'Numbers 6:24',
    languageCode: 'en',
    category: 'prayer',
    text: 'The Lord bless you and keep you and give you peace',
  ),
];

/// Rolling 30-day effort tier (Strava `Local Legend`-inspired: older efforts
/// expire naturally so returning members can always earn recognition).
enum RollingEffortTier { none, bronze, silver, gold }

String dateIsoFor(DateTime d) {
  final String y = d.year.toString().padLeft(4, '0');
  final String m = d.month.toString().padLeft(2, '0');
  final String day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

/// Sunday-anchored week key (`YYYY-WW`) so Sunday opens a fresh weekly
/// Church Check-In window.
String weekKeyFor(DateTime d) {
  final DateTime dateOnly = DateTime(d.year, d.month, d.day);
  final int daysSinceSunday = dateOnly.weekday % 7;
  final DateTime sunday = dateOnly.subtract(Duration(days: daysSinceSunday));
  final DateTime jan1 = DateTime(sunday.year, 1, 1);
  final int dayOfYear = sunday.difference(jan1).inDays;
  final int week = (dayOfYear ~/ 7) + 1;
  return '${sunday.year}-${week.toString().padLeft(2, '0')}';
}

DateTime? _parseDateIso(String? iso) {
  if (iso == null || iso.length < 10) return null;
  final List<String> parts = iso.substring(0, 10).split('-');
  if (parts.length != 3) return null;
  final int? y = int.tryParse(parts[0]);
  final int? m = int.tryParse(parts[1]);
  final int? d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

/// Immutable state for the non-punitive "Shepherd's Pasture" Tamagotchi
/// companion, Grace Sparks (`ज्योति`), Day-7 Habit Bridge, Ethical `Butler's Gift`
/// start momentum, Rolling 30-Day Effort badge, and `0%` Goodbye Trap closure.
class CompanionState {
  const CompanionState({
    this.sparks = 0,
    this.wordMeter = 0.45,
    this.songMeter = 0.40,
    this.prayerMeter = 0.40,
    this.consecutiveActiveDays = 0,
    this.totalActiveDays = 0,
    this.graceShields = 1,
    this.lastActiveDateIso,
    this.dailyEffortCounts = const <String, int>{},
    this.rewardedActionKeysToday = const <String>{},
    this.lastSundayCheckInWeekKey,
    this.completedNodeIds = const <String>{},
    this.claimedChestUnits = const <int>{},
    this.activeStudyPlanId = 'psalms_peace_7d',
    this.completedLessonIds = const <String>{},
    this.lastCareMessage,
    this.restingDateIso,
    this.lastSparkGain = 0,
    this.loaded = false,
  });

  final int sparks;
  final double wordMeter;
  final double songMeter;
  final double prayerMeter;
  final int consecutiveActiveDays;
  final int totalActiveDays;
  final int graceShields;
  final String? lastActiveDateIso;
  final Map<String, int> dailyEffortCounts;
  final Set<String> rewardedActionKeysToday;
  final String? lastSundayCheckInWeekKey;
  final Set<String> completedNodeIds;
  final Set<int> claimedChestUnits;
  final String activeStudyPlanId;
  final Set<String> completedLessonIds;
  final String? lastCareMessage;
  final String? restingDateIso;
  final int lastSparkGain;
  final bool loaded;

  /// Lifetime growth stage (never resets).
  int get stage {
    if (sparks >= 750) return 4;
    if (sparks >= 350) return 3;
    if (sparks >= 100) return 2;
    return 1;
  }

  String stageTitle({required bool isHi}) {
    switch (stage) {
      case 4:
        return isHi ? 'रविवारीय झुंड' : 'Sunday Flock';
      case 3:
        return isHi ? 'संध्या विश्राम' : 'Evening Sanctuary';
      case 2:
        return isHi ? 'घंटी रक्षक' : 'Bell Keeper';
      default:
        return isHi ? 'छोटा मेमना' : 'Little Lamb';
    }
  }

  String? nextStageTitle({required bool isHi}) {
    switch (stage) {
      case 1:
        return isHi ? 'घंटी रक्षक' : 'Bell Keeper';
      case 2:
        return isHi ? 'संध्या विश्राम' : 'Evening Sanctuary';
      case 3:
        return isHi ? 'रविवारीय झुंड' : 'Sunday Flock';
      default:
        return null;
    }
  }

  /// Goal-gradient progress within the current stage (`>= 0.12` floor so the
  /// progress bar never starts empty).
  double get stageProgress {
    final int floor = switch (stage) {
      4 => 750,
      3 => 350,
      2 => 100,
      _ => 0,
    };
    final int? ceil = switch (stage) {
      1 => 100,
      2 => 350,
      3 => 750,
      _ => null,
    };
    if (ceil == null) return 1.0;
    final double raw = (sparks - floor) / (ceil - floor);
    return raw.clamp(0.12, 1.0);
  }

  int get sparksToNextStage {
    switch (stage) {
      case 1:
        return (100 - sparks).clamp(0, 100);
      case 2:
        return (350 - sparks).clamp(0, 250);
      case 3:
        return (750 - sparks).clamp(0, 400);
      default:
        return 0;
    }
  }

  /// Ethical `Butler's Gift` start momentum tier (0..3).
  int get momentumTier {
    if (consecutiveActiveDays >= 3) return 3;
    if (consecutiveActiveDays == 2) return 2;
    if (consecutiveActiveDays == 1) return 1;
    return 0;
  }

  /// Bonus Grace Sparks awarded once on the first devotional action of a new day.
  int get momentumBonusSparks {
    switch (momentumTier) {
      case 3:
        return 5;
      case 2:
        return 3;
      case 1:
        return 2;
      default:
        return 0;
    }
  }

  String momentumLabel({required bool isHi}) {
    switch (momentumTier) {
      case 3:
        return isHi ? 'उज्ज्वल अभयारण्य (+5 ज्योति)' : 'Radiant Sanctuary (+5 bonus)';
      case 2:
        return isHi ? 'स्वर्णिम चरागाह (+3 ज्योति)' : 'Golden Pasture (+3 bonus)';
      case 1:
        return isHi ? 'नव प्रभात (+2 ज्योति)' : 'Warm Dawn (+2 bonus)';
      default:
        return isHi ? 'आज की पहली ज्योति जगाएँ' : 'Begin today to warm the pasture';
    }
  }

  /// Progress toward the `2.4x` Day-7 habit milestone.
  int get day7BridgeCount => consecutiveActiveDays.clamp(0, 7);

  /// Rolling 30-day effort total (`[today - 29 days, today]` inclusive).
  int rolling30DayEfforts(DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime windowStart = today.subtract(const Duration(days: 29));
    int sum = 0;
    for (final MapEntry<String, int> entry in dailyEffortCounts.entries) {
      final DateTime? dt = _parseDateIso(entry.key);
      if (dt == null) continue;
      if (!dt.isBefore(windowStart) && !dt.isAfter(today)) {
        sum += entry.value;
      }
    }
    return sum;
  }

  RollingEffortTier rollingEffortTier(DateTime now) {
    final int total = rolling30DayEfforts(now);
    if (total >= 20) return RollingEffortTier.gold;
    if (total >= 12) return RollingEffortTier.silver;
    if (total >= 5) return RollingEffortTier.bronze;
    return RollingEffortTier.none;
  }

  bool isSundayCheckedIn(DateTime now) {
    return lastSundayCheckInWeekKey == weekKeyFor(now);
  }

  bool isRestingToday(DateTime now) {
    return restingDateIso == dateIsoFor(now);
  }

  bool isNodeUnlocked(String nodeId) {
    final int idx = kLearningPathNodes.indexWhere((LearningPathNode n) => n.id == nodeId);
    if (idx <= 0) return idx == 0;
    return completedNodeIds.contains(kLearningPathNodes[idx - 1].id);
  }

  String get activeNodeId {
    for (final LearningPathNode node in kLearningPathNodes) {
      if (!completedNodeIds.contains(node.id)) return node.id;
    }
    return kLearningPathNodes.last.id;
  }

  /// A mid-unit treasure chest unlocks once the first 2 stones of that unit
  /// are completed.
  bool isUnitChestReady(int unit) {
    final List<LearningPathNode> unitNodes = kLearningPathNodes
        .where((LearningPathNode n) => n.unit == unit)
        .toList(growable: false);
    final int target = unitNodes.length >= 2 ? 2 : unitNodes.length;
    int done = 0;
    for (int i = 0; i < target; i++) {
      if (completedNodeIds.contains(unitNodes[i].id)) done++;
    }
    return done >= target;
  }

  bool isUnitChestClaimed(int unit) => claimedChestUnits.contains(unit);

  CompanionState copyWith({
    int? sparks,
    double? wordMeter,
    double? songMeter,
    double? prayerMeter,
    int? consecutiveActiveDays,
    int? totalActiveDays,
    int? graceShields,
    String? lastActiveDateIso,
    bool clearLastActiveDateIso = false,
    Map<String, int>? dailyEffortCounts,
    Set<String>? rewardedActionKeysToday,
    String? lastSundayCheckInWeekKey,
    Set<String>? completedNodeIds,
    Set<int>? claimedChestUnits,
    String? activeStudyPlanId,
    Set<String>? completedLessonIds,
    String? lastCareMessage,
    bool clearLastCareMessage = false,
    String? restingDateIso,
    bool clearRestingDateIso = false,
    int? lastSparkGain,
    bool? loaded,
  }) {
    return CompanionState(
      sparks: sparks ?? this.sparks,
      wordMeter: (wordMeter ?? this.wordMeter).clamp(0.15, 1.0),
      songMeter: (songMeter ?? this.songMeter).clamp(0.15, 1.0),
      prayerMeter: (prayerMeter ?? this.prayerMeter).clamp(0.15, 1.0),
      consecutiveActiveDays: consecutiveActiveDays ?? this.consecutiveActiveDays,
      totalActiveDays: totalActiveDays ?? this.totalActiveDays,
      graceShields: (graceShields ?? this.graceShields).clamp(0, 2),
      lastActiveDateIso: clearLastActiveDateIso ? null : (lastActiveDateIso ?? this.lastActiveDateIso),
      dailyEffortCounts: dailyEffortCounts ?? this.dailyEffortCounts,
      rewardedActionKeysToday: rewardedActionKeysToday ?? this.rewardedActionKeysToday,
      lastSundayCheckInWeekKey: lastSundayCheckInWeekKey ?? this.lastSundayCheckInWeekKey,
      completedNodeIds: completedNodeIds ?? this.completedNodeIds,
      claimedChestUnits: claimedChestUnits ?? this.claimedChestUnits,
      activeStudyPlanId: activeStudyPlanId ?? this.activeStudyPlanId,
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
      lastCareMessage: clearLastCareMessage ? null : (lastCareMessage ?? this.lastCareMessage),
      restingDateIso: clearRestingDateIso ? null : (restingDateIso ?? this.restingDateIso),
      lastSparkGain: lastSparkGain ?? this.lastSparkGain,
      loaded: loaded ?? this.loaded,
    );
  }
}

/// Manages persistence and ethical retention rules for the Shepherd's Pasture
/// companion and Duolingo-style Learning Path.
class CompanionController extends StateNotifier<CompanionState> {
  CompanionController({
    SharedPreferences? prefs,
    DateTime Function()? clock,
  })  : _prefsOverride = prefs,
        _clock = clock ?? DateTime.now,
        super(const CompanionState()) {
    init();
  }

  static const String _kSparks = 'companion.sparks';
  static const String _kWordMeter = 'companion.meter.word';
  static const String _kSongMeter = 'companion.meter.song';
  static const String _kPrayerMeter = 'companion.meter.prayer';
  static const String _kConsecutiveDays = 'companion.consecutive_days';
  static const String _kTotalActiveDays = 'companion.total_active_days';
  static const String _kGraceShields = 'companion.grace_shields';
  static const String _kLastActiveIso = 'companion.last_active_iso';
  static const String _kDailyEffortsJson = 'companion.daily_efforts_json';
  static const String _kRewardedKeysDate = 'companion.rewarded_keys_date';
  static const String _kRewardedKeys = 'companion.rewarded_keys';
  static const String _kLastSundayWeek = 'companion.last_sunday_week';
  static const String _kCompletedNodes = 'companion.completed_nodes';
  static const String _kClaimedChests = 'companion.claimed_chests';
  static const String _kActiveStudyPlan = 'companion.active_study_plan';
  static const String _kCompletedLessons = 'companion.completed_lessons';
  static const String _kRestingDateIso = 'companion.resting_date_iso';

  final SharedPreferences? _prefsOverride;
  final DateTime Function() _clock;
  SharedPreferences? _prefs;
  Future<void>? _initFuture;

  DateTime get _now => _clock();

  Future<SharedPreferences> _getPrefs() async {
    if (_prefsOverride != null) return _prefsOverride;
    if (_prefs != null) return _prefs!;
    _prefs = await SharedPreferences.getInstance();
    return _prefs!;
  }

  /// Loads persisted state and applies gentle non-punitive daily decay
  /// (never dropping below `0.15`). Safe to call multiple times.
  Future<void> init() {
    if (_prefsOverride != null) {
      _loadFromPrefsSync(_prefsOverride);
      return Future<void>.value();
    }
    return _initFuture ??= _loadAsync();
  }

  Future<void> _loadAsync() async {
    try {
      final SharedPreferences prefs = await _getPrefs();
      if (!mounted) return;
      _loadFromPrefsSync(prefs);
    } catch (_) {
      // Keep safe default state if preferences are unavailable in tests.
    }
  }

  void _loadFromPrefsSync(SharedPreferences prefs) {
    final DateTime now = _now;
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String todayIso = dateIsoFor(today);

    final int sparks = prefs.getInt(_kSparks) ?? 0;
    double word = prefs.getDouble(_kWordMeter) ?? 0.45;
    double song = prefs.getDouble(_kSongMeter) ?? 0.40;
    double prayer = prefs.getDouble(_kPrayerMeter) ?? 0.40;
    final int consecutiveDays = prefs.getInt(_kConsecutiveDays) ?? 0;
    final int totalActiveDays = prefs.getInt(_kTotalActiveDays) ?? 0;
    final int graceShields = prefs.getInt(_kGraceShields) ?? 1;
    final String? lastActiveIso = prefs.getString(_kLastActiveIso);
    final String? lastSundayWeek = prefs.getString(_kLastSundayWeek);
    final Set<String> completedNodes =
        (prefs.getStringList(_kCompletedNodes) ?? const <String>[]).toSet();
    final Set<int> claimedChests = (prefs.getStringList(_kClaimedChests) ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    final String activeStudyPlan =
        prefs.getString(_kActiveStudyPlan) ?? 'psalms_peace_7d';
    final Set<String> completedLessons =
        (prefs.getStringList(_kCompletedLessons) ?? const <String>[]).toSet();
    final String? restingDateIso = prefs.getString(_kRestingDateIso);

    final Map<String, int> efforts = <String, int>{};
    final String? rawEfforts = prefs.getString(_kDailyEffortsJson);
    if (rawEfforts != null && rawEfforts.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(rawEfforts);
        if (decoded is Map<String, dynamic>) {
          for (final MapEntry<String, dynamic> e in decoded.entries) {
            if (e.value is num) {
              efforts[e.key] = (e.value as num).toInt();
            }
          }
        }
      } catch (_) {
        // Ignore malformed cache gracefully.
      }
    }

    final String? rewardedDate = prefs.getString(_kRewardedKeysDate);
    final Set<String> rewardedToday = rewardedDate == todayIso
        ? (prefs.getStringList(_kRewardedKeys) ?? const <String>[]).toSet()
        : <String>{};

    // Gentle non-punitive decay when returning on a later day.
    final DateTime? lastDate = _parseDateIso(lastActiveIso);
    if (lastDate != null && lastDate.isBefore(today)) {
      final int daysElapsed = today.difference(lastDate).inDays.clamp(1, 5);
      final double decay = 0.06 * daysElapsed;
      word = (word - decay).clamp(0.15, 1.0);
      song = (song - decay).clamp(0.15, 1.0);
      prayer = (prayer - decay).clamp(0.15, 1.0);
    }

    state = CompanionState(
      sparks: sparks,
      wordMeter: word,
      songMeter: song,
      prayerMeter: prayer,
      consecutiveActiveDays: consecutiveDays,
      totalActiveDays: totalActiveDays,
      graceShields: graceShields.clamp(0, 2),
      lastActiveDateIso: lastActiveIso,
      dailyEffortCounts: efforts,
      rewardedActionKeysToday: rewardedToday,
      lastSundayCheckInWeekKey: lastSundayWeek,
      completedNodeIds: completedNodes,
      claimedChestUnits: claimedChests,
      activeStudyPlanId: activeStudyPlan,
      completedLessonIds: completedLessons,
      restingDateIso: restingDateIso,
      lastSparkGain: 0,
      loaded: true,
    );
  }

  Future<void> _persist(CompanionState next) async {
    final DateTime now = _now;
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime pruneBefore = today.subtract(const Duration(days: 44));
    final Map<String, int> pruned = <String, int>{};
    for (final MapEntry<String, int> entry in next.dailyEffortCounts.entries) {
      final DateTime? dt = _parseDateIso(entry.key);
      if (dt != null && !dt.isBefore(pruneBefore)) {
        pruned[entry.key] = entry.value;
      }
    }

    final SharedPreferences prefs = await _getPrefs();
    await prefs.setInt(_kSparks, next.sparks);
    await prefs.setDouble(_kWordMeter, next.wordMeter);
    await prefs.setDouble(_kSongMeter, next.songMeter);
    await prefs.setDouble(_kPrayerMeter, next.prayerMeter);
    await prefs.setInt(_kConsecutiveDays, next.consecutiveActiveDays);
    await prefs.setInt(_kTotalActiveDays, next.totalActiveDays);
    await prefs.setInt(_kGraceShields, next.graceShields);
    if (next.lastActiveDateIso != null) {
      await prefs.setString(_kLastActiveIso, next.lastActiveDateIso!);
    }
    await prefs.setString(_kDailyEffortsJson, jsonEncode(pruned));
    await prefs.setString(_kRewardedKeysDate, dateIsoFor(today));
    await prefs.setStringList(_kRewardedKeys, next.rewardedActionKeysToday.toList());
    if (next.lastSundayCheckInWeekKey != null) {
      await prefs.setString(_kLastSundayWeek, next.lastSundayCheckInWeekKey!);
    }
    await prefs.setStringList(_kCompletedNodes, next.completedNodeIds.toList());
    await prefs.setStringList(
      _kClaimedChests,
      next.claimedChestUnits.map((int u) => u.toString()).toList(),
    );
    await prefs.setString(_kActiveStudyPlan, next.activeStudyPlanId);
    await prefs.setStringList(_kCompletedLessons, next.completedLessonIds.toList());
    if (next.restingDateIso != null) {
      await prefs.setString(_kRestingDateIso, next.restingDateIso!);
    } else {
      await prefs.remove(_kRestingDateIso);
    }
  }

  /// Ensures state reflects the current calendar day (clearing stale idempotency
  /// keys and gently decaying meters once when crossing midnight).
  CompanionState _syncToToday(CompanionState current, DateTime today) {
    final String todayIso = dateIsoFor(today);
    if (current.lastActiveDateIso == todayIso) return current;
    final DateTime? lastDate = _parseDateIso(current.lastActiveDateIso);
    if (lastDate == null || !lastDate.isBefore(today)) {
      return current.copyWith(rewardedActionKeysToday: <String>{});
    }
    return current;
  }

  Future<int> _recordEffort({
    required int baseSparks,
    String? idempotencyKey,
    double wordDelta = 0.0,
    double songDelta = 0.0,
    double prayerDelta = 0.0,
    String? completeNodeId,
    String? sundayWeekKey,
    bool countAsEffort = true,
  }) async {
    await init();
    final DateTime now = _now;
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String todayIso = dateIsoFor(today);

    final CompanionState current = _syncToToday(state, today);
    final Set<String> rewardedKeys = current.lastActiveDateIso == todayIso
        ? Set<String>.from(current.rewardedActionKeysToday)
        : <String>{};

    if (idempotencyKey != null && rewardedKeys.contains(idempotencyKey)) {
      return 0;
    }

    int nextConsecutive = current.consecutiveActiveDays;
    int nextTotalActive = current.totalActiveDays;
    int nextShields = current.graceShields;
    int momentumBonus = 0;

    final bool isFirstActionToday = current.lastActiveDateIso != todayIso;
    if (isFirstActionToday) {
      final DateTime? lastDate = _parseDateIso(current.lastActiveDateIso);
      if (lastDate == null) {
        nextConsecutive = 1;
      } else {
        final int gap = today.difference(lastDate).inDays;
        if (gap == 1) {
          momentumBonus = current.momentumBonusSparks;
          nextConsecutive = current.consecutiveActiveDays + 1;
        } else if (gap == 2 && current.graceShields > 0) {
          // Earned Grace Shield protects momentum across one missed rest day.
          momentumBonus = current.momentumBonusSparks;
          nextShields = current.graceShields - 1;
          nextConsecutive = current.consecutiveActiveDays + 1;
        } else if (gap > 1) {
          nextConsecutive = 1;
        }
      }
      nextTotalActive += 1;
      if (nextTotalActive % 5 == 0 && nextShields < 2) {
        nextShields += 1;
      }
    }

    final int awarded = baseSparks + momentumBonus;
    if (idempotencyKey != null) {
      rewardedKeys.add(idempotencyKey);
    }

    final Map<String, int> nextEfforts = Map<String, int>.from(current.dailyEffortCounts);
    if (countAsEffort) {
      nextEfforts[todayIso] = (nextEfforts[todayIso] ?? 0) + 1;
    }

    final Set<String> nextCompleted = Set<String>.from(current.completedNodeIds);
    if (completeNodeId != null) {
      nextCompleted.add(completeNodeId);
    }

    final CompanionState next = current.copyWith(
      sparks: current.sparks + awarded,
      wordMeter: current.wordMeter + wordDelta,
      songMeter: current.songMeter + songDelta,
      prayerMeter: current.prayerMeter + prayerDelta,
      consecutiveActiveDays: nextConsecutive,
      totalActiveDays: nextTotalActive,
      graceShields: nextShields,
      lastActiveDateIso: todayIso,
      dailyEffortCounts: nextEfforts,
      rewardedActionKeysToday: rewardedKeys,
      lastSundayCheckInWeekKey: sundayWeekKey ?? current.lastSundayCheckInWeekKey,
      completedNodeIds: nextCompleted,
      clearRestingDateIso: true,
      lastSparkGain: awarded,
      loaded: true,
    );

    state = next;
    await _persist(next);
    return awarded;
  }

  /// One-tap weekly Church / Sunday fellowship check-in (`+50` base Sparks).
  Future<int> checkInSundayChurch() async {
    await init();
    final String wk = weekKeyFor(_now);
    if (state.lastSundayCheckInWeekKey == wk) return 0;
    return _recordEffort(
      baseSparks: 50,
      idempotencyKey: 'sunday:$wk',
      songDelta: 0.25,
      prayerDelta: 0.25,
      sundayWeekKey: wk,
    );
  }

  /// Completes a stepping-stone Learning Path node (`+30` first time, `+15`
  /// first replay of the day, `+5` gentle additional practice).
  Future<int> completePathNode(String nodeId) async {
    await init();
    final LearningPathNode node = kLearningPathNodes.firstWhere(
      (LearningPathNode n) => n.id == nodeId,
      orElse: () => kLearningPathNodes.first,
    );
    final bool firstEver = !state.completedNodeIds.contains(nodeId);
    final String todayKey = 'node:$nodeId';
    final bool alreadyToday = state.lastActiveDateIso == dateIsoFor(_now) &&
        state.rewardedActionKeysToday.contains(todayKey);

    final int base = firstEver ? 30 : (alreadyToday ? 5 : 15);
    return _recordEffort(
      baseSparks: base,
      idempotencyKey: alreadyToday ? null : todayKey,
      wordDelta: node.category == 'word' ? 0.28 : 0.0,
      songDelta: node.category == 'song' ? 0.28 : 0.0,
      prayerDelta: node.category == 'prayer' ? 0.28 : 0.0,
      completeNodeId: nodeId,
      countAsEffort: !alreadyToday,
    );
  }

  /// Opens a mid-unit 3D Blessing Chest (`+35` Grace Sparks once per unit
  /// after completing the first 2 stepping stones of that unit).
  Future<int> claimUnitChest(int unit) async {
    await init();
    if (state.claimedChestUnits.contains(unit) || !state.isUnitChestReady(unit)) {
      return 0;
    }
    final int awarded = await _recordEffort(
      baseSparks: 35,
      idempotencyKey: 'chest:unit:$unit',
      wordDelta: 0.14,
      songDelta: 0.14,
      prayerDelta: 0.14,
    );
    final Set<int> updated = Set<int>.from(state.claimedChestUnits)..add(unit);
    final CompanionState next = state.copyWith(
      claimedChestUnits: updated,
      lastCareMessage: 'celebrate',
    );
    state = next;
    await _persist(next);
    return awarded;
  }

  /// Awards Sparks for finishing a Read-With-Me aloud line.
  Future<int> recordReadAloudCompleted(String refLabel) async {
    await init();
    final String todayKey = 'read:$refLabel';
    final bool alreadyToday = state.lastActiveDateIso == dateIsoFor(_now) &&
        state.rewardedActionKeysToday.contains(todayKey);
    return _recordEffort(
      baseSparks: alreadyToday ? 5 : 15,
      idempotencyKey: alreadyToday ? null : todayKey,
      wordDelta: 0.22,
      countAsEffort: !alreadyToday,
    );
  }

  /// Awards Sparks for singing/opening a Sakshi Vani or Durang Puthi hymn.
  Future<int> recordHymnPracticed({String songKey = 'sanctuary'}) {
    return _recordEffort(
      baseSparks: 15,
      idempotencyKey: 'hymn:$songKey',
      songDelta: 0.24,
    );
  }

  /// Awards Sparks for reading a Bible chapter (`+20`, once per chapter per day).
  Future<int> recordBibleChapterRead({required String chapterKey}) {
    return _recordEffort(
      baseSparks: 20,
      idempotencyKey: 'bible:$chapterKey',
      wordDelta: 0.25,
    );
  }

  /// Awards Sparks for daily prayer log (`+10`, once per day).
  Future<int> recordPrayerLogged() {
    return _recordEffort(
      baseSparks: 10,
      idempotencyKey: 'prayer:daily',
      prayerDelta: 0.28,
    );
  }

  /// `0%` Goodbye Trap: immediately sends the Awassi lamb to peaceful sleep
  /// with warm finite closure — zero guilt or "leaving already?" prompts.
  Future<void> restForToday() async {
    await init();
    final CompanionState next = state.copyWith(
      restingDateIso: dateIsoFor(_now),
      lastSparkGain: 0,
    );
    state = next;
    await _persist(next);
  }

  /// Wakes the lamb gently if the user chooses to practice again today.
  Future<void> wakeUp() async {
    await init();
    final CompanionState next = state.copyWith(clearRestingDateIso: true);
    state = next;
    await _persist(next);
  }

  /// Switches the active multi-day Study Plan.
  Future<void> selectStudyPlan(String planId) async {
    await init();
    final CompanionState next = state.copyWith(activeStudyPlanId: planId);
    state = next;
    await _persist(next);
  }

  /// Completes a structured Study Plan day lesson (`+25` Sparks first time,
  /// `+10` on first replay of the day).
  Future<int> completeStudyLesson(
    String planId,
    String lessonId, {
    String category = 'word',
  }) async {
    await init();
    final String fullKey = '$planId:$lessonId';
    final bool firstEver = !state.completedLessonIds.contains(fullKey);
    final String todayKey = 'lesson:$fullKey';
    final bool alreadyToday = state.lastActiveDateIso == dateIsoFor(_now) &&
        state.rewardedActionKeysToday.contains(todayKey);
    if (alreadyToday) return 0;

    final int awarded = await _recordEffort(
      baseSparks: firstEver ? 25 : 10,
      idempotencyKey: todayKey,
      wordDelta: category == 'word' ? 0.26 : 0.0,
      songDelta: category == 'song' ? 0.26 : 0.0,
      prayerDelta: category == 'prayer' ? 0.26 : 0.0,
    );
    if (!state.completedLessonIds.contains(fullKey)) {
      final Set<String> updated = Set<String>.from(state.completedLessonIds)
        ..add(fullKey);
      final CompanionState next = state.copyWith(
        completedLessonIds: updated,
        lastCareMessage: 'celebrate',
      );
      state = next;
      await _persist(next);
    }
    return awarded;
  }

  /// Tamagotchi Feed action: nourishes Word ring (`+0.10`) and awards
  /// `+5` Sparks up to 2× per day (non-farmable cap).
  Future<int> feedSheep() async {
    await init();
    final String today = dateIsoFor(_now);
    final Set<String> keys = state.lastActiveDateIso == today
        ? state.rewardedActionKeysToday
        : <String>{};
    final String? slotKey = !keys.contains('care:feed:1')
        ? 'care:feed:1'
        : (!keys.contains('care:feed:2') ? 'care:feed:2' : null);
    if (slotKey != null) {
      final int gained = await _recordEffort(
        baseSparks: 5,
        idempotencyKey: slotKey,
        wordDelta: 0.10,
        countAsEffort: false,
      );
      state = state.copyWith(lastCareMessage: 'fed');
      return gained;
    }
    final CompanionState next = state.copyWith(
      wordMeter: state.wordMeter + 0.06,
      lastCareMessage: 'fed',
      lastSparkGain: 0,
      clearRestingDateIso: true,
    );
    state = next;
    await _persist(next);
    return 0;
  }

  /// Tamagotchi Pet action: pure joyful affection (`0` Sparks to avoid
  /// tap-farming), gently warms Word & Prayer rings.
  Future<void> petSheep() async {
    await init();
    final CompanionState next = state.copyWith(
      wordMeter: state.wordMeter + 0.04,
      prayerMeter: state.prayerMeter + 0.04,
      lastCareMessage: 'loved',
      lastSparkGain: 0,
      clearRestingDateIso: true,
    );
    state = next;
    await _persist(next);
  }

  /// Tamagotchi Sing action: nourishes Song ring (`+0.10`) and awards
  /// `+5` Sparks up to 2× per day.
  Future<int> singWithSheep() async {
    await init();
    final String today = dateIsoFor(_now);
    final Set<String> keys = state.lastActiveDateIso == today
        ? state.rewardedActionKeysToday
        : <String>{};
    final String? slotKey = !keys.contains('care:sing:1')
        ? 'care:sing:1'
        : (!keys.contains('care:sing:2') ? 'care:sing:2' : null);
    if (slotKey != null) {
      final int gained = await _recordEffort(
        baseSparks: 5,
        idempotencyKey: slotKey,
        songDelta: 0.10,
        countAsEffort: false,
      );
      state = state.copyWith(lastCareMessage: 'singing');
      return gained;
    }
    final CompanionState next = state.copyWith(
      songMeter: state.songMeter + 0.06,
      lastCareMessage: 'singing',
      lastSparkGain: 0,
      clearRestingDateIso: true,
    );
    state = next;
    await _persist(next);
    return 0;
  }

  /// Tamagotchi Pray action: nourishes Prayer ring (`+0.10`) and awards
  /// `+5` Sparks up to 2× per day.
  Future<int> prayWithSheep() async {
    await init();
    final String today = dateIsoFor(_now);
    final Set<String> keys = state.lastActiveDateIso == today
        ? state.rewardedActionKeysToday
        : <String>{};
    final String? slotKey = !keys.contains('care:pray:1')
        ? 'care:pray:1'
        : (!keys.contains('care:pray:2') ? 'care:pray:2' : null);
    if (slotKey != null) {
      final int gained = await _recordEffort(
        baseSparks: 5,
        idempotencyKey: slotKey,
        prayerDelta: 0.10,
        countAsEffort: false,
      );
      state = state.copyWith(lastCareMessage: 'praying');
      return gained;
    }
    final CompanionState next = state.copyWith(
      prayerMeter: state.prayerMeter + 0.06,
      lastCareMessage: 'praying',
      lastSparkGain: 0,
      clearRestingDateIso: true,
    );
    state = next;
    await _persist(next);
    return 0;
  }
}

final StateNotifierProvider<CompanionController, CompanionState>
    companionControllerProvider =
    StateNotifierProvider<CompanionController, CompanionState>((_) {
  return CompanionController();
});
