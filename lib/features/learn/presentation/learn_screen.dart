import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers.dart';
import '../../../data/search/hybrid_tracker.dart';
import '../../../shared/widgets/tactile_button.dart';
import '../../../shared/widgets/voice_search_mic_button.dart';
import '../../onboarding/presentation/widgets/awassi_sheep_mascot.dart';
import '../data/companion_repository.dart';
import '../data/live_corpus_provider.dart';
import '../data/study_plans.dart';
import 'widgets/duolingo_learn_assets.dart';
import 'widgets/shepherd_pasture_card.dart';
import 'widgets/stepping_stone_path.dart';
import 'widgets/study_plan_card.dart';

/// Duolingo-inspired, calm-editorial Learn studio with 3 focused views
/// (one dominant element per view, zero vertical card walls, zero eyebrow
/// kickers, zero emoji standing in for icons):
/// - **Path:** Full-bleed winding S-curve stepping stones + Study Plan sheet
/// - **Pasture:** Animated Psalm 23 Awassi sheep Tamagotchi + 3 daily steps
/// - **Church:** Smart Sanctuary live 1,023-doc hymn/catechism follow-along
class LearnScreen extends ConsumerStatefulWidget {
  const LearnScreen({super.key});

  @override
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  int _tabIndex = 0; // 0: Path, 1: Pasture, 2: Church
  bool _kidMode = true;
  SheepMood _mood = SheepMood.wave;
  String? _emotionBubble;
  int _rewardBurstId = 0;
  String _rewardBurstLabel = '';
  final ScrollController _pathScrollCtrl = ScrollController();
  final GlobalKey _activeUnitKey = GlobalKey();
  bool _showJumpToActive = false;

  final Set<String> _dailyDone = <String>{};
  final Set<String> _earnedStamps = <String>{};

  // Smart Sanctuary (Church tab)
  bool _sanctuaryLocked = false;
  int _sanctuaryLine = 0;
  final TextEditingController _sanctuarySearchCtrl = TextEditingController();
  HybridCorpusDoc? _lockedDoc;
  List<HybridMatch> _sanctuaryMatches = const <HybridMatch>[];
  final List<String> _demoHymnLines = const <String>[
    'हल्लेलूयाह धन स्तुति जय',
    'ईश्वर पिता को जो सदैव',
    'राज्य सर्वथा से करता',
    'तू है हमारा जीवन नाथ',
  ];
  late MonotonicLineTracker _sanctuaryTracker;

  @override
  void initState() {
    super.initState();
    _sanctuaryTracker = MonotonicLineTracker(_demoHymnLines);
    _pathScrollCtrl.addListener(_onPathScrolled);
    _loadProgress();
  }

  void _onPathScrolled() {
    if (!_pathScrollCtrl.hasClients) return;
    final bool shouldShow = _pathScrollCtrl.offset > 220;
    if (shouldShow != _showJumpToActive) {
      setState(() => _showJumpToActive = shouldShow);
    }
  }

  void _jumpToActiveUnit() {
    HapticFeedback.lightImpact();
    final BuildContext? ctx = _activeUnitKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 320),
        curve: const Cubic(0.23, 1.0, 0.32, 1.0),
      );
      return;
    }
    if (_pathScrollCtrl.hasClients) {
      _pathScrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: const Cubic(0.23, 1.0, 0.32, 1.0),
      );
    }
  }

  Future<void> _loadProgress() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String today = DateTime.now().toIso8601String().substring(0, 10);
    if (!mounted) return;
    setState(() {
      _dailyDone.addAll(prefs.getStringList('learn.daily.$today') ?? const <String>[]);
      _earnedStamps.addAll(prefs.getStringList('learn.stamps') ?? const <String>[]);
    });
  }

  Future<void> _markDailyDone(String key) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String today = DateTime.now().toIso8601String().substring(0, 10);
    setState(() => _dailyDone.add(key));
    await prefs.setStringList('learn.daily.$today', _dailyDone.toList());
    if (key == 'thanks' || key == 'verse') {
      final int gained =
          await ref.read(companionControllerProvider.notifier).recordPrayerLogged();
      if (gained > 0 && mounted) {
        _showSparkToast(gained);
      }
    }
    if (_dailyDone.length >= 3 && mounted) {
      await ref.read(companionControllerProvider.notifier).restForToday();
      setState(() => _mood = SheepMood.sleep);
    }
  }

  Future<void> _awardStamp(String refLabel) async {
    if (_earnedStamps.contains(refLabel)) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() => _earnedStamps.add(refLabel));
    await prefs.setStringList('learn.stamps', _earnedStamps.toList());
  }

  void _showSparkToast(int gained) {
    final bool isHi = ref.read(appStringsProvider).isHi;
    setState(() {
      _rewardBurstId++;
      _rewardBurstLabel = isHi ? '+$gained ज्योति' : '+$gained Jyoti';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          isHi ? '+$gained ज्योति प्राप्त' : '+$gained Grace Sparks earned',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pathScrollCtrl.removeListener(_onPathScrolled);
    _pathScrollCtrl.dispose();
    _sanctuarySearchCtrl.dispose();
    super.dispose();
  }

  void _openStudyPlansSheet() {
    final bool isHi = ref.read(appStringsProvider).isHi;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        return Consumer(
          builder: (BuildContext context, WidgetRef sheetRef, _) {
            final CompanionState companion = sheetRef.watch(companionControllerProvider);
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: SingleChildScrollView(
                  child: StudyPlanCard(
                    state: companion,
                    isHi: isHi,
                    onSelectPlan: (String id) {
                      sheetRef.read(companionControllerProvider.notifier).selectStudyPlan(id);
                    },
                    onPracticeLesson: (StudyPlan plan, StudyLesson lesson) {
                      Navigator.of(ctx).pop();
                      _openPracticeSheet(
                        title: isHi ? lesson.titleHi : lesson.title,
                        reference: lesson.reference,
                        text: lesson.practiceText,
                        languageCode: lesson.languageCode,
                        onCompleted: () async {
                          final int gained = await ref
                              .read(companionControllerProvider.notifier)
                              .completeStudyLesson(
                                plan.id,
                                lesson.id,
                                category: lesson.category,
                              );
                          await _awardStamp(lesson.reference);
                          await _markDailyDone('read_aloud');
                          if (mounted) {
                            setState(() {
                              _mood = SheepMood.celebrate;
                              _emotionBubble = isHi
                                  ? 'दिन ${lesson.dayNumber} पूर्ण'
                                  : 'Day ${lesson.dayNumber} complete';
                            });
                            if (gained > 0) _showSparkToast(gained);
                            await ref.read(reviewPromptServiceProvider).maybeRequestReviewAfterWin();
                          }
                        },
                      );
                    },
                    onCompleteLesson: (StudyPlan plan, StudyLesson lesson) async {
                      final int gained = await sheetRef
                          .read(companionControllerProvider.notifier)
                          .completeStudyLesson(
                            plan.id,
                            lesson.id,
                            category: lesson.category,
                          );
                      if (mounted) {
                        setState(() => _mood = SheepMood.celebrate);
                        if (gained > 0) _showSparkToast(gained);
                        await ref.read(reviewPromptServiceProvider).maybeRequestReviewAfterWin();
                      }
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openPracticeSheet({
    required String title,
    required String reference,
    required String text,
    required String languageCode,
    required Future<void> Function() onCompleted,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        return _PracticeAloudSheet(
          title: title,
          reference: reference,
          text: text,
          languageCode: languageCode,
          kidMode: _kidMode,
          onListenTts: () => ref.read(ttsServiceProvider).speakLines(
                <String>[text],
                rate: 0.44,
                pitch: 1.0,
                onLine: (_) {},
                onDone: () {},
              ),
          onCompleted: onCompleted,
        );
      },
    );
  }

  void _runSanctuarySearch(String query) {
    final HybridCorpusMatcher? matcher = ref.read(liveHybridMatcherProvider).valueOrNull;
    if (matcher == null || query.trim().isEmpty) {
      setState(() => _sanctuaryMatches = const <HybridMatch>[]);
      return;
    }
    final List<HybridMatch> hits = matcher.search(query, topK: 3);
    setState(() {
      _sanctuaryMatches = hits;
      if (_sanctuaryLocked && _lockedDoc != null) {
        if (_sanctuaryTracker.update(query)) {
          _sanctuaryLine = _sanctuaryTracker.cursor;
        }
      }
    });
  }

  void _lockSanctuaryDoc(HybridCorpusDoc doc) {
    HapticFeedback.lightImpact();
    setState(() {
      _lockedDoc = doc;
      _sanctuaryLocked = true;
      _sanctuaryTracker = MonotonicLineTracker(doc.lines);
      _sanctuaryLine = 0;
      _mood = SheepMood.happy;
    });
    ref
        .read(companionControllerProvider.notifier)
        .recordHymnPracticed(songKey: doc.id)
        .then((int gained) {
      if (gained > 0 && mounted) _showSparkToast(gained);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(liveHybridMatcherProvider);
    final CompanionState companion = ref.watch(companionControllerProvider);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isHi = ref.watch(appStringsProvider).isHi;
    final Color primary = isDark ? const Color(0xFFE39E84) : const Color(0xFF93452B);
    final Color amber = const Color(0xFFC17D3C);
    final Color bgTop = isDark ? const Color(0xFF1A1210) : const Color(0xFFFCF9F4);
    final Color bgBottom = isDark ? const Color(0xFF2A1A15) : const Color(0xFFF4EDE4);
    final Color cardBg = isDark ? const Color(0xFF2B1E19) : const Color(0xFFFDF7F2);
    final Color ink = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E);
    final Color muted = isDark ? const Color(0xFFCBB6AA) : const Color(0xFF6B3D25);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[bgTop, bgBottom],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: <Widget>[
              Column(
            children: <Widget>[
              // ── Compact Duolingo-Style Top Stat HUD ──────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.arrow_back_rounded, color: ink),
                    ),
                    _StatPill(
                      badgeKind: DuolingoHudBadgeKind.jyotiGem,
                      numericValue: companion.sparks,
                      value: '${companion.sparks}',
                      isDark: isDark,
                    ),
                    const SizedBox(width: 6),
                    _StatPill(
                      badgeKind: DuolingoHudBadgeKind.streakFlame,
                      numericValue: companion.day7BridgeCount,
                      value: '${companion.day7BridgeCount}/7',
                      isDark: isDark,
                    ),
                    const SizedBox(width: 6),
                    _StatPill(
                      badgeKind: DuolingoHudBadgeKind.graceShield,
                      numericValue: companion.graceShields,
                      value: '${companion.graceShields}',
                      isDark: isDark,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: isHi ? 'बाल मोड' : 'Kid Mode',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _kidMode = !_kidMode);
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: _kidMode ? const Color(0xFF93452B) : cardBg,
                        foregroundColor: _kidMode ? Colors.white : primary,
                      ),
                      icon: const Icon(Icons.child_care_outlined, size: 20),
                    ),
                  ],
                ),
              ),

              // ── 3-Tab Focused Navigation (One Dominant View Each) ────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: TactileSegmentBar(
                  labels: <String>[
                    isHi ? 'पथ' : 'Path',
                    isHi ? 'चरागाह' : 'Pasture',
                    isHi ? 'कलीसिया' : 'Church',
                  ],
                  selectedIndex: _tabIndex,
                  onSelected: (int i) => setState(() => _tabIndex = i),
                ),
              ),

              // ── Active View ──────────────────────────────────────────────
              Expanded(
                child: AnimatedSwitcher(
                  duration: MediaQuery.maybeOf(context)?.disableAnimations ?? false
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  switchInCurve: const Cubic(0.23, 1.0, 0.32, 1.0),
                  child: switch (_tabIndex) {
                    0 => Stack(
                        key: const ValueKey<int>(0),
                        children: <Widget>[
                          ListView(
                            controller: _pathScrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 84),
                            children: <Widget>[
                              SteppingStonePath(
                                state: companion,
                                isHi: isHi,
                                selectedNodeId: null,
                                activeUnitKey: _activeUnitKey,
                                onOpenStudyPlans: _openStudyPlansSheet,
                                onClaimUnitChest: (int unit) async {
                                  final int gained = await ref
                                      .read(companionControllerProvider.notifier)
                                      .claimUnitChest(unit);
                                  if (mounted && gained > 0) {
                                    setState(() => _mood = SheepMood.celebrate);
                                    _showSparkToast(gained);
                                    await ref
                                        .read(reviewPromptServiceProvider)
                                        .maybeRequestReviewAfterWin();
                                  }
                                },
                                onSelectNode: (LearningPathNode node) {
                                  _openPracticeSheet(
                                    title: isHi ? node.titleHi : node.title,
                                    reference: node.reference,
                                    text: node.text,
                                    languageCode: node.languageCode,
                                    onCompleted: () async {
                                      final int gained = await ref
                                          .read(companionControllerProvider.notifier)
                                          .completePathNode(node.id);
                                      await _awardStamp(node.reference);
                                      await _markDailyDone('read_aloud');
                                      if (mounted) {
                                        setState(() => _mood = SheepMood.celebrate);
                                        if (gained > 0) _showSparkToast(gained);
                                      }
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                          // Duolingo-style floating 3D Jump-to-Active square button
                          Positioned(
                            right: 18,
                            bottom: 18,
                            child: AnimatedSlide(
                              duration: const Duration(milliseconds: 180),
                              curve: const Cubic(0.23, 1.0, 0.32, 1.0),
                              offset: _showJumpToActive
                                  ? Offset.zero
                                  : const Offset(0, 0.35),
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 160),
                                opacity: _showJumpToActive ? 1.0 : 0.0,
                                child: IgnorePointer(
                                  ignoring: !_showJumpToActive,
                                  child: TactileButton(
                                    onPressed: _jumpToActiveUnit,
                                    color: isDark
                                        ? const Color(0xFF2B1E19)
                                        : Colors.white,
                                    lipColor: isDark
                                        ? const Color(0xFF17100D)
                                        : const Color(0xFFD6C7B8),
                                    borderRadius: 16,
                                    lipHeight: 4,
                                    minHeight: 50,
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.14)
                                          : const Color(0xFFE6D9CC),
                                      width: 2,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Icon(
                                      Icons.arrow_upward_rounded,
                                      size: 24,
                                      color: primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    1 => ListView(
                        key: const ValueKey<int>(1),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                        children: <Widget>[
                          ShepherdPastureCard(
                            state: companion,
                            isHi: isHi,
                            moodOverride: _mood,
                            emotionBubbleText: _emotionBubble,
                            onTapSheep: () => setState(() {
                              _mood = SheepMood.happy;
                              _emotionBubble = isHi
                                  ? 'शालोम! आज क्या सीखें?'
                                  : 'Shalom! Ready to read?';
                            }),
                            onFeed: () async {
                              final int g = await ref
                                  .read(companionControllerProvider.notifier)
                                  .feedSheep();
                              if (!mounted) return;
                              setState(() {
                                _mood = SheepMood.eat;
                                _emotionBubble = isHi
                                    ? 'धन्यवाद! वचन से पोषित हुआ।'
                                    : 'Nourished by the Word!';
                              });
                              if (g > 0) _showSparkToast(g);
                            },
                            onPet: () async {
                              await ref
                                  .read(companionControllerProvider.notifier)
                                  .petSheep();
                              if (!mounted) return;
                              setState(() {
                                _mood = SheepMood.pet;
                                _emotionBubble = isHi
                                    ? 'मेमना प्रसन्न है।'
                                    : 'Your lamb feels loved.';
                              });
                            },
                            onSing: () async {
                              final int g = await ref
                                  .read(companionControllerProvider.notifier)
                                  .singWithSheep();
                              if (!mounted) return;
                              setState(() {
                                _mood = SheepMood.sing;
                                _emotionBubble = isHi
                                    ? 'हल्लेलूयाह! मधुर गीत।'
                                    : 'Joyful song!';
                              });
                              if (g > 0) _showSparkToast(g);
                            },
                            onPray: () async {
                              final int g = await ref
                                  .read(companionControllerProvider.notifier)
                                  .prayWithSheep();
                              if (!mounted) return;
                              setState(() {
                                _mood = SheepMood.pray;
                                _emotionBubble = isHi
                                    ? 'प्रभु आपके साथ रहें।'
                                    : 'Peace be with you.';
                              });
                              if (g > 0) _showSparkToast(g);
                            },
                            onSundayCheckIn: () async {
                              final int gained = await ref
                                  .read(companionControllerProvider.notifier)
                                  .checkInSundayChurch();
                              if (mounted) {
                                setState(() {
                                  _mood = SheepMood.celebrate;
                                  _emotionBubble = isHi
                                      ? 'रविवार की घंटी बज उठी।'
                                      : 'Sunday church bell lit.';
                                });
                                if (gained > 0) _showSparkToast(gained);
                                await ref.read(reviewPromptServiceProvider).maybeRequestReviewAfterWin();
                              }
                            },
                            onRestForToday: () async {
                              await ref
                                  .read(companionControllerProvider.notifier)
                                  .restForToday();
                              if (mounted) {
                                setState(() {
                                  _mood = SheepMood.sleep;
                                  _emotionBubble = null;
                                });
                              }
                            },
                            onWakeUp: () async {
                              await ref
                                  .read(companionControllerProvider.notifier)
                                  .wakeUp();
                              if (mounted) setState(() => _mood = SheepMood.wave);
                            },
                          ),
                          const SizedBox(height: 16),
                          _DailyStepsCard(
                            done: _dailyDone,
                            stamps: _earnedStamps,
                            isHi: isHi,
                            isDark: isDark,
                            cardBg: cardBg,
                            primary: primary,
                            amber: amber,
                            ink: ink,
                            muted: muted,
                            onToggleStep: (String key) {
                              HapticFeedback.selectionClick();
                              _markDailyDone(key);
                            },
                          ),
                        ],
                      ),
                    _ => ListView(
                        key: const ValueKey<int>(2),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: (isDark ? Colors.black : const Color(0xFF93452B))
                                      .withValues(alpha: isDark ? 0.30 : 0.10),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Icon(
                                      _sanctuaryLocked
                                          ? Icons.lock_rounded
                                          : Icons.graphic_eq_rounded,
                                      color: _sanctuaryLocked ? amber : primary,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _sanctuaryLocked
                                            ? (_lockedDoc?.title ?? 'Sakshi Vani')
                                            : (isHi
                                                ? 'कलीसिया फॉलो-अलोंग'
                                                : 'Live Church Follow-Along'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Newsreader',
                                          fontFamilyFallback: const <String>[
                                            'NotoSerifDevanagari',
                                          ],
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                    if (_sanctuaryLocked)
                                      TextButton(
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _sanctuaryLocked = false;
                                            _lockedDoc = null;
                                            _sanctuaryTracker =
                                                MonotonicLineTracker(_demoHymnLines);
                                            _sanctuaryLine = 0;
                                          });
                                        },
                                        child: Text(isHi ? 'बदलें' : 'Unlock'),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: TextField(
                                        controller: _sanctuarySearchCtrl,
                                        onChanged: _runSanctuarySearch,
                                        decoration: InputDecoration(
                                          isDense: true,
                                          hintText: isHi
                                              ? '1,023 गीत व धर्मशिक्षा में खोजें'
                                              : 'Search 1,023 hymns & Catechism',
                                          prefixIcon: const Icon(Icons.search, size: 18),
                                          contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    VoiceSearchMicButton(
                                      language: 'hi',
                                      onTranscript: (String t) {
                                        _sanctuarySearchCtrl.text = t;
                                        _runSanctuarySearch(t);
                                      },
                                    ),
                                  ],
                                ),
                                if (_sanctuaryMatches.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 10),
                                  ..._sanctuaryMatches.map((HybridMatch m) {
                                    return ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(
                                        m.doc.source == 'catechism'
                                            ? Icons.menu_book_rounded
                                            : Icons.music_note_rounded,
                                        size: 18,
                                        color: primary,
                                      ),
                                      title: Text(
                                        _friendlyCorpusTitle(m.doc, isHi: isHi),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: ink,
                                        ),
                                      ),
                                      trailing: Text(
                                        isHi ? 'लॉक करें' : 'Lock',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: primary,
                                        ),
                                      ),
                                      onTap: () => _lockSanctuaryDoc(m.doc),
                                    );
                                  }),
                                ],
                                const SizedBox(height: 14),
                                ...(() {
                                  final List<String> activeLines =
                                      (_lockedDoc?.lines ?? _demoHymnLines).take(8).toList();
                                  return List<Widget>.generate(activeLines.length, (int i) {
                                    final bool active = i == _sanctuaryLine;
                                    return GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        _sanctuaryTracker.jumpTo(i);
                                        setState(() => _sanctuaryLine = i);
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 220),
                                        width: double.infinity,
                                        margin: const EdgeInsets.only(bottom: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? amber.withValues(alpha: isDark ? 0.24 : 0.16)
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: Text(
                                          activeLines[i],
                                          style: TextStyle(
                                            fontFamily: 'NotoSerifDevanagari',
                                            fontSize: 16,
                                            fontWeight:
                                                active ? FontWeight.w700 : FontWeight.w400,
                                            color: active
                                                ? ink
                                                : muted.withValues(alpha: 0.68),
                                          ),
                                        ),
                                      ),
                                    );
                                  });
                                })(),
                              ],
                            ),
                          ),
                        ],
                      ),
                  },
                ),
              ),
            ],
          ),
              Positioned.fill(
                child: DuolingoRewardBurstOverlay(
                  burstId: _rewardBurstId,
                  label: _rewardBurstLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatefulWidget {
  const _StatPill({
    required this.badgeKind,
    required this.numericValue,
    required this.value,
    required this.isDark,
  });

  final DuolingoHudBadgeKind badgeKind;
  final int numericValue;
  final String value;
  final bool isDark;

  @override
  State<_StatPill> createState() => _StatPillState();
}

class _StatPillState extends State<_StatPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popCtrl;
  int _prevNumeric = 0;

  @override
  void initState() {
    super.initState();
    _prevNumeric = widget.numericValue;
    _popCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void didUpdateWidget(covariant _StatPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.numericValue > oldWidget.numericValue) {
      _prevNumeric = oldWidget.numericValue;
      final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (!reduced) {
        _popCtrl.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _popCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool isFraction = widget.value.contains('/');

    return AnimatedBuilder(
      animation: _popCtrl,
      builder: (BuildContext context, Widget? child) {
        final double t = _popCtrl.value;
        final double scale = (reduced || t == 0 || t == 1)
            ? 1.0
            : (1.0 + math.sin(t * math.pi) * 0.16);
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: widget.isDark ? const Color(0xFF2B1E19) : Colors.white,
          borderRadius: BorderRadius.circular(100),
          boxShadow: widget.isDark
              ? null
              : <BoxShadow>[
                  BoxShadow(
                    color: const Color(0xFF93452B).withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DuolingoAnimatedHudIcon(kind: widget.badgeKind, size: 19),
            const SizedBox(width: 5),
            if (isFraction || reduced)
              Text(
                widget.value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                  color: widget.isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E),
                ),
              )
            else
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: _prevNumeric, end: widget.numericValue),
                duration: const Duration(milliseconds: 520),
                curve: const Cubic(0.23, 1.0, 0.32, 1.0),
                builder: (BuildContext context, int count, _) => Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                    color: widget.isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Focused Duolingo-style Read-Aloud Practice Bottom Sheet (*Living Ink*).
class _PracticeAloudSheet extends StatefulWidget {
  const _PracticeAloudSheet({
    required this.title,
    required this.reference,
    required this.text,
    required this.languageCode,
    required this.kidMode,
    required this.onListenTts,
    required this.onCompleted,
  });

  final String title;
  final String reference;
  final String text;
  final String languageCode;
  final bool kidMode;
  final Future<void> Function() onListenTts;
  final Future<void> Function() onCompleted;

  @override
  State<_PracticeAloudSheet> createState() => _PracticeAloudSheetState();
}

class _PracticeAloudSheetState extends State<_PracticeAloudSheet> {
  late ReadAlongAligner _aligner;
  SheepMood _mood = SheepMood.wave;
  bool _rewarded = false;

  @override
  void initState() {
    super.initState();
    _aligner = ReadAlongAligner(widget.text);
  }

  Future<void> _finishIfDone() async {
    if (_aligner.isComplete && !_rewarded) {
      _rewarded = true;
      HapticFeedback.mediumImpact();
      setState(() => _mood = SheepMood.celebrate);
      await widget.onCompleted();
    }
  }

  void _onSpoken(String transcript) {
    if (transcript.trim().isEmpty) return;
    final int matched = _aligner.ingest(transcript);
    setState(() => _mood = matched > 0 ? SheepMood.happy : SheepMood.wave);
    _finishIfDone();
  }

  void _stepNext() {
    HapticFeedback.selectionClick();
    setState(() {
      _aligner.stepNext();
      _mood = _aligner.isComplete ? SheepMood.celebrate : SheepMood.happy;
    });
    _finishIfDone();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? const Color(0xFFE39E84) : const Color(0xFF93452B);
    final Color amber = const Color(0xFFC17D3C);
    final Color ink = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E);
    final Color muted = isDark ? const Color(0xFFCBB6AA) : const Color(0xFF6B3D25);
    final double progress = _aligner.words.isEmpty
        ? 0.1
        : (_aligner.matchedCount / _aligner.words.length).clamp(0.10, 1.0);
    final double fontSize = widget.kidMode
        ? (widget.languageCode == 'hi' ? 28 : 26)
        : (widget.languageCode == 'hi' ? 22 : 20);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontFamily: 'Newsreader',
                          fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      Text(
                        widget.reference,
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: widget.languageCode == 'hi' ? 'सुनें' : 'Listen',
                  onPressed: widget.onListenTts,
                  icon: Icon(Icons.volume_up_outlined, color: primary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 260),
                curve: const Cubic(0.23, 1.0, 0.32, 1.0),
                tween: Tween<double>(end: progress),
                builder: (BuildContext context, double v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 8,
                  backgroundColor: primary.withValues(alpha: 0.14),
                  color: _aligner.isComplete ? amber : primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: AwassiSheepMascot(mood: _mood, size: 92),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: List<Widget>.generate(_aligner.words.length, (int i) {
                final bool done = i < _aligner.matchedCount;
                final bool active = i == _aligner.activeIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: const Cubic(0.23, 1.0, 0.32, 1.0),
                  transform: Matrix4.translationValues(0, active ? -3 : 0, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: active
                        ? amber.withValues(alpha: isDark ? 0.28 : 0.22)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _aligner.words[i],
                    style: TextStyle(
                      fontFamily: widget.languageCode == 'hi'
                          ? 'NotoSerifDevanagari'
                          : 'Newsreader',
                      fontStyle: widget.languageCode == 'hi'
                          ? FontStyle.normal
                          : FontStyle.italic,
                      fontSize: fontSize,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: done
                          ? ink
                          : (active
                              ? (isDark ? Colors.white : const Color(0xFF2D1A0E))
                              : muted.withValues(alpha: 0.55)),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 22),
            Row(
              children: <Widget>[
                VoiceSearchMicButton(
                  language: widget.languageCode,
                  onTranscript: _onSpoken,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TactileButton(
                    color: _aligner.isComplete ? amber : const Color(0xFF93452B),
                    lipColor: _aligner.isComplete
                        ? const Color(0xFF8C5523)
                        : const Color(0xFF6B2E1B),
                    onPressed: _aligner.isComplete
                        ? () => Navigator.of(context).pop()
                        : _stepNext,
                    child: Center(
                      child: Text(
                        widget.languageCode == 'hi'
                            ? (_aligner.isComplete ? 'पूर्ण' : 'अगला शब्द')
                            : (_aligner.isComplete ? 'Done' : 'Next word'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyStepsCard extends StatelessWidget {
  const _DailyStepsCard({
    required this.done,
    required this.stamps,
    required this.isHi,
    required this.isDark,
    required this.cardBg,
    required this.primary,
    required this.amber,
    required this.ink,
    required this.muted,
    required this.onToggleStep,
  });

  final Set<String> done;
  final Set<String> stamps;
  final bool isHi;
  final bool isDark;
  final Color cardBg;
  final Color primary;
  final Color amber;
  final Color ink;
  final Color muted;
  final ValueChanged<String> onToggleStep;

  @override
  Widget build(BuildContext context) {
    final List<({String key, String label, String mins})> steps =
        <({String key, String label, String mins})>[
      (key: 'verse', label: isHi ? 'सुबह का वचन' : 'Morning verse', mins: '1m'),
      (key: 'read_aloud', label: isHi ? '1 पंक्ति पढ़कर बोलें' : 'Read one line aloud', mins: '1m'),
      (key: 'thanks', label: isHi ? 'धन्यवाद प्रार्थना' : 'Evening thanks', mins: '1m'),
    ];
    final int doneCount = steps.where((s) => done.contains(s.key)).length;
    final int remaining = steps.length - doneCount;
    final double barValue = doneCount == 0 ? 0.10 : (doneCount / steps.length).clamp(0.10, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF93452B))
                .withValues(alpha: isDark ? 0.28 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                isHi ? 'आज के 3 शांत कदम' : 'Today’s three steps',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const Spacer(),
              Text(
                remaining == 0
                    ? (isHi ? 'पूर्ण' : 'Complete')
                    : (isHi ? '$remaining बाकी' : '$remaining left'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: remaining == 0 ? amber : primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 280),
              curve: const Cubic(0.23, 1.0, 0.32, 1.0),
              tween: Tween<double>(end: barValue),
              builder: (BuildContext context, double v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: primary.withValues(alpha: 0.14),
                color: remaining == 0 ? amber : primary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...steps.map((step) {
            final bool checked = done.contains(step.key);
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onToggleStep(step.key),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  children: <Widget>[
                    Icon(
                      checked ? Icons.check_circle_rounded : Icons.circle_outlined,
                      size: 20,
                      color: checked ? amber : muted.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        step.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: checked ? ink : muted,
                          decoration: checked ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    Text(step.mins, style: TextStyle(fontSize: 12, color: muted)),
                  ],
                ),
              ),
            );
          }),
          if (stamps.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: stamps.map((String ref) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.22 : 0.10),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.verified_outlined, size: 14, color: amber),
                      const SizedBox(width: 4),
                      Text(
                        ref,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }
}

String _friendlyCorpusTitle(HybridCorpusDoc doc, {required bool isHi}) {
  if (doc.source == 'catechism') {
    return doc.title;
  }
  final String numPart = doc.id.contains('-') ? doc.id.split('-').last : '';
  if (doc.source == 'sakshivani_hi' && numPart.isNotEmpty) {
    return isHi ? 'गीत $numPart · ${doc.title}' : 'Geet $numPart · ${doc.title}';
  }
  if (doc.source == 'durang_mundari' && numPart.isNotEmpty) {
    return isHi ? 'दुरंग $numPart · ${doc.title}' : 'Durang $numPart · ${doc.title}';
  }
  return doc.title;
}
