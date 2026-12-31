import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/widgets/tactile_button.dart';
import '../../data/companion_repository.dart';
import '../../data/study_plans.dart';

/// Structured multi-day Study Plan Studio (`अध्ययन योजना`) inside the Learn tab.
/// Pairs authentic tri-language daily lessons with the *Living Ink* Read-With-Me
/// studio and awards Grace Sparks (`+25` on first completion).
class StudyPlanCard extends StatefulWidget {
  const StudyPlanCard({
    super.key,
    required this.state,
    required this.isHi,
    required this.onSelectPlan,
    required this.onPracticeLesson,
    required this.onCompleteLesson,
  });

  final CompanionState state;
  final bool isHi;
  final ValueChanged<String> onSelectPlan;
  final void Function(StudyPlan plan, StudyLesson lesson) onPracticeLesson;
  final void Function(StudyPlan plan, StudyLesson lesson) onCompleteLesson;

  @override
  State<StudyPlanCard> createState() => _StudyPlanCardState();
}

class _StudyPlanCardState extends State<StudyPlanCard> {
  int _selectedDayIndex = 0;
  String? _lastPlanId;

  StudyPlan get _activePlan {
    return kStudyPlans.firstWhere(
      (StudyPlan p) => p.id == widget.state.activeStudyPlanId,
      orElse: () => kStudyPlans.first,
    );
  }

  void _syncSelectedDay(StudyPlan plan) {
    if (_lastPlanId == plan.id) return;
    _lastPlanId = plan.id;
    final int nextIncomplete = plan.lessons.indexWhere(
      (StudyLesson l) => !widget.state.completedLessonIds.contains('${plan.id}:${l.id}'),
    );
    _selectedDayIndex = nextIncomplete == -1 ? 0 : nextIncomplete;
  }

  @override
  Widget build(BuildContext context) {
    final StudyPlan plan = _activePlan;
    _syncSelectedDay(plan);
    if (_selectedDayIndex >= plan.lessons.length) {
      _selectedDayIndex = 0;
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isHi = widget.isHi;
    final Color primary = isDark ? const Color(0xFFE39E84) : const Color(0xFF93452B);
    final Color amber = const Color(0xFFC17D3C);
    final Color cardBg = isDark ? const Color(0xFF2B1E19) : const Color(0xFFFDF7F2);
    final Color cardBgDeep = isDark ? const Color(0xFF201612) : const Color(0xFFF3E7DC);
    final Color ink = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E);
    final Color muted = isDark ? const Color(0xFFCBB6AA) : const Color(0xFF6B3D25);

    final int doneCount = plan.lessons
        .where((StudyLesson l) => widget.state.completedLessonIds.contains('${plan.id}:${l.id}'))
        .length;
    final int total = plan.lessons.length;
    final int left = (total - doneCount).clamp(0, total);
    final double barVal = total == 0 ? 0.1 : (doneCount / total).clamp(0.10, 1.0);
    final StudyLesson lesson = plan.lessons[_selectedDayIndex];
    final bool lessonDone =
        widget.state.completedLessonIds.contains('${plan.id}:${lesson.id}');

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[cardBg, cardBgDeep],
        ),
        borderRadius: BorderRadius.circular(24),
        border: isDark ? Border.all(color: primary.withValues(alpha: 0.16)) : null,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF93452B))
                .withValues(alpha: isDark ? 0.30 : 0.12),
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
              Icon(Icons.auto_stories_outlined, size: 18, color: amber),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isHi ? 'दैनिक अध्ययन योजना' : 'Study plans',
                  style: TextStyle(
                    fontFamily: 'Newsreader',
                    fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
              Text(
                left == 0
                    ? (isHi ? 'पूर्ण' : 'Complete')
                    : (isHi ? '$left दिन शेष' : '$left left'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: left == 0 ? amber : primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Plan selector chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: kStudyPlans.map((StudyPlan p) {
                final bool active = p.id == plan.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: active,
                    selectedColor: const Color(0xFF93452B),
                    label: Text(
                      isHi ? p.titleHi : p.title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: active ? Colors.white : ink,
                      ),
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      widget.onSelectPlan(p.id);
                    },
                  ),
                );
              }).toList(growable: false),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isHi ? plan.subtitleHi : plan.subtitle,
            style: TextStyle(fontSize: 12.5, color: muted),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(end: barVal),
              builder: (BuildContext context, double v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 7,
                backgroundColor: primary.withValues(alpha: 0.14),
                color: left == 0 ? amber : primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Day pills (D1..DN)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List<Widget>.generate(plan.lessons.length, (int i) {
                final StudyLesson l = plan.lessons[i];
                final bool done = widget.state.completedLessonIds
                    .contains('${plan.id}:${l.id}');
                final bool selected = i == _selectedDayIndex;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDayIndex = i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    height: 44,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done
                          ? amber
                          : (selected
                              ? const Color(0xFF93452B)
                              : primary.withValues(alpha: isDark ? 0.18 : 0.10)),
                      border: selected && !done
                          ? Border.all(color: amber, width: 2)
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: done
                        ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                        : Text(
                            'D${l.dayNumber}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : ink,
                            ),
                          ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 14),
          // Selected Day lesson detail card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF33241E) : Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      '${isHi ? 'दिन' : 'DAY'} ${lesson.dayNumber} · ${lesson.reference}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: primary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${lesson.minutes}m',
                      style: TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isHi ? lesson.titleHi : lesson.title,
                  style: TextStyle(
                    fontFamily: 'Newsreader',
                    fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isHi ? lesson.objectiveHi : lesson.objective,
                  style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: amber.withValues(alpha: isDark ? 0.16 : 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(Icons.lightbulb_outline_rounded, size: 16, color: amber),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isHi ? lesson.reflectionPromptHi : lesson.reflectionPrompt,
                          style: TextStyle(
                            fontFamily: 'Newsreader',
                            fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                            fontStyle: FontStyle.italic,
                            fontSize: 12.5,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          widget.onPracticeLesson(plan, lesson);
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        icon: const Icon(Icons.record_voice_over_outlined, size: 17),
                        label: Text(
                          isHi ? 'पढ़कर सीखें' : 'Practice',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TactileButton(
                        color: lessonDone ? amber : const Color(0xFF93452B),
                        lipColor: lessonDone
                            ? const Color(0xFF8C5523)
                            : const Color(0xFF6B2E1B),
                        borderRadius: 100,
                        lipHeight: 3,
                        minHeight: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        onPressed: () => widget.onCompleteLesson(plan, lesson),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              lessonDone
                                  ? Icons.check_rounded
                                  : Icons.check_circle_outline,
                              size: 17,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              lessonDone
                                  ? (isHi ? 'पूर्ण' : 'Done')
                                  : (isHi ? 'पूर्ण +25' : 'Complete +25'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
