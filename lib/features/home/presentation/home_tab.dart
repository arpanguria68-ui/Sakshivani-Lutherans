import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../data/models/bible_verse.dart';
import '../../../data/repositories/planner_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../auth/domain/auth_state.dart';
import '../../learn/data/companion_repository.dart';
import '../../onboarding/presentation/widgets/awassi_sheep_mascot.dart';
import '../domain/verse_background_settings.dart';
import '../../planner/domain/reading_plan.dart';
import '../../planner/presentation/planner_screen.dart';
import '../../share/presentation/verse_share_sheet.dart';
import '../../weather/presentation/weather_card.dart';
import '../../../services/church_courtesy_service.dart';
import '../../../shared/widgets/ad_banner.dart';
import '../../../shared/widgets/editorial.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/sakshi_openrive_elements.dart';
import '../../../shared/widgets/section_heading.dart';

class HomeTab extends ConsumerStatefulWidget {
  const HomeTab({super.key});

  @override
  ConsumerState<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends ConsumerState<HomeTab> {
  bool _checkedCourtesyPrompt = false;
  bool _syncNudgeDismissed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedCourtesyPrompt) {
      return;
    }
    _checkedCourtesyPrompt = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkCourtesyPrompt();
    });
  }

  Future<void> _checkCourtesyPrompt() async {
    final ChurchCourtesyService service = ref.read(churchCourtesyServiceProvider);
    final bool shouldPrompt = await service.shouldPromptNow();
    if (!mounted || !shouldPrompt) {
      return;
    }

    final String? action = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Worship Courtesy'),
          content: const Text(
            'Service may be in progress. Would you like Sakshi Vani to lower media volume?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop('snooze'),
              child: const Text('Not now'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop('settings'),
              child: const Text('Open DND settings'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop('lower'),
              child: const Text('Lower volume'),
            ),
          ],
        );
      },
    );

    switch (action) {
      case 'lower':
        await service.lowerVolumeForService();
        await service.snoozePrompt(const Duration(hours: 2));
        break;
      case 'settings':
        await service.openDoNotDisturbSettings();
        await service.snoozePrompt(const Duration(hours: 2));
        break;
      case 'snooze':
        await service.snoozePrompt(const Duration(hours: 2));
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<BibleVerse?>>(dailyVerseProvider, (AsyncValue<BibleVerse?>? previous, AsyncValue<BibleVerse?> next) {
      final BibleVerse? verse = next.valueOrNull;
      if (verse != null) {
        ref.read(analyticsServiceProvider).logDailyVerseViewed(reference: verse.reference);
      }
    });
    final AsyncValue<BibleVerse?> dailyVerse = ref.watch(dailyVerseProvider);
    final VerseBackgroundSettings bgSettings = ref.watch(verseBackgroundControllerProvider);
    final AsyncValue<ProgressStats> stats = ref.watch(progressStatsProvider);
    final AsyncValue<ActivePlan?> activePlan = ref.watch(activePlanProvider);
    final AuthState authState = ref.watch(authControllerProvider);
    final CompanionState companion = ref.watch(companionControllerProvider);
    final AppStrings s = ref.watch(appStringsProvider);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return SafeArea(
      child: ListView(
        key: const PageStorageKey<String>('home_tab_scroll'),
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 120),
        children: <Widget>[
          // ── Hero verse plate ──────────────────────────────────────────
          dailyVerse.when(
            loading: () => VerseHeroSkeleton(caption: s.bibleDownloading),
            error: (_, _) => const SizedBox.shrink(),
            data: (BibleVerse? verse) {
              if (verse == null) {
                return AspectRatio(
                  aspectRatio: 21 / 12,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Icon(Icons.cloud_download_outlined, size: 36),
                          const SizedBox(height: 12),
                          Text(
                            s.dailyVerseError,
                            textAlign: TextAlign.center,
                            style: text.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => context.go('/tab/bible'),
                            child: Text(s.retryInBibleTab),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
              final ProgressStats? st = stats.valueOrNull;
              final double glow = st == null
                  ? 0.28
                  : (0.28 + (st.isTodayLogged ? 0.24 : 0.0) + (st.currentStreak.clamp(0, 14) * 0.02))
                      .clamp(0.28, 0.85);
              return VersePlate(
                eyebrow: s.todaysVerse,
                quote: verse.text,
                onTap: () => context.go('/tab/bible'),
                accentSrc: 'assets/3d-icons/dove_bird.webp',
                backgroundSrc: bgSettings.resolve(DateTime.now()),
                glowIntensity: glow,
              );
            },
          ),
          dailyVerse.maybeWhen(
            data: (BibleVerse? verse) {
              if (verse == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        verse.reference,
                        style: text.labelMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: s.shareStatusTooltip,
                      onPressed: () async {
                        final BibleVerse? alt = await ref
                            .read(bibleRepositoryProvider)
                            .getCounterpartVerse(verse);
                        if (!context.mounted) return;
                        showVerseShareSheet(
                          context,
                          quote: verse.text,
                          secondaryQuote: alt?.text,
                          reference: verse.reference,
                          backgroundAsset: bgSettings.resolve(DateTime.now()),
                        );
                      },
                      icon: const Icon(Icons.share_outlined, size: 18),
                    ),
                    IconButton(
                      tooltip: s.favoriteTooltip,
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        final ScaffoldMessengerState messenger =
                            ScaffoldMessenger.of(context);
                        await ref.read(favoritesRepositoryProvider).toggleFavorite(
                              itemType: 'verse',
                              itemRef: verse.id,
                            );
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(content: Text(s.verseSavedMsg)),
                        );
                      },
                      icon: const Icon(Icons.favorite_border, size: 18),
                    ),
                  ],
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // ── Greeting + progress ──────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _editorialDateLabel(DateTime.now(), isHi: s.isHi),
                            style: text.headlineSmall?.copyWith(
                              fontStyle: s.isHi ? FontStyle.normal : FontStyle.italic,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    activePlan.maybeWhen(
                      data: (ActivePlan? plan) {
                        if (plan == null) return const SizedBox.shrink();
                        final ReadingPlan rp = ReadingPlans.build(plan.planKey);
                        final int day = PlannerRepository.currentDayIndex(plan.startDate)
                            .clamp(0, rp.totalDays - 1);
                        final int remaining = (rp.totalDays - (day + 1)).clamp(0, rp.totalDays);
                        final double rawProgress =
                            rp.totalDays == 0 ? 0 : (day + 1) / rp.totalDays;
                        final double progress = rawProgress < 0.08 ? 0.08 : rawProgress;
                        final String valueLabel = remaining == 0
                            ? s.doneLabel
                            : (rawProgress >= 0.5 ? s.leftLabel(remaining) : '${(rawProgress * 100).round()}%');
                        return Expanded(
                          flex: 2,
                          child: ThinProgressLine(
                            label: s.readingProgress,
                            value: progress,
                            valueLabel: valueLabel,
                          ),
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                stats.maybeWhen(
                  data: (ProgressStats value) => _DailyDevotionCard(
                    stats: value,
                    strings: s,
                    onMarkPrayed: () async {
                      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
                      HapticFeedback.lightImpact();
                      await ref.read(progressRepositoryProvider).upsertPrayerLog(
                            date: DateTime.now(),
                            count: 1,
                            notes: 'Daily devotion',
                          );
                      await ref.read(companionControllerProvider.notifier).recordPrayerLogged();
                      await ref.read(analyticsServiceProvider).logPrayerLogged(count: 1);
                      await ref.read(notificationServiceProvider).requestPermissionIfNeeded();
                      ref.invalidate(progressStatsProvider);
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(s.prayerRecordedMsg)),
                      );
                    },
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
                const SizedBox(height: 12),
                const _TodayReadingCard(),
                const SizedBox(height: 12),
                const _WeeklySundayCard(),
              ],
            ),
          ),

          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SectionHeading(title: s.quickAccess),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BentoCard(
                        claySrc: 'assets/3d-icons/musical_note.webp',
                        title: s.songsBookTitle,
                        description: s.songsBookDesc,
                        footerLabel: s.songsFooter,
                        actionLabel: s.actionOpen,
                        onTap: () => context.go('/tab/songs'),
                        accent: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BentoCard(
                        claySrc: 'assets/3d-icons/holy_bible.webp',
                        title: s.catechismTitle,
                        description: s.catechismDesc,
                        footerLabel: s.catechismTitle,
                        actionLabel: s.actionStudy,
                        onTap: () => context.push('/catechism'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BentoCard(
                        claySrc: 'assets/3d-icons/journal_notebook.webp',
                        title: s.plannerTitle,
                        description: s.plannerDesc,
                        footerLabel: s.plannerFooter,
                        actionLabel: s.actionPlan,
                        onTap: () => context.push('/planner'),
                        accent: true,
                        iconColor: colors.secondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BentoCard(
                        claySrc: 'assets/3d-icons/christian_cross.webp',
                        title: s.quizTitle,
                        description: s.quizDesc,
                        footerLabel: s.quizFooter,
                        actionLabel: s.actionPlay,
                        onTap: () => context.push('/quiz'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SectionHeading(title: s.journeyHeading),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: stats.when(
              loading: () => const ContinuityStripSkeleton(),
              error: (_, _) => Text(s.progressUnavailable),
              data: (ProgressStats value) => _ContinuityStrip(
                stats: value,
                strings: s,
                onTap: () => context.go('/tab/journey'),
              ),
            ),
          ),
          stats.maybeWhen(
            data: (ProgressStats value) {
              final bool worthNudging = value.currentStreak >= 7 && !authState.isAuthenticated;
              if (!worthNudging || _syncNudgeDismissed) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _SyncNudgeCard(
                  streak: value.currentStreak,
                  strings: s,
                  onSignIn: () => context.push('/auth'),
                  onDismiss: () => setState(() => _syncNudgeDismissed = true),
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GlassCard(
              onTap: () => context.push('/learn'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  AwassiSheepMascot(
                    mood: companion.isRestingToday(DateTime.now())
                        ? SheepMood.sleep
                        : SheepMood.idle,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                s.isHi ? 'सीखें' : 'Learn',
                                style: text.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 13,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${companion.sparks}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: colors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.isHi
                              ? '${companion.stageTitle(isHi: true)} — दिन ${companion.day7BridgeCount}/7'
                              : '${companion.stageTitle(isHi: false)} — Day ${companion.day7BridgeCount}/7',
                          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GlassCard(
              onTap: () => context.push('/favorites'),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: <Widget>[
                  Icon(Icons.favorite_outline, size: 20, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(s.savedVersesAndSongs, style: text.titleMedium),
                  ),
                  Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: WeatherCard(),
          ),
          const SizedBox(height: 16),
          const AdBannerWidget(),
        ],
      ),
    );
  }
}

final FutureProvider<BibleVerse?> dailyVerseProvider =
    FutureProvider<BibleVerse?>((FutureProviderRef<BibleVerse?> ref) async {
  try {
    await ref.watch(bibleAssetReadyProvider.future);
  } catch (_) {
    return null;
  }
  return ref.read(bibleRepositoryProvider).getDailyVerse(language: 'hi');
});

final FutureProvider<ProgressStats> progressStatsProvider =
    FutureProvider<ProgressStats>((FutureProviderRef<ProgressStats> ref) async {
  return ref.read(progressRepositoryProvider).getProgressStats();
});

class _TodayReadingCard extends ConsumerWidget {
  const _TodayReadingCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<ActivePlan?> active = ref.watch(activePlanProvider);
    final AppStrings s = ref.watch(appStringsProvider);
    final TextTheme text = Theme.of(context).textTheme;

    return active.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (ActivePlan? plan) {
        if (plan == null) {
          return GlassCard(
            onTap: () => context.push('/planner'),
            child: Row(
              children: <Widget>[
                const Icon(Icons.event_available_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(s.startReadingPlan,
                          style: text.titleMedium?.copyWith(fontStyle: FontStyle.italic)),
                      Text(s.startReadingPlanSub, style: text.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          );
        }
        final ReadingPlan rp = ReadingPlans.build(plan.planKey);
        final int day = PlannerRepository.currentDayIndex(plan.startDate)
            .clamp(0, rp.totalDays - 1);
        return GlassCard(
          onTap: () => context.push('/planner'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.event_available_outlined, size: 18),
                  const SizedBox(width: 6),
                  Text(s.todaysReadingDay(day + 1), style: text.titleMedium),
                ],
              ),
              const SizedBox(height: 6),
              Text(rp.days[day].label(s.isHi ? 'hi' : 'en'),
                  style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(rp.title, style: text.bodySmall),
            ],
          ),
        );
      },
    );
  }
}

/// A dismissible loss-aversion nudge: shown to anonymous/local-guest users
/// once their prayer streak is meaningful (7+ days) but not yet backed up
/// to the cloud. Dismissal is session-only (a plain [State] field, not
/// persisted) — it can reappear next app open rather than being silenced
/// forever after one tap, since the streak (and thus the risk of losing it)
/// keeps growing.
class _SyncNudgeCard extends StatelessWidget {
  const _SyncNudgeCard({
    required this.streak,
    required this.strings,
    required this.onSignIn,
    required this.onDismiss,
  });

  final int streak;
  final AppStrings strings;
  final VoidCallback onSignIn;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return GlassCard(
      child: Row(
        children: <Widget>[
          Icon(Icons.cloud_upload_outlined, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.syncNudgeTitle(streak),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  strings.syncNudgeSub,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(onPressed: onSignIn, child: Text(strings.signIn)),
          IconButton(
            tooltip: strings.dismiss,
            icon: const Icon(Icons.close, size: 18),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _WeeklySundayCard extends ConsumerWidget {
  const _WeeklySundayCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = ref.watch(appStringsProvider);
    final bool isSunday = DateTime.now().weekday == DateTime.sunday;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              OpenRiveChurchSteeple(size: 38, sundayActive: isSunday),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSunday ? s.todayWorshipSetTitle : s.sundaySetTitle,
                  style: text.titleMedium,
                ),
              ),
              Text(
                isSunday ? s.sundayLabel : s.weeklyLabel,
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              ActionChip(
                avatar: const Icon(Icons.menu_book_outlined, size: 16),
                label: Text(s.isHi ? 'भजन संहिता 23' : 'Psalm 23'),
                onPressed: () => context.push('/bible/read/${s.isHi ? 'hi' : 'en'}/18/22'),
              ),
              ActionChip(
                avatar: const Icon(Icons.music_note_outlined, size: 16),
                label: Text(s.isHi ? 'गीत 1' : 'Geet 1'),
                onPressed: () => context.push('/song/sakshivani/1'),
              ),
              ActionChip(
                avatar: const Icon(Icons.auto_stories_outlined, size: 16),
                label: Text(s.catechismTitle),
                onPressed: () => context.push('/catechism'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyDevotionCard extends StatelessWidget {
  const _DailyDevotionCard({
    required this.stats,
    required this.strings,
    required this.onMarkPrayed,
  });

  final ProgressStats stats;
  final AppStrings strings;
  final VoidCallback onMarkPrayed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    if (stats.isTodayLogged) {
      return GlassCard(
        child: Row(
          children: <Widget>[
            Icon(Icons.check_circle_outline, color: colors.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(strings.devotionCompleteTitle, style: text.titleMedium),
                  Text(
                    strings.devotionCompleteSub,
                    style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      onTap: onMarkPrayed,
      child: Row(
        children: <Widget>[
          const OpenRiveEveningCandle(size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(strings.markPrayerTitle, style: text.titleMedium),
                Text(
                  strings.markPrayerSub(stats.currentStreak),
                  style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Icon(Icons.add_circle_outline, color: colors.primary),
        ],
      ),
    );
  }
}

String _editorialDateLabel(DateTime now, {required bool isHi}) {
  if (!isHi) {
    return DateFormat('EEEE, d MMMM').format(now);
  }
  const List<String> hiDays = <String>[
    'सोमवार',
    'मंगलवार',
    'बुधवार',
    'गुरुवार',
    'शुक्रवार',
    'शनिवार',
    'रविवार',
  ];
  const List<String> hiMonths = <String>[
    'जनवरी',
    'फ़रवरी',
    'मार्च',
    'अप्रैल',
    'मई',
    'जून',
    'जुलाई',
    'अगस्त',
    'सितंबर',
    'अक्टूबर',
    'नवंबर',
    'दिसंबर',
  ];
  return '${hiDays[now.weekday - 1]}, ${now.day} ${hiMonths[now.month - 1]}';
}

class _ContinuityStrip extends StatelessWidget {
  const _ContinuityStrip({
    required this.stats,
    required this.strings,
    required this.onTap,
  });

  final ProgressStats stats;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final String rhythmLabel = stats.graceDaysUsed > 0
        ? strings.graceDayActive
        : stats.isTodayLogged
            ? strings.loggedToday
            : strings.readyForToday;

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: <Widget>[
          Icon(Icons.auto_stories_outlined, size: 22, color: colors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.continuityTitle(stats.currentStreak, rhythmLabel),
                  style: text.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  strings.continuitySub(stats.totalPrayerCount, stats.totalPrayerDays),
                  style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
