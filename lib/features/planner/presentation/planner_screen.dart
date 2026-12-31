import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../data/repositories/planner_repository.dart';
import '../../home/presentation/home_tab.dart' show progressStatsProvider;
import '../../../shared/widgets/app_backdrop.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/sakshi_openrive_elements.dart';
import '../../../shared/widgets/section_heading.dart';
import '../domain/reading_plan.dart';
import 'streak_heatmap.dart';
import '../../../shared/widgets/error_boundary.dart';

final activePlanProvider = FutureProvider<ActivePlan?>((ref) async {
  return ref.read(plannerRepositoryProvider).getActivePlan();
});

final completedDaysProvider =
    FutureProvider.family<Set<int>, String>((ref, String planKey) async {
  return ref.read(plannerRepositoryProvider).getCompletedDays(planKey);
});

/// Union of reading-plan completion dates and prayer-log dates, for the heatmap.
final activityDatesProvider = FutureProvider<Set<DateTime>>((ref) async {
  final planner = ref.read(plannerRepositoryProvider);
  final dates = <DateTime>{...await planner.completionDates()};
  final logs = await ref.read(progressRepositoryProvider).getRecentPrayerLogs();
  for (final log in logs) {
    final d = DateTime.tryParse(log.dateIso);
    if (d != null) dates.add(DateTime(d.year, d.month, d.day));
  }
  return dates;
});

class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<ActivePlan?> active = ref.watch(activePlanProvider);
    final AppStrings s = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.plannerTitle)),
      body: AppBackdrop(
        child: SafeArea(
          child: active.when(
            loading: () => const PlannerCardSkeleton(),
            error: (Object e, StackTrace _) => Center(child: Text(friendlyErrorMessage(e, fallback: 'Could not load reading planner. Please try again.'))),
            data: (ActivePlan? plan) => plan == null
                ? _PlanPicker(ref: ref)
                : _ActivePlanView(ref: ref, active: plan),
          ),
        ),
      ),
    );
  }
}

class _PlanPicker extends StatelessWidget {
  const _PlanPicker({required this.ref});
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = ref.watch(appStringsProvider);
    final List<ReadingPlan> plans = ReadingPlans.summaries();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: <Widget>[
        Row(
          children: <Widget>[
            const OpenRiveCompassRose(size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: SectionHeading(
                title: s.chooseReadingPlan,
                subtitle: s.readingPlanSub,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...plans.map((ReadingPlan p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () async {
                  await ref.read(plannerRepositoryProvider).startPlan(p.key);
                  await ref.read(analyticsServiceProvider).logReadingPlanStarted(planKey: p.key);
                  ref.invalidate(activePlanProvider);
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(p.title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(p.subtitle),
                    const SizedBox(height: 4),
                    Text(s.planDaysCount(p.totalDays), style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}

class _ActivePlanView extends ConsumerWidget {
  const _ActivePlanView({required this.ref, required this.active});
  final WidgetRef ref;
  final ActivePlan active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ReadingPlan plan = ReadingPlans.build(active.planKey);
    final int today = PlannerRepository.currentDayIndex(active.startDate)
        .clamp(0, plan.totalDays - 1);
    final AsyncValue<Set<int>> completed = ref.watch(completedDaysProvider(active.planKey));
    final AsyncValue<Set<DateTime>> activity = ref.watch(activityDatesProvider);
    final Set<int> done = completed.value ?? <int>{};

    Future<void> toggle(int dayIndex, bool value) async {
      await ref.read(plannerRepositoryProvider).setDayDone(active.planKey, dayIndex, value);
      if (value) {
        HapticFeedback.lightImpact();
        await ref.read(progressRepositoryProvider).upsertPrayerLog(
              date: DateTime.now(),
              count: 1,
              notes: 'Reading plan · Day ${dayIndex + 1}',
            );
        await ref.read(analyticsServiceProvider).logReadingPlanDayCompleted(
              planKey: active.planKey,
              dayIndex: dayIndex,
            );
        await ref.read(notificationServiceProvider).requestPermissionIfNeeded();
        ref.invalidate(progressStatsProvider);
      }
      ref.invalidate(completedDaysProvider(active.planKey));
      ref.invalidate(activityDatesProvider);
    }

    final AppStrings s = ref.watch(appStringsProvider);
    final int remaining = (plan.totalDays - done.length).clamp(0, plan.totalDays);
    final bool pastHalf = done.length >= (plan.totalDays / 2);
    // Goal-gradient: never show a dead-empty bar (starting a plan is step 1).
    final double rawProgress = plan.totalDays == 0 ? 0 : done.length / plan.totalDays;
    final double progress = rawProgress == 0 ? 0.08 : rawProgress;
    final String progressLabel = remaining == 0
        ? s.completeLabel
        : (pastHalf
            ? s.daysToGo(remaining)
            : s.planProgressDays(done.length, plan.totalDays));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: SectionHeading(title: plan.title, subtitle: plan.subtitle)),
            TextButton(
              onPressed: () async {
                await ref.read(plannerRepositoryProvider).stopPlan();
                ref.invalidate(activePlanProvider);
              },
              child: Text(s.changeLabel),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(s.progressLabel, style: Theme.of(context).textTheme.titleMedium),
                  Text(progressLabel),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: progress, minHeight: 10),
              ),
              if (done.length >= plan.totalDays) ...<Widget>[
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Icon(Icons.check_circle_outline, size: 18, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.planCompleteNote,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ] else if (done.contains(today)) ...<Widget>[
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Icon(Icons.check_circle_outline, size: 18, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.todaysReadingDone,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(s.todayDayTitle(today + 1), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        _DayTile(
          day: plan.days[today],
          done: done.contains(today),
          highlight: true,
          s: s,
          onChanged: (bool v) => toggle(today, v),
        ),
        const SizedBox(height: 16),
        Text(s.comingUpLabel, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...List<Widget>.generate(
          (plan.totalDays - today - 1).clamp(0, 5),
          (int i) {
            final int idx = today + 1 + i;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _DayTile(
                day: plan.days[idx],
                done: done.contains(idx),
                highlight: false,
                s: s,
                onChanged: (bool v) => toggle(idx, v),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        Text(s.activityLabel, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        GlassCard(
          child: activity.when(
            loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator())),
            error: (_, __) => Text(s.couldNotLoadActivity),
            data: (Set<DateTime> dates) => StreakHeatmap(activeDates: dates),
          ),
        ),
      ],
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.day,
    required this.done,
    required this.highlight,
    required this.s,
    required this.onChanged,
  });

  final ReadingPlanDay day;
  final bool done;
  final bool highlight;
  final AppStrings s;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return GlassCard(
      child: Row(
        children: <Widget>[
          Checkbox(value: done, onChanged: (bool? v) => onChanged(v ?? false)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(s.dayLabel(day.dayIndex + 1),
                    style: Theme.of(context).textTheme.bodySmall),
                Text(
                  day.label(s.isHi ? 'hi' : 'en'),
                  style: TextStyle(
                    fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done ? colors.onSurfaceVariant : null,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: s.openBibleTooltip,
            icon: const Icon(Icons.menu_book),
            onPressed: () {
              if (day.chapters.isEmpty) {
                context.go('/tab/bible');
                return;
              }
              // ChapterRef.chapter is 1-based; the reader route/screen takes
              // a 0-based chapterIndex.
              final ChapterRef first = day.chapters.first;
              context.push('/bible/read/${s.isHi ? 'hi' : 'en'}/${first.bookIndex}/${first.chapter - 1}');
            },
          ),
        ],
      ),
    );
  }
}
