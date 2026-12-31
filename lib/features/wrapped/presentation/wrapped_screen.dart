import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/prayer_log.dart';
import '../../../data/models/reflection_entry.dart';
import '../../../services/session_tracker_service.dart';
import '../../journey/presentation/journey_tab.dart';
import '../../journey/presentation/journey_visualizations.dart';
import '../../../shared/widgets/error_boundary.dart';

/// 3-card shareable "Sakshi Vani Wrapped" story built from real local data:
/// 1. Achievement — what the user actually did
/// 2. Rhythm      — honest personal pattern & time-of-day window
/// 3. Identity    — calm devotional archetype derived from real habits
class WrappedScreen extends ConsumerStatefulWidget {
  const WrappedScreen({super.key});

  @override
  ConsumerState<WrappedScreen> createState() => _WrappedScreenState();
}

class _WrappedScreenState extends ConsumerState<WrappedScreen> {
  final PageController _pageController = PageController();
  final List<GlobalKey> _cardKeys = List<GlobalKey>.generate(3, (_) => GlobalKey());
  int _index = 0;
  bool _exporting = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _shareCurrentCard() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    HapticFeedback.lightImpact();

    try {
      final RenderRepaintBoundary? boundary =
          _cardKeys[_index].currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Card preview is not ready yet.');
      }
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Could not encode PNG.');
      }

      final Directory dir = await getTemporaryDirectory();
      final File out = File(
        p.join(dir.path, 'sakshivani_wrapped_${_index + 1}_${DateTime.now().millisecondsSinceEpoch}.png'),
      );
      await out.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      await Share.shareXFiles(
        <XFile>[XFile(out.path, mimeType: 'image/png')],
        text: 'My Sakshi Vani journey · साक्षी वाणी',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e, fallback: 'Could not share card. Please try again.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<PrayerLog>> prayerLogs = ref.watch(prayerLogsProvider);
    final AsyncValue<List<ReflectionEntry>> reflections = ref.watch(reflectionsProvider);
    final AsyncValue<List<DateTime>> planDates = ref.watch(journeyPlanDatesProvider);
    final AsyncValue<List<Map<String, dynamic>>> bibleHistory = ref.watch(journeyBibleHistoryProvider);
    final AsyncValue<SessionSummary> sessionSummary = ref.watch(journeySessionSummaryProvider);

    final bool loading = prayerLogs.isLoading ||
        reflections.isLoading ||
        planDates.isLoading ||
        sessionSummary.isLoading;

    if (loading) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: const Scaffold(
          backgroundColor: Color(0xFF1A1210),
          body: Center(child: CircularProgressIndicator(color: Color(0xFFE39E84))),
        ),
      );
    }

    final List<PrayerLog> prayers = prayerLogs.valueOrNull ?? const <PrayerLog>[];
    final List<ReflectionEntry> reflects = reflections.valueOrNull ?? const <ReflectionEntry>[];
    final List<DateTime> plans = planDates.valueOrNull ?? const <DateTime>[];
    final List<Map<String, dynamic>> chapters = bibleHistory.valueOrNull ?? const <Map<String, dynamic>>[];
    final SessionSummary summary = sessionSummary.valueOrNull ??
        const SessionSummary(
          dailySeconds: <String, int>{},
          totalSeconds: 0,
          weekSeconds: 0,
          todaySeconds: 0,
          sessionCount: 0,
          morningSeconds: 0,
          afternoonSeconds: 0,
          eveningSeconds: 0,
          nightSeconds: 0,
        );

    final DateFormat iso = DateFormat('yyyy-MM-dd');
    final Set<String> activeDates = <String>{
      for (final PrayerLog p in prayers) p.dateIso,
      for (final DateTime d in plans) iso.format(d),
      for (final MapEntry<String, int> e in summary.dailySeconds.entries)
        if (e.value >= 30) e.key,
    };
    final RhythmInsights insights = RhythmInsights.compute(activeDates);
    final int totalPrayers = prayers.fold<int>(0, (int a, PrayerLog p) => a + p.count);
    final _Identity identity = _Identity.fromData(
      summary: summary,
      reflectionCount: reflects.length,
    );

    final List<Widget> cards = <Widget>[
      _AchievementCard(
        totalPrayers: totalPrayers,
        chaptersRead: chapters.length,
        planDays: plans.length,
        reflectionCount: reflects.length,
        totalSeconds: summary.totalSeconds,
      ),
      _RhythmCard(
        insights: insights,
        summary: summary,
      ),
      _IdentityCard(
        identity: identity,
        insights: insights,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: const Color(0xFF1A1210),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top story progress bars + close button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Row(
                      children: List<Widget>.generate(3, (int i) {
                        return Expanded(
                          child: Container(
                            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                            height: 3.5,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              color: i <= _index
                                  ? const Color(0xFFE39E84)
                                  : Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            // Swipeable 9:16 story cards
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: cards.length,
                onPageChanged: (int i) => setState(() => _index = i),
                itemBuilder: (BuildContext context, int i) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      child: AspectRatio(
                        aspectRatio: 9 / 16,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: RepaintBoundary(
                            key: _cardKeys[i],
                            child: cards[i],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // Share + Prev/Next controls
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: Row(
                children: <Widget>[
                  if (_index > 0)
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _pageController.previousPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      ),
                      icon: const Icon(Icons.arrow_back),
                    )
                  else
                    const SizedBox(width: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF93452B),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: _exporting ? null : _shareCurrentCard,
                      icon: _exporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.ios_share_outlined, size: 18),
                      label: Text(_exporting ? 'Preparing…' : 'Share this card'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (_index < 2)
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _pageController.nextPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      ),
                      icon: const Icon(Icons.arrow_forward),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({
    required this.totalPrayers,
    required this.chaptersRead,
    required this.planDays,
    required this.reflectionCount,
    required this.totalSeconds,
  });

  final int totalPrayers;
  final int chaptersRead;
  final int planDays;
  final int reflectionCount;
  final int totalSeconds;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF9E4B2E), Color(0xFF4D1E10)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.35),
                radius: 0.85,
                colors: <Color>[
                  const Color(0xFFE39E84).withValues(alpha: 0.28),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Image.asset('assets/3d-icons/prayer_hands.webp', width: 32, height: 32),
                    const SizedBox(width: 10),
                    const Text(
                      'WHAT YOU GAVE TIME TO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        color: Color(0xFFF5D5C4),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  SessionSummary.formatDuration(totalSeconds),
                  style: const TextStyle(
                    fontFamily: AppTheme.headlineFont,
                    fontSize: 52,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFFFDF7F2),
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'spent in scripture, hymns & quiet prayer',
                  style: TextStyle(fontSize: 14, color: Color(0xFFF5D5C4), height: 1.4),
                ),
                const SizedBox(height: 28),
                _statLine('$totalPrayers', 'prayers recorded'),
                const SizedBox(height: 10),
                _statLine('$chaptersRead', 'Bible chapters visited'),
                const SizedBox(height: 10),
                _statLine('$planDays', 'reading plan days completed'),
                const SizedBox(height: 10),
                _statLine('$reflectionCount', 'reflections saved'),
                const Spacer(),
                const Text(
                  'साक्षी वाणी · My Journey',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFFEBD2C4), letterSpacing: 0.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statLine(String value, String label) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        SizedBox(
          width: 48,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFFFDF7F2),
            ),
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, color: Color(0xFFF5D5C4)),
        ),
      ],
    );
  }
}

class _RhythmCard extends StatelessWidget {
  const _RhythmCard({
    required this.insights,
    required this.summary,
  });

  final RhythmInsights insights;
  final SessionSummary summary;

  String _peakWindow() {
    final List<(String, int)> windows = <(String, int)>[
      ('Morning', summary.morningSeconds),
      ('Afternoon', summary.afternoonSeconds),
      ('Evening', summary.eveningSeconds),
      ('Night', summary.nightSeconds),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    if (windows.first.$2 == 0) return 'Any quiet hour';
    return windows.first.$1;
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFFDF7F2), Color(0xFFEBDBD0)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Image.asset('assets/3d-icons/holy_bible.webp', width: 32, height: 32),
                const SizedBox(width: 10),
                const Text(
                  'YOUR RHYTHM',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: Color(0xFF93452B),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              '${insights.activeDays30} of 30 days',
              style: const TextStyle(
                fontFamily: AppTheme.headlineFont,
                fontSize: 40,
                fontStyle: FontStyle.italic,
                color: Color(0xFF2D1A0E),
                height: 1.05,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'you returned to scripture and prayer this month',
              style: TextStyle(fontSize: 14, color: Color(0xFF6B3D25), height: 1.4),
            ),
            const SizedBox(height: 28),
            _row('Peak hour', _peakWindow()),
            const Divider(height: 22, color: Color(0x2293452B)),
            _row('Longest steady run', '${insights.longestRun} days'),
            const Divider(height: 22, color: Color(0x2293452B)),
            _row('Rest days taken', '${insights.breaksTaken30} days'),
            const Divider(height: 22, color: Color(0x2293452B)),
            _row('Grace recoveries', '${insights.graceRecoveries30} times'),
            const Spacer(),
            const Text(
              'साक्षी वाणी · Grace over perfection',
              style: TextStyle(fontSize: 11.5, color: Color(0xFF8C624D), letterSpacing: 0.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 13.5, color: Color(0xFF6B3D25))),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF93452B),
          ),
        ),
      ],
    );
  }
}

class _Identity {
  const _Identity({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  static _Identity fromData({
    required SessionSummary summary,
    required int reflectionCount,
  }) {
    final int total = summary.morningSeconds +
        summary.afternoonSeconds +
        summary.eveningSeconds +
        summary.nightSeconds;
    if (reflectionCount >= 5) {
      return const _Identity(
        title: 'Reflective Journaler',
        subtitle: 'You turn what you read into words worth keeping.',
      );
    }
    if (total > 0 && summary.morningSeconds / total >= 0.45) {
      return const _Identity(
        title: 'Dawn Reader',
        subtitle: 'You meet the day with scripture before the noise begins.',
      );
    }
    if (total > 0 && (summary.eveningSeconds + summary.nightSeconds) / total >= 0.45) {
      return const _Identity(
        title: 'Evening Pilgrim',
        subtitle: 'You close the day in prayer and stillness.',
      );
    }
    return const _Identity(
      title: 'Steady Seeker',
      subtitle: 'Quiet consistency, one verse and prayer at a time.',
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.identity,
    required this.insights,
  });

  final _Identity identity;
  final RhythmInsights insights;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF2E201B), Color(0xFF150E0C)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.1),
                radius: 0.78,
                colors: <Color>[
                  const Color(0xFFE39E84).withValues(alpha: 0.24),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: <Widget>[
                const Spacer(),
                Image.asset('assets/3d-icons/dove_bird.webp', width: 52, height: 52),
                const SizedBox(height: 18),
                const Text(
                  'YOUR DEVOTIONAL RHYTHM',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    color: Color(0xFFE39E84),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  identity.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.headlineFont,
                    fontSize: 38,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFFFDF7F2),
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  identity.subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFFD9C7BC),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  width: 36,
                  height: 1.5,
                  color: const Color(0xFFE39E84).withValues(alpha: 0.6),
                ),
                const SizedBox(height: 16),
                Text(
                  '${insights.longestRun}-day best stretch · ${insights.activeDays30} active days',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE39E84),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                const Text(
                  'साक्षी वाणी · Sakshi Vani',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFFB5A196), letterSpacing: 0.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
