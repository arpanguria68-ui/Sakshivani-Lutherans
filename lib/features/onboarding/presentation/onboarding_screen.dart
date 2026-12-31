import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../learn/data/companion_repository.dart';
import 'widgets/awassi_sheep_mascot.dart';

/// Personalized 2-step onboarding with Duolingo-inspired tactile spring
/// animations and the Levant Awassi sheep companion — while preserving
/// Sakshi Vani's warm terracotta, amber, cream, and espresso palette.
enum _FocusChoice {
  scripture(
    titleHi: 'आज का वचन और प्रार्थना',
    titleEn: 'Daily Scripture & Prayer',
    bubble: 'Let us begin each morning with a quiet verse.',
    route: '/tab/home',
    icon: Icons.auto_stories_outlined,
  ),
  hymnal(
    titleHi: 'भजन और आराधना गीत',
    titleEn: 'Hindi & Mundari Hymnal',
    bubble: 'Sakshi Vani & Durang Puthi hymns, ready offline.',
    route: '/tab/songs',
    icon: Icons.library_music_outlined,
  ),
  planner(
    titleHi: 'बाइबल पठन योजना',
    titleEn: 'Guided Reading Plan',
    bubble: 'Small daily steps — one rest day is always grace.',
    route: '/planner',
    icon: Icons.event_available_outlined,
  );

  const _FocusChoice({
    required this.titleHi,
    required this.titleEn,
    required this.bubble,
    required this.route,
    required this.icon,
  });

  final String titleHi;
  final String titleEn;
  final String bubble;
  final String route;
  final IconData icon;
}

class _ReminderPreset {
  const _ReminderPreset(this.label, this.sub, this.hour, this.minute, this.bubble);
  final String label;
  final String sub;
  final int hour;
  final int minute;
  final String bubble;
}

const List<_ReminderPreset> _reminderPresets = <_ReminderPreset>[
  _ReminderPreset('Morning', '6:30 AM', 6, 30, 'I will ring a soft morning bell at 6:30 AM.'),
  _ReminderPreset('Midday', '12:30 PM', 12, 30, 'A peaceful midday pause at 12:30 PM.'),
  _ReminderPreset('Evening', '8:00 PM', 20, 0, 'A calm evening reflection at 8:00 PM.'),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  int _step = 0;
  _FocusChoice _choice = _FocusChoice.scripture;
  int? _selectedReminder; // null = no reminder
  SheepMood _mood = SheepMood.wave;
  bool _celebrating = false;

  late final AnimationController _celebrateController;

  @override
  void initState() {
    super.initState();
    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
  }

  @override
  void dispose() {
    _celebrateController.dispose();
    super.dispose();
  }

  Future<void> _skip() async {
    await ref.read(analyticsServiceProvider).logOnboardingCompleted(skipped: true);
    await ref.read(onboardingControllerProvider.notifier).complete();
    if (mounted) context.go('/');
  }

  Future<void> _finish() async {
    if (_celebrating) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _celebrating = true;
      _mood = SheepMood.happy;
    });

    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reduced) {
      await _celebrateController.forward(from: 0);
    }

    final storage = ref.read(localStorageServiceProvider);
    final notifications = ref.read(notificationServiceProvider);

    if (_selectedReminder != null) {
      final _ReminderPreset preset = _reminderPresets[_selectedReminder!];
      await storage.setReminderEnabled(true);
      await storage.setReminderTime(preset.hour, preset.minute);
      await notifications.requestPermissionIfNeeded();
      await notifications.scheduleDailyVerseReminderAt(
        hour: preset.hour,
        minute: preset.minute,
      );
    } else {
      await storage.setReminderEnabled(false);
      await notifications.cancelDailyVerseReminder();
    }

    final String planId = switch (_choice) {
      _FocusChoice.scripture => 'psalms_peace_7d',
      _FocusChoice.hymnal => 'sunday_worship_5d',
      _FocusChoice.planner => 'catechism_guided_6d',
    };
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('onboarding.focus_choice', _choice.name);
    await ref.read(companionControllerProvider.notifier).selectStudyPlan(planId);

    await ref.read(analyticsServiceProvider).logOnboardingCompleted(skipped: false);
    await ref.read(onboardingControllerProvider.notifier).complete();
    if (mounted) context.go(_choice.route);
  }

  void _onFocusSelected(_FocusChoice option) {
    HapticFeedback.selectionClick();
    setState(() {
      _choice = option;
      _mood = SheepMood.happy;
    });
  }

  void _onReminderSelected(int? index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedReminder = index;
      _mood = index == null ? SheepMood.sleep : SheepMood.happy;
    });
  }

  String _bubbleMessage(AppStrings s) {
    if (_celebrating) return s.onboardingReadyBubble;
    if (_step == 0) {
      return switch (_choice) {
        _FocusChoice.scripture => s.onboardingFocusScriptureBubble,
        _FocusChoice.hymnal => s.onboardingFocusHymnalBubble,
        _FocusChoice.planner => s.onboardingFocusPlannerBubble,
      };
    }
    if (_selectedReminder != null) {
      return switch (_selectedReminder!) {
        0 => s.onboardingMorningBubble,
        1 => s.onboardingMiddayBubble,
        _ => s.onboardingEveningBubble,
      };
    }
    return s.onboardingNoRemindersBubble;
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = ref.watch(appStringsProvider);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Color primary = isDark ? const Color(0xFFE39E84) : const Color(0xFF93452B);
    final Color amber = const Color(0xFFC17D3C);
    final Color bgTop = isDark ? const Color(0xFF1A1210) : const Color(0xFFFCF9F4);
    final Color bgBottom = isDark ? const Color(0xFF2A1A15) : const Color(0xFFF5EFE7);
    final Color cardBg = isDark ? const Color(0xFF2B1E19) : const Color(0xFFFDF7F2);
    final Color border = isDark
        ? primary.withValues(alpha: 0.18)
        : const Color(0xFF93452B).withValues(alpha: 0.12);
    final Color ink = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E);
    final Color muted = isDark ? const Color(0xFFCBB6AA) : const Color(0xFF6B3D25);
    final double progressTarget = _celebrating ? 1.0 : (_step == 0 ? 0.38 : 0.78);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[bgTop, bgBottom],
          ),
        ),
        child: Stack(
          children: <Widget>[
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Top brand + language toggle + skip
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            s.appTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'NotoSerifDevanagari',
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => ref.read(appLanguageControllerProvider.notifier).toggle(),
                          child: Text(
                            s.isHi ? 'EN' : 'हिंदी',
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: _skip,
                          child: Text(s.skipBtn, style: TextStyle(color: muted)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Elastic goal-gradient progress bar (never starts empty!)
                    _GoalGradientBar(
                      progress: progressTarget,
                      label: _celebrating ? s.readyLabel : s.stepsToGo(_step == 0 ? 2 : 1),
                      primary: primary,
                      amber: amber,
                      reduced: reduced,
                    ),
                    const SizedBox(height: 16),
                    // Companion row: animated Awassi sheep + reactive speech bubble
                    _CompanionHeader(
                      mood: _mood,
                      message: _bubbleMessage(s),
                      primary: primary,
                      cardBg: cardBg,
                      ink: ink,
                      isDark: isDark,
                      reduced: reduced,
                      onTapSheep: () => setState(() => _mood = SheepMood.happy),
                    ),
                    const SizedBox(height: 18),
                    // Slide + spring step transition
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: Duration(milliseconds: reduced ? 0 : 320),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (Widget child, Animation<double> animation) {
                          if (reduced) return child;
                          final Animation<Offset> slide = Tween<Offset>(
                            begin: const Offset(0.08, 0.0),
                            end: Offset.zero,
                          ).animate(animation);
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(position: slide, child: child),
                          );
                        },
                        child: _step == 0
                            ? _FocusStep(
                                key: const ValueKey<int>(0),
                                s: s,
                                selected: _choice,
                                onSelect: _onFocusSelected,
                                primary: primary,
                                cardBg: cardBg,
                                border: border,
                                ink: ink,
                                muted: muted,
                                isDark: isDark,
                                reduced: reduced,
                              )
                            : _ReminderStep(
                                key: const ValueKey<int>(1),
                                s: s,
                                selected: _selectedReminder,
                                onSelect: _onReminderSelected,
                                primary: primary,
                                cardBg: cardBg,
                                border: border,
                                ink: ink,
                                muted: muted,
                                isDark: isDark,
                                reduced: reduced,
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Tactile bottom buttons with Duolingo-like press-bounce
                    Row(
                      children: <Widget>[
                        if (_step == 1) ...<Widget>[
                          _BouncyTap(
                            reduced: reduced,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _step = 0;
                                _mood = SheepMood.wave;
                              });
                            },
                            child: Container(
                              height: 54,
                              width: 84,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: (isDark ? Colors.black : const Color(0xFF93452B))
                                        .withValues(alpha: isDark ? 0.30 : 0.14),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(
                                s.backBtn,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: _BouncyTap(
                            reduced: reduced,
                            onTap: () {
                              if (_step == 0) {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  _step = 1;
                                  _mood = _selectedReminder == null
                                      ? SheepMood.wave
                                      : SheepMood.happy;
                                });
                              } else {
                                _finish();
                              }
                            },
                            child: Container(
                              height: 54,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: <Color>[Color(0xFFB25D41), Color(0xFF93452B)],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const <BoxShadow>[
                                  BoxShadow(
                                    color: Color(0xFF6B3D25),
                                    offset: Offset(0, 4),
                                  ),
                                  BoxShadow(
                                    color: Color(0x4093452B),
                                    blurRadius: 14,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Text(
                                _celebrating
                                    ? s.openingLabel
                                    : (_step == 0 ? s.continueBtn : s.openSakshiVaniBtn),
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 0.2,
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
            ),
            // Restrained warm amber/terracotta light-mote celebration overlay
            if (_celebrating && !reduced)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _celebrateController,
                    builder: (BuildContext context, _) {
                      return CustomPaint(
                        painter: _AmberMoteBurstPainter(progress: _celebrateController.value),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GoalGradientBar extends StatelessWidget {
  const _GoalGradientBar({
    required this.progress,
    required this.label,
    required this.primary,
    required this.amber,
    required this.reduced,
  });

  final double progress;
  final String label;
  final Color primary;
  final Color amber;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Container(
            height: 11,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            child: TweenAnimationBuilder<double>(
              duration: Duration(milliseconds: reduced ? 0 : 620),
              curve: Curves.easeOutBack,
              tween: Tween<double>(begin: 0.20, end: progress),
              builder: (BuildContext context, double value, _) {
                final double clamped = value.clamp(0.08, 1.0);
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: clamped,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(
                        colors: <Color>[primary, amber],
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        height: 3.5,
                        margin: const EdgeInsets.fromLTRB(5, 2, 5, 0),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.36),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 10),
        AnimatedSwitcher(
          duration: Duration(milliseconds: reduced ? 0 : 220),
          child: Text(
            label,
            key: ValueKey<String>(label),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _CompanionHeader extends StatelessWidget {
  const _CompanionHeader({
    required this.mood,
    required this.message,
    required this.primary,
    required this.cardBg,
    required this.ink,
    required this.isDark,
    required this.reduced,
    required this.onTapSheep,
  });

  final SheepMood mood;
  final String message;
  final Color primary;
  final Color cardBg;
  final Color ink;
  final bool isDark;
  final bool reduced;
  final VoidCallback onTapSheep;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: reduced ? 0 : 520),
          curve: Curves.easeOutBack,
          tween: Tween<double>(begin: 0.72, end: 1.0),
          builder: (BuildContext context, double scale, Widget? child) {
            return Transform.scale(scale: scale, child: child);
          },
          child: AwassiSheepMascot(
            mood: mood,
            size: 106,
            onTap: onTapSheep,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: reduced ? 0 : 280),
            transitionBuilder: (Widget child, Animation<double> animation) {
              if (reduced) return child;
              final Animation<double> pop = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutBack,
              );
              return ScaleTransition(
                scale: pop,
                alignment: Alignment.centerLeft,
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: Container(
              key: ValueKey<String>(message),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: (isDark ? Colors.black : const Color(0xFF93452B))
                        .withValues(alpha: isDark ? 0.30 : 0.12),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: 'Newsreader',
                  fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                  fontStyle: FontStyle.italic,
                  fontSize: 14.5,
                  height: 1.35,
                  color: ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StaggeredPop extends StatelessWidget {
  const _StaggeredPop({
    required this.index,
    required this.reduced,
    required this.child,
  });

  final int index;
  final bool reduced;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduced) return child;
    final int delayMs = 70 * index;
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 420 + delayMs),
      curve: Interval(
        (delayMs / (420 + delayMs)).clamp(0.0, 0.7),
        1.0,
        curve: Curves.easeOutBack,
      ),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (BuildContext context, double t, Widget? c) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 20),
            child: Transform.scale(scale: 0.94 + t * 0.06, child: c),
          ),
        );
      },
      child: child,
    );
  }
}

class _BouncyTap extends StatefulWidget {
  const _BouncyTap({
    required this.onTap,
    required this.child,
    this.reduced = false,
  });

  final VoidCallback onTap;
  final Widget child;
  final bool reduced;

  @override
  State<_BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<_BouncyTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: (_pressed && !widget.reduced) ? 0.955 : 1.0,
        duration: Duration(milliseconds: widget.reduced ? 0 : 120),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class _AmberMoteBurstPainter extends CustomPainter {
  _AmberMoteBurstPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.34);
    const List<Color> palette = <Color>[
      Color(0xFFC17D3C),
      Color(0xFFE3A95F),
      Color(0xFF93452B),
      Color(0xFFEEDDD0),
    ];
    for (int i = 0; i < 16; i++) {
      final double angle = (i / 16.0) * math.pi * 2 + 0.2;
      final double dist = 24 + Curves.easeOutCubic.transform(progress) * (110 + (i % 3) * 38);
      final double dy = progress * progress * 48;
      final Offset pos = center + Offset(math.cos(angle) * dist, math.sin(angle) * dist + dy);
      final double alpha = (1.0 - progress).clamp(0.0, 1.0);
      final double radius = (5.0 - progress * 2.5).clamp(1.5, 6.0);
      canvas.drawCircle(
        pos,
        radius,
        Paint()..color = palette[i % palette.length].withValues(alpha: alpha * 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AmberMoteBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _FocusStep extends StatelessWidget {
  const _FocusStep({
    super.key,
    required this.s,
    required this.selected,
    required this.onSelect,
    required this.primary,
    required this.cardBg,
    required this.border,
    required this.ink,
    required this.muted,
    required this.isDark,
    required this.reduced,
  });

  final AppStrings s;
  final _FocusChoice selected;
  final ValueChanged<_FocusChoice> onSelect;
  final Color primary;
  final Color cardBg;
  final Color border;
  final Color ink;
  final Color muted;
  final bool isDark;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: <Widget>[
        Text(
          'यीशु सहाय',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: primary),
        ),
        const SizedBox(height: 6),
        Text(
          s.onboardingQuestion,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
        ),
        const SizedBox(height: 16),
        ...List<Widget>.generate(_FocusChoice.values.length, (int i) {
          final _FocusChoice option = _FocusChoice.values[i];
          final bool active = option == selected;
          final String sub = switch (option) {
            _FocusChoice.scripture => s.onboardingFocusScriptureSub,
            _FocusChoice.hymnal => s.onboardingFocusHymnalSub,
            _FocusChoice.planner => s.onboardingFocusPlannerSub,
          };
          return _StaggeredPop(
            index: i,
            reduced: reduced,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BouncyTap(
                reduced: reduced,
                onTap: () => onSelect(option),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: reduced ? 0 : 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: active
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark
                                ? <Color>[const Color(0xFF3E261E), const Color(0xFF2B1C16)]
                                : <Color>[const Color(0xFFFFF0EA), const Color(0xFFF5D5C4)],
                          )
                        : null,
                    color: active ? null : cardBg,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: (isDark ? Colors.black : const Color(0xFF93452B))
                            .withValues(alpha: active ? (isDark ? 0.36 : 0.22) : (isDark ? 0.24 : 0.10)),
                        blurRadius: active ? 16 : 10,
                        offset: Offset(0, active ? 6 : 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(option.icon, color: active ? primary : muted, size: 24),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              s.isHi ? option.titleHi : option.titleEn,
                              style: TextStyle(
                                fontFamily: 'NotoSerifDevanagari',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(sub, style: TextStyle(fontSize: 12.5, color: muted)),
                          ],
                        ),
                      ),
                      AnimatedScale(
                        scale: active ? 1.12 : 0.92,
                        duration: Duration(milliseconds: reduced ? 0 : 220),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          active ? Icons.check_circle : Icons.circle_outlined,
                          color: active ? primary : muted.withValues(alpha: 0.45),
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ReminderStep extends StatelessWidget {
  const _ReminderStep({
    super.key,
    required this.s,
    required this.selected,
    required this.onSelect,
    required this.primary,
    required this.cardBg,
    required this.border,
    required this.ink,
    required this.muted,
    required this.isDark,
    required this.reduced,
  });

  final AppStrings s;
  final int? selected;
  final ValueChanged<int?> onSelect;
  final Color primary;
  final Color cardBg;
  final Color border;
  final Color ink;
  final Color muted;
  final bool isDark;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    Widget buildRow({
      required int index,
      required bool active,
      required IconData icon,
      required String title,
      String? trailing,
      required VoidCallback onTap,
    }) {
      return _StaggeredPop(
        index: index,
        reduced: reduced,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _BouncyTap(
            reduced: reduced,
            onTap: onTap,
            child: AnimatedContainer(
              duration: Duration(milliseconds: reduced ? 0 : 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: active
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? <Color>[const Color(0xFF3E261E), const Color(0xFF2B1C16)]
                            : <Color>[const Color(0xFFFFF0EA), const Color(0xFFF5D5C4)],
                      )
                    : null,
                color: active ? null : cardBg,
                borderRadius: BorderRadius.circular(20),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: (isDark ? Colors.black : const Color(0xFF93452B))
                        .withValues(alpha: active ? (isDark ? 0.36 : 0.22) : (isDark ? 0.24 : 0.10)),
                    blurRadius: active ? 16 : 10,
                    offset: Offset(0, active ? 6 : 3),
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  Icon(icon, color: active ? primary : muted),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ink),
                    ),
                  ),
                  if (trailing != null) Text(trailing, style: TextStyle(fontSize: 13.5, color: muted)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: <Widget>[
        Text(
          s.optionalReminderEyebrow,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: primary),
        ),
        const SizedBox(height: 6),
        Text(
          s.onboardingReminderQuestion,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
        ),
        const SizedBox(height: 12),
        ...List<Widget>.generate(_reminderPresets.length, (int i) {
          final _ReminderPreset preset = _reminderPresets[i];
          final String label = switch (i) {
            0 => s.onboardingMorningLabel,
            1 => s.onboardingMiddayLabel,
            _ => s.onboardingEveningLabel,
          };
          return buildRow(
            index: i,
            active: selected == i,
            icon: Icons.schedule_outlined,
            title: label,
            trailing: preset.sub,
            onTap: () => onSelect(i),
          );
        }),
        buildRow(
          index: _reminderPresets.length,
          active: selected == null,
          icon: Icons.notifications_off_outlined,
          title: s.noRemindersOption,
          onTap: () => onSelect(null),
        ),
      ],
    );
  }
}
