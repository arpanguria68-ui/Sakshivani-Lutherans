import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../services/session_tracker_service.dart';

/// Shared palette tokens matching Sakshi Vani's warm terracotta/cream/espresso theme.
class _VizColors {
  static const Color primary = Color(0xFF93452B);
  static const Color primaryDark = Color(0xFFE39E84);
  static const Color gold = Color(0xFFC17D3C);
  static const Color plum = Color(0xFF76546A);
  static const Color plumDark = Color(0xFFD1A4C1);
  static const Color blue = Color(0xFF4A6FA5);
  static const Color blueDark = Color(0xFF8AB0E6);
  static const Color cream = Color(0xFFFDF7F2);
  static const Color creamDeep = Color(0xFFEEDDD0);
  static const Color darkSurface = Color(0xFF2B1E19);
  static const Color darkSurfaceDeep = Color(0xFF201612);
  static const Color inkLight = Color(0xFF2D1A0E);
  static const Color mutedLight = Color(0xFF6B3D25);
  static const Color inkDark = Color(0xFFF4EAE2);
  static const Color mutedDark = Color(0xFFCBB6AA);
}

BoxDecoration _cardBox(BuildContext context) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const <Color>[_VizColors.darkSurface, _VizColors.darkSurfaceDeep]
          : const <Color>[_VizColors.cream, _VizColors.creamDeep],
    ),
    borderRadius: BorderRadius.circular(22),
    boxShadow: <BoxShadow>[
      BoxShadow(
        color: isDark
            ? Colors.black.withValues(alpha: 0.30)
            : _VizColors.primary.withValues(alpha: 0.14),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

/// Computes breaks (rest days), grace recoveries, and longest active stretch
/// over the last 30 days from real combined activity dates.
class RhythmInsights {
  const RhythmInsights({
    required this.activeDays30,
    required this.breaksTaken30,
    required this.longestRun,
    required this.graceRecoveries30,
  });

  final int activeDays30;
  final int breaksTaken30;
  final int longestRun;
  final int graceRecoveries30;

  static final DateFormat _iso = DateFormat('yyyy-MM-dd');

  static RhythmInsights compute(Set<String> activeDateIsoSet, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    int active = 0;
    int breaks = 0;
    int grace = 0;
    int longest = 0;
    int currentRun = 0;

    for (int i = 29; i >= 0; i--) {
      final DateTime d = today.subtract(Duration(days: i));
      final bool isActive = activeDateIsoSet.contains(_iso.format(d));
      if (isActive) {
        active += 1;
        currentRun += 1;
        if (currentRun > longest) longest = currentRun;
      } else {
        breaks += 1;
        final bool prevActive =
            i < 29 && activeDateIsoSet.contains(_iso.format(today.subtract(Duration(days: i + 1))));
        final bool nextActive =
            i > 0 && activeDateIsoSet.contains(_iso.format(today.subtract(Duration(days: i - 1))));
        if (prevActive && nextActive) {
          grace += 1;
        }
        currentRun = 0;
      }
    }

    return RhythmInsights(
      activeDays30: active,
      breaksTaken30: breaks,
      longestRun: longest,
      graceRecoveries30: grace,
    );
  }
}

/// Circular progress ring showing this week's real devotion time against a
/// calm 70-minute weekly rhythm (10 min/day).
class RhythmRingCard extends StatelessWidget {
  const RhythmRingCard({
    super.key,
    required this.summary,
    required this.insights,
    this.strings,
  });

  final SessionSummary summary;
  final RhythmInsights insights;
  final AppStrings? strings;

  static const int _weeklyGoalSeconds = 70 * 60; // calm 10 min/day rhythm

  @override
  Widget build(BuildContext context) {
    final AppStrings s = strings ?? const AppStrings(AppLanguage.en);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? _VizColors.primaryDark : _VizColors.primary;
    final Color ink = isDark ? _VizColors.inkDark : _VizColors.inkLight;
    final Color muted = isDark ? _VizColors.mutedDark : _VizColors.mutedLight;
    final double rawRatio = (summary.weekSeconds / _weeklyGoalSeconds).clamp(0.0, 1.0);
    // Goal-gradient: show a small starter arc for showing up today, and switch
    // to remaining time once past 60% of the weekly rhythm.
    final double ratio = rawRatio == 0 ? 0.08 : rawRatio;
    final int remainingSeconds = (_weeklyGoalSeconds - summary.weekSeconds).clamp(0, _weeklyGoalSeconds);
    final String ringSubLabel = remainingSeconds == 0
        ? s.goalMet
        : (rawRatio >= 0.60
            ? s.toGoDuration(SessionSummary.formatDuration(remainingSeconds))
            : s.thisWeek);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardBox(context),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 108,
            height: 108,
            child: CustomPaint(
              painter: _RingPainter(
                progress: ratio,
                trackColor: primary.withValues(alpha: isDark ? 0.18 : 0.14),
                activeColor: primary,
                accentColor: _VizColors.gold,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          SessionSummary.formatDuration(summary.weekSeconds),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        Text(
                          ringSubLabel,
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.timeAndRhythm,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 10),
                _metricRow(s.totalSpent, SessionSummary.formatDuration(summary.totalSeconds), ink, muted),
                const SizedBox(height: 6),
                _metricRow(
                  s.avgSession,
                  summary.sessionCount == 0
                      ? '—'
                      : '${summary.averageSessionMinutes.toStringAsFixed(1)} min',
                  ink,
                  muted,
                ),
                const SizedBox(height: 6),
                _metricRow(s.todayLabel, SessionSummary.formatDuration(summary.todaySeconds), ink, muted),
                const SizedBox(height: 6),
                _metricRow(s.breaks30d, s.restDaysValue(insights.breaksTaken30), ink, muted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricRow(String label, String value, Color ink, Color muted) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: muted),
            softWrap: true,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            softWrap: true,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: ink),
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.accentColor,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 8;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.005) return;

    final Paint arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 1.5 * math.pi,
        colors: <Color>[activeColor, accentColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arcPaint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.activeColor != activeColor;
}

/// 30-day calendar intensity heatmap combining prayer logs, reading plan
/// completions, and foreground session minutes.
class ThirtyDayHeatmap extends StatelessWidget {
  const ThirtyDayHeatmap({
    super.key,
    required this.activeDates,
    required this.dailySeconds,
    required this.insights,
    this.strings,
  });

  final Set<String> activeDates;
  final Map<String, int> dailySeconds;
  final RhythmInsights insights;
  final AppStrings? strings;

  static final DateFormat _iso = DateFormat('yyyy-MM-dd');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = strings ?? const AppStrings(AppLanguage.en);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? _VizColors.primaryDark : _VizColors.primary;
    final Color ink = isDark ? _VizColors.inkDark : _VizColors.inkLight;
    final Color muted = isDark ? _VizColors.mutedDark : _VizColors.mutedLight;
    final Color emptyCell = isDark ? const Color(0xFF3A2A24) : const Color(0xFFE6D5C7);

    final DateTime today = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardBox(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                s.last30Days,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: ink),
              ),
              const Spacer(),
              Text(
                s.activeOf30(insights.activeDays30),
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: primary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 30,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 10,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (BuildContext context, int i) {
              final DateTime d = today.subtract(Duration(days: 29 - i));
              final String key = _iso.format(d);
              final int secs = dailySeconds[key] ?? 0;
              final bool hasActivity = activeDates.contains(key) || secs >= 30;
              final bool isToday = i == 29;

              Color fill = emptyCell;
              if (secs >= 600) {
                fill = primary;
              } else if (secs >= 180) {
                fill = primary.withValues(alpha: 0.72);
              } else if (hasActivity) {
                fill = primary.withValues(alpha: 0.42);
              }

              return Tooltip(
                message:
                    '${d.day}/${d.month}: ${secs > 0 ? SessionSummary.formatDuration(secs) : (hasActivity ? (s.isHi ? 'सक्रिय' : 'Active') : (s.isHi ? 'विश्राम दिवस' : 'Rest day'))}',
                child: Container(
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(6),
                    border: isToday
                        ? Border.all(color: ink.withValues(alpha: 0.65), width: 1.5)
                        : null,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _chipStat(
                  s.longestRun,
                  s.isHi ? '${insights.longestRun} दिन' : '${insights.longestRun}d',
                  ink,
                  muted),
              const SizedBox(width: 12),
              _chipStat(
                  s.breaksLabel,
                  s.isHi ? '${insights.breaksTaken30} दिन' : '${insights.breaksTaken30}d',
                  ink,
                  muted),
              const SizedBox(width: 12),
              _chipStat(
                  s.recoveredLabel,
                  s.isHi ? '${insights.graceRecoveries30} बार' : '${insights.graceRecoveries30}x',
                  ink,
                  muted),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.restNote,
            style: TextStyle(fontSize: 11, color: muted),
          ),
        ],
      ),
    );
  }

  Widget _chipStat(String label, String value, Color ink, Color muted) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ink)),
          Text(label, style: TextStyle(fontSize: 11, color: muted)),
        ],
      ),
    );
  }
}

/// Segmented horizontal distribution bar showing when the user prays/reads.
class TimeOfDayBreakdownCard extends StatelessWidget {
  const TimeOfDayBreakdownCard({
    super.key,
    required this.summary,
    this.strings,
  });

  final SessionSummary summary;
  final AppStrings? strings;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = strings ?? const AppStrings(AppLanguage.en);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color ink = isDark ? _VizColors.inkDark : _VizColors.inkLight;
    final Color muted = isDark ? _VizColors.mutedDark : _VizColors.mutedLight;

    final int m = summary.morningSeconds;
    final int a = summary.afternoonSeconds;
    final int e = summary.eveningSeconds;
    final int n = summary.nightSeconds;
    final int total = m + a + e + n;

    final Color cMorning = isDark ? _VizColors.primaryDark : _VizColors.primary;
    const Color cAfternoon = _VizColors.gold;
    final Color cEvening = isDark ? _VizColors.plumDark : _VizColors.plum;
    final Color cNight = isDark ? _VizColors.blueDark : _VizColors.blue;

    String pct(int v) => total == 0 ? '0%' : '${(v * 100 / total).round()}%';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardBox(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            s.timeOfDayTitle,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: ink),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 14,
              child: total == 0
                  ? ColoredBox(color: isDark ? const Color(0xFF3A2A24) : const Color(0xFFE6D5C7))
                  : Row(
                      children: <Widget>[
                        if (m > 0) Expanded(flex: m, child: ColoredBox(color: cMorning)),
                        if (a > 0) Expanded(flex: a, child: ColoredBox(color: cAfternoon)),
                        if (e > 0) Expanded(flex: e, child: ColoredBox(color: cEvening)),
                        if (n > 0) Expanded(flex: n, child: ColoredBox(color: cNight)),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: <Widget>[
              _legend(cMorning, s.morning, pct(m), muted),
              _legend(cAfternoon, s.afternoon, pct(a), muted),
              _legend(cEvening, s.evening, pct(e), muted),
              _legend(cNight, s.night, pct(n), muted),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label, String pct, Color muted) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text('$label $pct', style: TextStyle(fontSize: 11.5, color: muted, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
