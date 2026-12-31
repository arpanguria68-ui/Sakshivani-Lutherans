import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../data/models/prayer_log.dart';
import '../../../data/models/reflection_entry.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../services/session_tracker_service.dart';
import '../../../shared/widgets/sakshi_openrive_elements.dart';
import '../../home/presentation/home_tab.dart';
import '../../learn/data/companion_repository.dart';
import 'journey_visualizations.dart';

/// Journey / progress dashboard — keeps the existing terracotta/cream palette
/// in Light Mode and warm espresso/terracotta equivalents in Dark Mode.
class _JColors {
  static const Color primary = Color(0xFF93452B);
  static const Color primaryDark = Color(0xFFE39E84);
  static const Color secondary = Color(0xFFC17D3C);
  static const Color bible = Color(0xFF4A6FA5);
  static const Color bibleDark = Color(0xFF8AB0E6);
  static const Color reflect = Color(0xFF76546A);
  static const Color reflectDark = Color(0xFFD1A4C1);
  static const Color cream = Color(0xFFFDF7F2);
  static const Color creamDeep = Color(0xFFEEDDD0);
  static const Color textDisplay = Color(0xFF2D1A0E);
  static const Color textMuted = Color(0xFF6B3D25);
  static const Color darkSurface = Color(0xFF2B1E19);
  static const Color darkSurfaceDeep = Color(0xFF201612);
  static const Color darkTextDisplay = Color(0xFFF4EAE2);
  static const Color darkTextMuted = Color(0xFFCBB6AA);
}

BoxDecoration _clayDecoration(BuildContext context, {double radius = 20}) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const <Color>[_JColors.darkSurface, _JColors.darkSurfaceDeep]
          : const <Color>[_JColors.cream, _JColors.creamDeep],
    ),
    borderRadius: BorderRadius.circular(radius),
    border: isDark ? Border.all(color: _JColors.primaryDark.withValues(alpha: 0.14)) : null,
    boxShadow: isDark
        ? <BoxShadow>[
            BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 5)),
          ]
        : <BoxShadow>[
            BoxShadow(color: _JColors.primary.withValues(alpha: 0.18), blurRadius: 16, offset: const Offset(6, 6)),
            BoxShadow(color: Colors.white.withValues(alpha: 0.84), blurRadius: 10, offset: const Offset(-4, -4)),
          ],
  );
}

class JourneyTab extends ConsumerStatefulWidget {
  const JourneyTab({super.key});

  @override
  ConsumerState<JourneyTab> createState() => _JourneyTabState();
}

class _JourneyTabState extends ConsumerState<JourneyTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ProgressStats> stats = ref.watch(progressStatsProvider);
    final AsyncValue<List<PrayerLog>> prayerLogs = ref.watch(prayerLogsProvider);
    final AsyncValue<List<ReflectionEntry>> reflections = ref.watch(reflectionsProvider);
    final AsyncValue<List<DateTime>> planDates = ref.watch(journeyPlanDatesProvider);
    final AsyncValue<List<Map<String, dynamic>>> bibleHistory = ref.watch(journeyBibleHistoryProvider);
    final AsyncValue<SessionSummary> sessionSummary = ref.watch(journeySessionSummaryProvider);
    final CompanionState companion = ref.watch(companionControllerProvider);
    final AppStrings s = ref.watch(appStringsProvider);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final DateFormat iso = DateFormat('yyyy-MM-dd');
    final Set<String> activeDates = <String>{
      for (final PrayerLog p in prayerLogs.valueOrNull ?? const <PrayerLog>[]) p.dateIso,
      for (final DateTime d in planDates.valueOrNull ?? const <DateTime>[]) iso.format(d),
      for (final MapEntry<String, int> e in (sessionSummary.valueOrNull?.dailySeconds ?? const <String, int>{}).entries)
        if (e.value >= 30) e.key,
    };
    final RhythmInsights insights = RhythmInsights.compute(activeDates);

    return SafeArea(
      child: ListView(
        key: const PageStorageKey<String>('journey_tab_scroll'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: <Widget>[
          _StreakBanner(stats: stats, strings: s),
          const SizedBox(height: 10),
          _MomentumEffortStrip(companion: companion, isHi: s.isHi),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _QuickLogButton(
                  label: s.addPrayer,
                  icon: Icons.self_improvement_outlined,
                  onTap: () => _openPrayerLogDialog(context, ref, s),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickLogButton(
                  label: s.addReflection,
                  icon: Icons.edit_note_outlined,
                  onTap: () => _openReflectionDialog(context, ref, s),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => context.push('/wrapped'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: _clayDecoration(context, radius: 18),
                child: Row(
                  children: <Widget>[
                    const OpenRiveCompassRose(size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.wrappedBannerTitle,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? _JColors.darkTextDisplay : _JColors.textDisplay,
                            ),
                          ),
                          Text(
                            s.wrappedBannerSub,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark ? _JColors.darkTextMuted : _JColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: isDark ? _JColors.primaryDark : _JColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Builder(
            builder: (BuildContext context) {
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
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _SectionLabel(s.sectionTimeAndBreaks),
                  RhythmRingCard(summary: summary, insights: insights, strings: s),
                  const SizedBox(height: 12),
                  ThirtyDayHeatmap(
                    activeDates: activeDates,
                    dailySeconds: summary.dailySeconds,
                    insights: insights,
                    strings: s,
                  ),
                  const SizedBox(height: 12),
                  TimeOfDayBreakdownCard(summary: summary, strings: s),
                ],
              );
            },
          ),
          _SectionLabel(s.sectionThisMonth),
          _StatsGrid(
            prayerLogs: prayerLogs,
            reflections: reflections,
            planDates: planDates,
            bibleHistory: bibleHistory,
            strings: s,
          ),
          _SectionLabel(s.sectionLast7Days),
          _WeekChart(prayerLogs: prayerLogs, reflections: reflections, strings: s),
          Row(
            children: <Widget>[
              Expanded(child: _SectionLabel(s.sectionRecentActivity)),
              TextButton.icon(
                onPressed: () => _exportJournal(context, ref, prayerLogs, reflections, s),
                icon: Icon(Icons.download_outlined, size: 16, color: isDark ? _JColors.primaryDark : _JColors.primary),
                label: Text(
                  s.exportLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? _JColors.primaryDark : _JColors.primary,
                  ),
                ),
              ),
            ],
          ),
          TextField(
            controller: _searchController,
            onChanged: (String v) => setState(() => _query = v.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: s.searchJournalHint,
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
          const SizedBox(height: 12),
          _ActivityFeed(
            prayerLogs: prayerLogs,
            reflections: reflections,
            query: _query,
            strings: s,
            onEditReflection: (ReflectionEntry r) => _openReflectionDialog(context, ref, s, existing: r),
          ),
        ],
      ),
    );
  }

  Future<void> _exportJournal(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<PrayerLog>> prayerLogs,
    AsyncValue<List<ReflectionEntry>> reflections,
    AppStrings s,
  ) async {
    final List<PrayerLog> prayers = prayerLogs.maybeWhen(data: (List<PrayerLog> v) => v, orElse: () => const <PrayerLog>[]);
    final List<ReflectionEntry> reflects = reflections.maybeWhen(data: (List<ReflectionEntry> v) => v, orElse: () => const <ReflectionEntry>[]);

    if (prayers.isEmpty && reflects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.noExportData)),
      );
      return;
    }

    final StringBuffer buf = StringBuffer()..writeln('Sakshi Vani — Personal Journal Export\n');
    if (prayers.isNotEmpty) {
      buf.writeln('=== Prayers ===');
      for (final PrayerLog p in prayers) {
        buf.writeln('${p.dateIso}: ${p.count} prayer(s)${p.notes.isNotEmpty ? ' — ${p.notes}' : ''}');
      }
      buf.writeln();
    }
    if (reflects.isNotEmpty) {
      buf.writeln('=== Reflections ===');
      for (final ReflectionEntry r in reflects) {
        final String date = r.dateIso.split('T').first;
        buf.writeln('$date${r.verse.isNotEmpty ? ' (${r.verse})' : ''}: ${r.text}');
      }
    }

    await Share.share(buf.toString(), subject: 'Sakshi Vani Journal Export');
    await ref.read(analyticsServiceProvider).logJournalExported(count: prayers.length + reflects.length);
  }

  Future<void> _openPrayerLogDialog(BuildContext context, WidgetRef ref, AppStrings s) async {
    final TextEditingController countController = TextEditingController(text: '1');
    final TextEditingController notesController = TextEditingController();
    final bool? submit = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(s.todayPrayerDialogTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: countController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: s.prayerCountLabel),
              ),
              const SizedBox(height: 8),
              Semantics(
                label: s.notesLabel,
                textField: true,
                child: TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: s.notesLabel,
                    hintText: s.notesLabel,
                  ),
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(s.cancel)),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(s.save)),
          ],
        );
      },
    );

    if (submit != true) {
      return;
    }

    final int count = int.tryParse(countController.text) ?? 1;
    await ref.read(progressRepositoryProvider).upsertPrayerLog(
          date: DateTime.now(),
          count: count,
          notes: notesController.text.trim(),
        );
    await ref.read(companionControllerProvider.notifier).recordPrayerLogged();
    await ref.read(analyticsServiceProvider).logPrayerLogged(count: count);
    await ref.read(notificationServiceProvider).requestPermissionIfNeeded();
    ref.invalidate(prayerLogsProvider);
    ref.invalidate(progressStatsProvider);
  }

  Future<void> _openReflectionDialog(
    BuildContext context,
    WidgetRef ref,
    AppStrings s, {
    ReflectionEntry? existing,
  }) async {
    final TextEditingController verseController = TextEditingController(text: existing?.verse ?? '');
    final TextEditingController textController = TextEditingController(text: existing?.text ?? '');
    bool isPrivate = existing?.isPrivate ?? true;

    final bool? submit = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return AlertDialog(
              title: Text(existing == null ? s.newReflectionTitle : s.editReflectionTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: verseController,
                    decoration: InputDecoration(labelText: s.verseRefLabel),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: textController,
                    maxLines: 4,
                    decoration: InputDecoration(labelText: s.reflectionTextLabel),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    value: isPrivate,
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.privateReflectionLabel),
                    onChanged: (bool value) => setState(() => isPrivate = value),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(s.cancel)),
                FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(s.save)),
              ],
            );
          },
        );
      },
    );

    if (submit != true) {
      return;
    }

    if (existing == null) {
      await ref.read(reflectionRepositoryProvider).addReflection(
            text: textController.text.trim(),
            verse: verseController.text.trim(),
            isPrivate: isPrivate,
          );
      await ref.read(analyticsServiceProvider).logReflectionSaved(isPrivate: isPrivate);
      await ref.read(notificationServiceProvider).requestPermissionIfNeeded();
    } else {
      await ref.read(reflectionRepositoryProvider).updateReflection(
            id: existing.id,
            text: textController.text.trim(),
            verse: verseController.text.trim(),
            isPrivate: isPrivate,
          );
    }
    ref.invalidate(reflectionsProvider);
  }
}

// ── Continuity banner ──────────────────────────────────────────────────────

class _StreakBanner extends StatelessWidget {
  const _StreakBanner({required this.stats, required this.strings});

  final AsyncValue<ProgressStats> stats;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final ProgressStats? data = stats.valueOrNull;
    final int streak = data?.currentStreak ?? 0;
    final int graceUsed = data?.graceDaysUsed ?? 0;
    final bool isTodayLogged = data?.isTodayLogged ?? false;

    final String badge = graceUsed > 0
        ? strings.graceDayActive
        : switch (streak) {
            >= 30 => strings.oneMonthSteady,
            >= 14 => strings.twoWeeksSteady,
            >= 7 => strings.oneWeekSteady,
            >= 3 => strings.buildingRhythm,
            > 0 => isTodayLogged ? strings.loggedToday : strings.logTodayToContinue,
            _ => strings.beginToday,
          };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[_JColors.primary, _JColors.secondary],
        ),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.auto_stories_outlined, size: 30, color: Colors.white),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('$streak',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
              Text(strings.daysOfPrayerLabel(streak),
                  style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85))),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickLogButton extends StatelessWidget {
  const _QuickLogButton({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = isDark ? _JColors.darkSurface : _JColors.creamDeep;
    final Color fg = isDark ? _JColors.primaryDark : _JColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(100),
            border: isDark ? Border.all(color: fg.withValues(alpha: 0.18)) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          color: isDark ? _JColors.darkTextMuted : _JColors.textMuted,
        ),
      ),
    );
  }
}

// ── Stats grid ──────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({
    required this.prayerLogs,
    required this.reflections,
    required this.planDates,
    required this.bibleHistory,
    required this.strings,
  });

  final AsyncValue<List<PrayerLog>> prayerLogs;
  final AsyncValue<List<ReflectionEntry>> reflections;
  final AsyncValue<List<DateTime>> planDates;
  final AsyncValue<List<Map<String, dynamic>>> bibleHistory;
  final AppStrings strings;

  bool _isThisMonth(DateTime d) {
    final DateTime now = DateTime.now();
    return d.year == now.year && d.month == now.month;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<PrayerLog> prayers = prayerLogs.maybeWhen(data: (List<PrayerLog> v) => v, orElse: () => const <PrayerLog>[]);
    final List<ReflectionEntry> reflects = reflections.maybeWhen(data: (List<ReflectionEntry> v) => v, orElse: () => const <ReflectionEntry>[]);
    final List<DateTime> completedPlanDates = planDates.maybeWhen(data: (List<DateTime> v) => v, orElse: () => const <DateTime>[]);
    final List<Map<String, dynamic>> history = bibleHistory.maybeWhen(data: (List<Map<String, dynamic>> v) => v, orElse: () => const <Map<String, dynamic>>[]);

    final int prayerMonth = prayers.where((PrayerLog p) => _isThisMonth(DateTime.tryParse(p.dateIso) ?? DateTime(2000))).length;
    final int reflectMonth = reflects.where((ReflectionEntry r) => _isThisMonth(DateTime.tryParse(r.dateIso) ?? DateTime(2000))).length;
    final int planMonth = completedPlanDates.where(_isThisMonth).length;
    final int chaptersMonth = history.where((Map<String, dynamic> e) {
      final DateTime? ts = DateTime.tryParse(e['ts'] as String? ?? '');
      return ts != null && _isThisMonth(ts);
    }).length;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: <Widget>[
        _StatCard(
          asset: 'assets/3d-icons/prayer_hands.webp',
          tint: isDark ? _JColors.primaryDark : _JColors.primary,
          value: '$prayerMonth',
          label: strings.statPrayers,
          sub: strings.totalSuffix(prayers.length),
        ),
        _StatCard(
          asset: 'assets/3d-icons/holy_bible.webp',
          tint: isDark ? _JColors.bibleDark : _JColors.bible,
          value: '$chaptersMonth',
          label: strings.statBibleChapters,
          sub: strings.recentSuffix(history.length),
        ),
        _StatCard(
          asset: 'assets/3d-icons/lutheran_church.webp',
          tint: _JColors.secondary,
          value: '$planMonth',
          label: strings.statPlanDays,
          sub: strings.totalSuffix(completedPlanDates.length),
        ),
        _StatCard(
          asset: 'assets/3d-icons/journal_notebook.webp',
          tint: isDark ? _JColors.reflectDark : _JColors.reflect,
          value: '$reflectMonth',
          label: strings.statReflections,
          sub: strings.totalSuffix(reflects.length),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.asset,
    required this.tint,
    required this.value,
    required this.label,
    required this.sub,
  });

  final String asset;
  final Color tint;
  final String value;
  final String label;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color muted = isDark ? _JColors.darkTextMuted : _JColors.textMuted;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _clayDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: isDark ? 0.18 : 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Image.asset(asset, fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(Icons.circle, color: tint, size: 18)),
            ),
          ),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: tint, height: 1)),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 12, color: muted, fontWeight: FontWeight.w500)),
          Text(sub, style: TextStyle(fontSize: 11, color: muted.withValues(alpha: 0.78))),
        ],
      ),
    );
  }
}

// ── 7-day chart ───────────────────────────────────────────────────────────

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.prayerLogs, required this.reflections, required this.strings});

  final AsyncValue<List<PrayerLog>> prayerLogs;
  final AsyncValue<List<ReflectionEntry>> reflections;
  final AppStrings strings;

  static const List<String> _dayLabels = <String>['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color displayColor = isDark ? _JColors.darkTextDisplay : _JColors.textDisplay;
    final Color mutedColor = isDark ? _JColors.darkTextMuted : _JColors.textMuted;
    final Color prayColor = isDark ? _JColors.primaryDark : _JColors.primary;
    final Color reflectColor = isDark ? _JColors.reflectDark : _JColors.reflect;

    final List<PrayerLog> prayers = prayerLogs.maybeWhen(data: (List<PrayerLog> v) => v, orElse: () => const <PrayerLog>[]);
    final List<ReflectionEntry> reflects = reflections.maybeWhen(data: (List<ReflectionEntry> v) => v, orElse: () => const <ReflectionEntry>[]);

    final DateTime today = DateTime.now();
    final DateTime todayMidnight = DateTime(today.year, today.month, today.day);
    final List<DateTime> days = List<DateTime>.generate(7, (int i) => todayMidnight.subtract(Duration(days: 6 - i)));

    int prayerCountFor(DateTime d) => prayers.where((PrayerLog p) {
          final DateTime? pd = DateTime.tryParse(p.dateIso);
          return pd != null && pd.year == d.year && pd.month == d.month && pd.day == d.day;
        }).length;
    int reflectCountFor(DateTime d) => reflects.where((ReflectionEntry r) {
          final DateTime? rd = DateTime.tryParse(r.dateIso);
          return rd != null && rd.year == d.year && rd.month == d.month && rd.day == d.day;
        }).length;

    final List<int> prayerCounts = days.map(prayerCountFor).toList(growable: false);
    final List<int> reflectCounts = days.map(reflectCountFor).toList(growable: false);

    int maxEvents = 1;
    for (int i = 0; i < 7; i++) {
      if (prayerCounts[i] > maxEvents) maxEvents = prayerCounts[i];
      if (reflectCounts[i] > maxEvents) maxEvents = reflectCounts[i];
    }

    final Color surfaceColor = isDark ? _JColors.darkSurface : _JColors.cream;
    final Color gridColor = isDark ? Colors.white.withValues(alpha: 0.12) : _JColors.textDisplay.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _clayDecoration(context),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(strings.dailyActivity,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: displayColor)),
              const Spacer(),
              _Legend(color: prayColor, label: strings.legendPray),
              const SizedBox(width: 8),
              _Legend(color: reflectColor, label: strings.legendJournal),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 116,
            child: CustomPaint(
              size: const Size(double.infinity, 116),
              painter: _WeekLineChartPainter(
                prayerCounts: prayerCounts,
                reflectCounts: reflectCounts,
                maxVal: maxEvents,
                prayColor: prayColor,
                reflectColor: reflectColor,
                gridColor: gridColor,
                labelColor: mutedColor,
                surfaceColor: surfaceColor,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Row(
              children: List<Widget>.generate(7, (int i) {
                final DateTime d = days[i];
                final bool isToday = i == 6;
                return Expanded(
                  child: Text(
                    isToday ? strings.todayLabel : _dayLabels[d.weekday % 7],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                      color: isToday ? prayColor : mutedColor,
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp straight-line 7-day chart with square data marks (per `deslop-ui`
/// chart guidelines: straight segments, isolated points clearly visible).
class _WeekLineChartPainter extends CustomPainter {
  _WeekLineChartPainter({
    required this.prayerCounts,
    required this.reflectCounts,
    required this.maxVal,
    required this.prayColor,
    required this.reflectColor,
    required this.gridColor,
    required this.labelColor,
    required this.surfaceColor,
  });

  final List<int> prayerCounts;
  final List<int> reflectCounts;
  final int maxVal;
  final Color prayColor;
  final Color reflectColor;
  final Color gridColor;
  final Color labelColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    const double leftGutter = 22;
    const double topPad = 10;
    const double bottomPad = 10;
    final double chartWidth = size.width - leftGutter;
    final double chartHeight = size.height - topPad - bottomPad;
    final double stepX = chartWidth / 7;

    final Paint gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    // Horizontal hairline guides: top (maxVal), midpoint, baseline (0)
    final double yTop = topPad;
    final double yMid = topPad + chartHeight * 0.5;
    final double yBase = topPad + chartHeight;
    canvas.drawLine(Offset(leftGutter, yTop), Offset(size.width, yTop), gridPaint);
    canvas.drawLine(Offset(leftGutter, yMid), Offset(size.width, yMid), gridPaint);
    canvas.drawLine(Offset(leftGutter, yBase), Offset(size.width, yBase), gridPaint);

    // Compact tabular Y-axis labels (maxVal and 0)
    void drawYLabel(String text, double y) {
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            color: labelColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftGutter - 4);
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    drawYLabel('$maxVal', yTop);
    drawYLabel('0', yBase);

    Offset pointFor(int i, int value) {
      final double x = leftGutter + stepX * (i + 0.5);
      final double ratio = maxVal == 0 ? 0.0 : (value / maxVal).clamp(0.0, 1.0);
      final double y = yBase - ratio * chartHeight;
      return Offset(x, y);
    }

    void drawSeries(List<int> counts, Color color, {bool fillArea = false}) {
      final List<Offset> pts = List<Offset>.generate(7, (int i) => pointFor(i, counts[i]));
      final Path line = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        line.lineTo(pts[i].dx, pts[i].dy);
      }

      if (fillArea) {
        final Path area = Path.from(line)
          ..lineTo(pts.last.dx, yBase)
          ..lineTo(pts.first.dx, yBase)
          ..close();
        canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.10));
      }

      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.miter,
      );

      for (int i = 0; i < pts.length; i++) {
        final bool isToday = i == 6;
        final double side = isToday ? 8.0 : 6.0;
        final Rect rect = Rect.fromCenter(center: pts[i], width: side, height: side);
        if (counts[i] == 0) {
          canvas.drawRect(rect, Paint()..color = surfaceColor);
          canvas.drawRect(
            rect,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
        } else {
          canvas.drawRect(rect, Paint()..color = color);
        }
      }
    }

    drawSeries(prayerCounts, prayColor, fillArea: true);
    drawSeries(reflectCounts, reflectColor);
  }

  @override
  bool shouldRepaint(covariant _WeekLineChartPainter oldDelegate) {
    return oldDelegate.maxVal != maxVal ||
        oldDelegate.prayColor != prayColor ||
        oldDelegate.reflectColor != reflectColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.prayerCounts.join(',') != prayerCounts.join(',') ||
        oldDelegate.reflectCounts.join(',') != reflectCounts.join(',');
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: isDark ? _JColors.darkTextMuted : _JColors.textMuted,
          ),
        ),
      ],
    );
  }
}

// ── Recent activity feed ───────────────────────────────────────────────────

class _FeedItem {
  const _FeedItem({
    required this.type,
    required this.title,
    required this.sub,
    required this.date,
    required this.asset,
    this.reflection,
  });

  final String type;
  final String title;
  final String sub;
  final DateTime date;
  final String asset;
  final ReflectionEntry? reflection;
}

class _ActivityFeed extends ConsumerWidget {
  const _ActivityFeed({
    required this.prayerLogs,
    required this.reflections,
    required this.query,
    required this.strings,
    required this.onEditReflection,
  });

  final AsyncValue<List<PrayerLog>> prayerLogs;
  final AsyncValue<List<ReflectionEntry>> reflections;
  final String query;
  final AppStrings strings;
  final ValueChanged<ReflectionEntry> onEditReflection;

  String _relTime(DateTime d) {
    final int days = DateTime.now().difference(d).inDays;
    if (days <= 0) return strings.todayLabel;
    if (days == 1) return strings.yesterday;
    if (days < 7) return strings.daysAgo(days);
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color displayColor = isDark ? _JColors.darkTextDisplay : _JColors.textDisplay;
    final Color mutedColor = isDark ? _JColors.darkTextMuted : _JColors.textMuted;

    final List<PrayerLog> prayers = prayerLogs.maybeWhen(data: (List<PrayerLog> v) => v, orElse: () => const <PrayerLog>[]);
    final List<ReflectionEntry> reflects = reflections.maybeWhen(data: (List<ReflectionEntry> v) => v, orElse: () => const <ReflectionEntry>[]);

    final List<_FeedItem> items = <_FeedItem>[
      ...prayers.map((PrayerLog p) => _FeedItem(
            type: 'prayer',
            title: 'Prayer logged (x${p.count})',
            sub: p.notes,
            date: DateTime.tryParse(p.dateIso) ?? DateTime.now(),
            asset: 'assets/3d-icons/prayer_hands.webp',
          )),
      ...reflects.map((ReflectionEntry r) => _FeedItem(
            type: 'reflect',
            title: r.verse.isEmpty ? 'Reflection' : r.verse,
            sub: r.text,
            date: DateTime.tryParse(r.dateIso) ?? DateTime.now(),
            asset: 'assets/3d-icons/journal_notebook.webp',
            reflection: r,
          )),
    ]
        .where((_FeedItem item) {
          if (query.isEmpty) return true;
          return item.title.toLowerCase().contains(query) || item.sub.toLowerCase().contains(query);
        })
        .toList()
      ..sort((_FeedItem a, _FeedItem b) => b.date.compareTo(a.date));

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: _clayDecoration(context),
        child: Column(
          children: <Widget>[
            Icon(Icons.menu_book_outlined, size: 36, color: mutedColor.withValues(alpha: 0.7)),
            const SizedBox(height: 12),
            Text(
              query.isEmpty
                  ? strings.noActivityYet
                  : strings.noMatchFor(query),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: mutedColor.withValues(alpha: 0.9), height: 1.5),
            ),
          ],
        ),
      );
    }

    return Column(
      children: items.take(20).map((_FeedItem item) {
        final Color tint = item.type == 'prayer'
            ? (isDark ? _JColors.primaryDark : _JColors.primary)
            : (isDark ? _JColors.reflectDark : _JColors.reflect);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: _clayDecoration(context, radius: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: tint.withValues(alpha: isDark ? 0.18 : 0.13), borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Image.asset(item.asset, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(Icons.circle, size: 14, color: tint)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: displayColor)),
                    if (item.sub.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(item.sub,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: mutedColor.withValues(alpha: 0.9))),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(_relTime(item.date),
                      style: TextStyle(fontSize: 10.5, color: mutedColor.withValues(alpha: 0.72))),
                  if (item.reflection != null)
                    IconButton(
                      tooltip: strings.editReflectionTooltip,
                      icon: Icon(Icons.edit_outlined, size: 18, color: tint),
                      onPressed: () => onEditReflection(item.reflection!),
                    ),
                ],
              ),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

final FutureProvider<List<PrayerLog>> prayerLogsProvider =
    FutureProvider<List<PrayerLog>>((FutureProviderRef<List<PrayerLog>> ref) async {
  return ref.read(progressRepositoryProvider).getRecentPrayerLogs();
});

final FutureProvider<List<ReflectionEntry>> reflectionsProvider =
    FutureProvider<List<ReflectionEntry>>((FutureProviderRef<List<ReflectionEntry>> ref) async {
  return ref.read(reflectionRepositoryProvider).getReflections();
});

final FutureProvider<List<DateTime>> journeyPlanDatesProvider =
    FutureProvider<List<DateTime>>((FutureProviderRef<List<DateTime>> ref) async {
  return ref.read(plannerRepositoryProvider).completionDates();
});

final FutureProvider<List<Map<String, dynamic>>> journeyBibleHistoryProvider =
    FutureProvider<List<Map<String, dynamic>>>((Ref ref) async {
  return ref.read(localStorageServiceProvider).getBibleHistory();
});

final FutureProvider<SessionSummary> journeySessionSummaryProvider =
    FutureProvider<SessionSummary>((Ref ref) async {
  return ref.read(sessionTrackerServiceProvider).getSummary();
});

/// Compact clay summary of Grace Sparks, Stage, Day-7 Habit Bridge,
/// earned Grace Shields, and Strava-inspired Rolling 30-Day Effort badge.
class _MomentumEffortStrip extends StatelessWidget {
  const _MomentumEffortStrip({
    required this.companion,
    required this.isHi,
  });

  final CompanionState companion;
  final bool isHi;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final DateTime now = DateTime.now();
    final int efforts30d = companion.rolling30DayEfforts(now);
    final RollingEffortTier tier = companion.rollingEffortTier(now);
    final Color primary = isDark ? _JColors.primaryDark : _JColors.primary;
    final Color ink = isDark ? _JColors.darkTextDisplay : _JColors.textDisplay;
    final Color muted = isDark ? _JColors.darkTextMuted : _JColors.textMuted;

    final String tierLabel = switch (tier) {
      RollingEffortTier.gold => isHi ? 'स्वर्ण' : 'Gold',
      RollingEffortTier.silver => isHi ? 'रजत' : 'Silver',
      RollingEffortTier.bronze => isHi ? 'कांस्य' : 'Bronze',
      RollingEffortTier.none => isHi ? 'प्रयास' : 'Efforts',
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/learn'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: _clayDecoration(context, radius: 18),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.auto_awesome_rounded, size: 15, color: primary),
                        const SizedBox(width: 5),
                        Text(
                          '${companion.sparks}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                            color: ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            companion.stageTitle(isHi: isHi),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Text(
                          isHi
                              ? 'दिन ${companion.day7BridgeCount}/7'
                              : 'Day ${companion.day7BridgeCount}/7',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                            color: muted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(Icons.shield_outlined, size: 13, color: muted),
                        const SizedBox(width: 3),
                        Text(
                          '${companion.graceShields}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                            color: muted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isHi
                                ? '30 दिन: $efforts30d ($tierLabel)'
                                : '30d: $efforts30d ($tierLabel)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: primary),
            ],
          ),
        ),
      ),
    );
  }
}
