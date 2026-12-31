import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/widgets/tactile_button.dart';
import '../../../onboarding/presentation/widgets/awassi_sheep_mascot.dart';
import '../../data/companion_repository.dart';

/// 60fps pure-Flutter "Shepherd's Pasture" (`चरवाहे का चरागाह`) Tamagotchi scene
/// matching Sakshi Vani's warm terracotta/cream/espresso palette and OpenRive
/// assets (`sheep_pasture`, `sunday_bell`, `grace_spark`, `morning_lantern`,
/// `grace_day_shield`).
///
/// Ethical guardrails (`app-attention-loops` + `app-retention-psychology`):
/// - Sheep never gets sick, dies, or begs the user to stay (`0%` Goodbye Trap).
/// - Momentum (`Butler's Gift`) warms the pasture sun aura — strictly additive.
/// - Rolling 30-day effort badge expires old efforts softly so anyone can earn it.
class ShepherdPastureCard extends StatefulWidget {
  const ShepherdPastureCard({
    super.key,
    required this.state,
    required this.isHi,
    required this.onSundayCheckIn,
    required this.onRestForToday,
    required this.onWakeUp,
    this.onFeed,
    this.onPet,
    this.onSing,
    this.onPray,
    this.emotionBubbleText,
    this.moodOverride,
    this.onTapSheep,
  });

  final CompanionState state;
  final bool isHi;
  final VoidCallback onSundayCheckIn;
  final VoidCallback onRestForToday;
  final VoidCallback onWakeUp;
  final VoidCallback? onFeed;
  final VoidCallback? onPet;
  final VoidCallback? onSing;
  final VoidCallback? onPray;
  final String? emotionBubbleText;
  final SheepMood? moodOverride;
  final VoidCallback? onTapSheep;

  @override
  State<ShepherdPastureCard> createState() => _ShepherdPastureCardState();
}

class _ShepherdPastureCardState extends State<ShepherdPastureCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final DateTime now = DateTime.now();
    final CompanionState s = widget.state;
    final bool isHi = widget.isHi;
    final bool resting = s.isRestingToday(now);
    final bool sundayLit = s.isSundayCheckedIn(now);
    final int efforts30d = s.rolling30DayEfforts(now);
    final RollingEffortTier tier = s.rollingEffortTier(now);

    final Color primary = isDark ? const Color(0xFFE39E84) : const Color(0xFF93452B);
    final Color amber = const Color(0xFFC17D3C);
    final Color cardBg = isDark ? const Color(0xFF2B1E19) : const Color(0xFFFDF7F2);
    final Color cardBgDeep = isDark ? const Color(0xFF201612) : const Color(0xFFF3E7DC);
    final Color ink = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E);
    final Color muted = isDark ? const Color(0xFFCBB6AA) : const Color(0xFF6B3D25);

    final SheepMood sheepMood = resting
        ? SheepMood.sleep
        : (widget.moodOverride ?? (s.lastSparkGain > 0 ? SheepMood.happy : SheepMood.idle));

    final String? nextStage = s.nextStageTitle(isHi: isHi);
    final String stageGoalText = nextStage == null
        ? (isHi ? 'सर्वोच्च चरण प्राप्त' : 'Full pasture bloom')
        : (s.stageProgress >= 0.5
            ? (isHi
                ? '${s.sparksToNextStage} ज्योति शेष · $nextStage'
                : '${s.sparksToNextStage} to $nextStage')
            : (isHi ? 'चरण ${s.stage}/4' : 'Stage ${s.stage}/4'));

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[cardBg, cardBgDeep],
        ),
        borderRadius: BorderRadius.circular(26),
        border: isDark
            ? Border.all(color: primary.withValues(alpha: 0.16))
            : null,
        boxShadow: isDark
            ? <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.36),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ]
            : <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF93452B).withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.8),
                  blurRadius: 10,
                  offset: const Offset(-3, -3),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ── Animated Psalm 23 Pasture Scene ─────────────────────────────
          SizedBox(
            height: 214,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: reduced
                      ? CustomPaint(
                          painter: _PastureScenePainter(
                            t: 0.0,
                            stage: s.stage,
                            momentumTier: s.momentumTier,
                            sundayLit: sundayLit,
                            resting: resting,
                            isDark: isDark,
                          ),
                        )
                      : AnimatedBuilder(
                          animation: _ambientCtrl,
                          builder: (BuildContext context, _) {
                            return CustomPaint(
                              painter: _PastureScenePainter(
                                t: _ambientCtrl.value,
                                stage: s.stage,
                                momentumTier: s.momentumTier,
                                sundayLit: sundayLit,
                                resting: resting,
                                isDark: isDark,
                              ),
                            );
                          },
                        ),
                ),
                // Top HUD pills
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    children: <Widget>[
                      _HudPill(
                        icon: Icons.auto_awesome_rounded,
                        iconColor: amber,
                        label: '${s.sparks} ${isHi ? 'ज्योति' : 'Sparks'}',
                        isDark: isDark,
                      ),
                      const SizedBox(width: 6),
                      _HudPill(
                        icon: Icons.shield_outlined,
                        iconColor: const Color(0xFF4A6FA5),
                        label: '${s.graceShields}',
                        isDark: isDark,
                      ),
                      const Spacer(),
                      _EffortBadgePill(
                        tier: tier,
                        count: efforts30d,
                        isHi: isHi,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
                // Awassi Sheep centered on the meadow
                Positioned(
                  bottom: 6,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: AwassiSheepMascot(
                      mood: sheepMood,
                      size: 112,
                      onTap: widget.onTapSheep,
                    ),
                  ),
                ),
                // Emotion speech bubble on care actions
                if (widget.emotionBubbleText != null &&
                    widget.emotionBubbleText!.isNotEmpty)
                  Positioned(
                    top: 44,
                    left: 16,
                    right: 16,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: (isDark ? const Color(0xFF201612) : Colors.white)
                              .withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(100),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          widget.emotionBubbleText!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Transient spark burst pill when a reward is earned
                if (s.lastSparkGain > 0 && !resting)
                  Positioned(
                    bottom: 102,
                    right: 26,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF93452B),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.auto_awesome_rounded, size: 13, color: Colors.white),
                          const SizedBox(width: 3),
                          Text(
                            '+${s.lastSparkGain}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // ── 4-Button Tamagotchi Care Action Bar ─────────────────────────
          if (widget.onFeed != null ||
              widget.onPet != null ||
              widget.onSing != null ||
              widget.onPray != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Row(
                children: <Widget>[
                  _CareActionButton(
                    icon: Icons.eco_outlined,
                    label: isHi ? 'खिलाएँ' : 'Feed',
                    color: const Color(0xFF4B643B),
                    isDark: isDark,
                    onTap: widget.onFeed,
                  ),
                  const SizedBox(width: 6),
                  _CareActionButton(
                    icon: Icons.favorite_outline_rounded,
                    label: isHi ? 'दुलारें' : 'Pet',
                    color: const Color(0xFFC45C42),
                    isDark: isDark,
                    onTap: widget.onPet,
                  ),
                  const SizedBox(width: 6),
                  _CareActionButton(
                    icon: Icons.music_note_rounded,
                    label: isHi ? 'गाएँ' : 'Sing',
                    color: const Color(0xFF93452B),
                    isDark: isDark,
                    onTap: widget.onSing,
                  ),
                  const SizedBox(width: 6),
                  _CareActionButton(
                    icon: Icons.volunteer_activism_outlined,
                    label: isHi ? 'प्रार्थना' : 'Pray',
                    color: const Color(0xFF76546A),
                    isDark: isDark,
                    onTap: widget.onPray,
                  ),
                ],
              ),
            ),

          // ── Stage Title & Goal-Gradient Bar ─────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        s.stageTitle(isHi: isHi),
                        style: TextStyle(
                          fontFamily: 'Newsreader',
                          fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ),
                    Text(
                      stageGoalText,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(end: s.stageProgress),
                    builder: (BuildContext context, double val, _) {
                      return LinearProgressIndicator(
                        value: val,
                        minHeight: 7,
                        backgroundColor: primary.withValues(alpha: 0.14),
                        color: s.stage == 4 ? amber : primary,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),

                // ── 3 Calm Nourishment Rings (Word / Song / Prayer) ───────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: <Widget>[
                    _NourishRing(
                      label: isHi ? 'वचन' : 'Word',
                      value: s.wordMeter,
                      color: const Color(0xFF4A6FA5),
                      icon: Icons.menu_book_rounded,
                      ink: ink,
                      muted: muted,
                    ),
                    _NourishRing(
                      label: isHi ? 'गीत' : 'Song',
                      value: s.songMeter,
                      color: const Color(0xFF93452B),
                      icon: Icons.music_note_rounded,
                      ink: ink,
                      muted: muted,
                    ),
                    _NourishRing(
                      label: isHi ? 'प्रार्थना' : 'Prayer',
                      value: s.prayerMeter,
                      color: const Color(0xFF76546A),
                      icon: Icons.self_improvement_rounded,
                      ink: ink,
                      muted: muted,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ── Day-7 Habit Bridge (2.4x) + Ethical Butler's Gift ─────
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.16 : 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.wb_sunny_outlined, size: 15, color: amber),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              s.momentumLabel(isHi: isHi),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                          ),
                          Text(
                            isHi
                                ? 'दिन ${s.day7BridgeCount}/7'
                                : 'Day ${s.day7BridgeCount}/7',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: List<Widget>.generate(7, (int i) {
                          final bool filled = i < s.day7BridgeCount;
                          return Expanded(
                            child: Container(
                              height: 7,
                              margin: EdgeInsets.only(right: i == 6 ? 0 : 4),
                              decoration: BoxDecoration(
                                color: filled
                                    ? (i == 6 ? amber : primary)
                                    : primary.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── One-Tap Weekly Sunday Church Check-In (+50 Sparks) ────
                SizedBox(
                  width: double.infinity,
                  child: TactileButton(
                    color: sundayLit
                        ? amber.withValues(alpha: isDark ? 0.24 : 0.16)
                        : const Color(0xFF93452B),
                    lipColor: sundayLit ? Colors.transparent : const Color(0xFF6B2E1B),
                    lipHeight: sundayLit ? 0 : 4,
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    onPressed: sundayLit ? null : widget.onSundayCheckIn,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          sundayLit
                              ? Icons.notifications_active_rounded
                              : Icons.church_outlined,
                          size: 19,
                          color: sundayLit ? amber : Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            sundayLit
                                ? (isHi ? 'इस सप्ताह चर्च घंटी प्रज्वलित' : 'Bell lit this week')
                                : (isHi ? 'रविवार चर्च उपस्थिति' : 'Sunday church check-in'),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: sundayLit ? ink : Colors.white,
                            ),
                          ),
                        ),
                        if (!sundayLit) ...<Widget>[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: const Text(
                              '+50',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // ── 0% Goodbye Trap Finite Closure ────────────────────────
                if (resting)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF3A2D28)
                          : const Color(0xFFECE2D9),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.bedtime_rounded, size: 18, color: primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isHi
                                ? 'शालोम — आपका मेमना विश्राम कर रहा है। कल फिर मिलेंगे।'
                                : 'Shalom — your lamb is resting peacefully. See you tomorrow.',
                            style: TextStyle(
                              fontFamily: 'Newsreader',
                              fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                              fontStyle: FontStyle.italic,
                              fontSize: 12.5,
                              color: ink,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: widget.onWakeUp,
                          child: Text(
                            isHi ? 'अभ्यास' : 'Wake',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        widget.onRestForToday();
                      },
                      icon: Icon(Icons.nightlight_outlined, size: 16, color: muted),
                      label: Text(
                        isHi ? 'आज के लिए विश्राम करें' : 'Done for Today · Rest',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CareActionButton extends StatelessWidget {
  const _CareActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color surface = isDark ? const Color(0xFF342621) : Colors.white;
    final Color lip = isDark ? const Color(0xFF1F1612) : const Color(0xFFE1D2C5);
    return Expanded(
      child: TactileButton(
        onPressed: onTap,
        color: surface,
        lipColor: lip,
        lipHeight: 3,
        borderRadius: 14,
        minHeight: 52,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.isDark,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF201612) : Colors.white).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E),
            ),
          ),
        ],
      ),
    );
  }
}

class _EffortBadgePill extends StatelessWidget {
  const _EffortBadgePill({
    required this.tier,
    required this.count,
    required this.isHi,
    required this.isDark,
  });

  final RollingEffortTier tier;
  final int count;
  final bool isHi;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final (String tierLabel, Color color) = switch (tier) {
      RollingEffortTier.gold => (isHi ? 'स्वर्ण' : 'Gold', const Color(0xFFC17D3C)),
      RollingEffortTier.silver => (isHi ? 'रजत' : 'Silver', const Color(0xFF7B8591)),
      RollingEffortTier.bronze => (isHi ? 'कांस्य' : 'Bronze', const Color(0xFF93452B)),
      RollingEffortTier.none => (isHi ? '30 दिन' : '30d', const Color(0xFF6B3D25)),
    };
    return _HudPill(
      icon: Icons.workspace_premium_outlined,
      iconColor: color,
      label: '$tierLabel · $count',
      isDark: isDark,
    );
  }
}

class _NourishRing extends StatelessWidget {
  const _NourishRing({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.ink,
    required this.muted,
  });

  final String label;
  final double value;
  final Color color;
  final IconData icon;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              CustomPaint(
                size: const Size(48, 48),
                painter: _RingArcPainter(value: value, color: color),
              ),
              Icon(icon, size: 19, color: color),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ink),
        ),
        Text(
          '${(value * 100).round()}%',
          style: TextStyle(fontSize: 11, color: muted),
        ),
      ],
    );
  }
}

class _RingArcPainter extends CustomPainter {
  _RingArcPainter({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.width / 2) - 4;
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..color = color.withValues(alpha: 0.16);
    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * value.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingArcPainter oldDelegate) {
    return oldDelegate.value != value || oldDelegate.color != color;
  }
}

class _PastureScenePainter extends CustomPainter {
  _PastureScenePainter({
    required this.t,
    required this.stage,
    required this.momentumTier,
    required this.sundayLit,
    required this.resting,
    required this.isDark,
  });

  final double t;
  final int stage;
  final int momentumTier;
  final bool sundayLit;
  final bool resting;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double breath = math.sin(t * 2 * math.pi);

    // 1. Sky gradient (twilight when resting, brighter dawn glow with momentumTier)
    final List<Color> skyColors = resting
        ? (isDark
            ? const <Color>[Color(0xFF1A1624), Color(0xFF2D211D)]
            : const <Color>[Color(0xFF36334B), Color(0xFF7B6372)])
        : (isDark
            ? const <Color>[Color(0xFF32211C), Color(0xFF563428)]
            : <Color>[
                Color.lerp(const Color(0xFFFAEEE2), const Color(0xFFF6D6A6), momentumTier / 3)!,
                const Color(0xFFFCF7EE),
              ]);
    final Paint sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: skyColors,
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), sky);

    // 2. Sun aura (Ethical Butler's Gift warmth) or peaceful twilight moon/stars
    if (resting) {
      final Paint star = Paint()..color = const Color(0xFFFFF1C7).withValues(alpha: 0.72);
      canvas.drawCircle(Offset(w * 0.16, h * 0.30), 1.8, star);
      canvas.drawCircle(Offset(w * 0.32, h * 0.22), 1.4, star);
      canvas.drawCircle(Offset(w * 0.72, h * 0.24), 1.8, star);
      canvas.drawCircle(Offset(w * 0.86, h * 0.34), 1.3, star);
      canvas.drawCircle(Offset(w * 0.82, h * 0.22), 11, Paint()..color = const Color(0xFFF7E7BE));
    } else {
      final double sunRadius = 22 + (momentumTier * 7) + (breath * 1.8);
      final Offset sunCenter = Offset(w * 0.22, h * 0.32);
      final Paint aura = Paint()
        ..color = const Color(0xFFE7A94E).withValues(alpha: 0.16 + (momentumTier * 0.08));
      canvas.drawCircle(sunCenter, sunRadius * 1.9, aura);
      canvas.drawCircle(sunCenter, sunRadius * 1.25, aura);
      canvas.drawCircle(
        sunCenter,
        sunRadius * 0.72,
        Paint()..color = const Color(0xFFF5C97B).withValues(alpha: 0.92),
      );
    }

    // 3. Far pastoral hill
    final Path backHill = Path()
      ..moveTo(0, h * 0.64)
      ..quadraticBezierTo(w * 0.30, h * 0.44, w * 0.62, h * 0.60)
      ..quadraticBezierTo(w * 0.85, h * 0.70, w, h * 0.56)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()
        ..color = isDark
            ? const Color(0xFF3E4432)
            : (resting ? const Color(0xFF6B7462) : const Color(0xFFC3CEAA)),
    );

    // 4. Stage 4+ or Sunday-Lit Miniature Lutheran Church Steeple on the hill
    if (stage >= 4 || sundayLit) {
      final double cx = w * 0.76;
      final double cy = h * 0.56;
      final Paint wall = Paint()
        ..color = isDark ? const Color(0xFFE6D6C7) : const Color(0xFFFDF7F0);
      final Paint roof = Paint()..color = const Color(0xFF93452B);
      // Nave
      canvas.drawRect(Rect.fromLTWH(cx - 16, cy - 12, 32, 20), wall);
      // Steeple tower
      canvas.drawRect(Rect.fromLTWH(cx - 7, cy - 28, 14, 18), wall);
      // Spire
      final Path spire = Path()
        ..moveTo(cx - 9, cy - 28)
        ..lineTo(cx, cy - 46)
        ..lineTo(cx + 9, cy - 28)
        ..close();
      canvas.drawPath(spire, roof);
      // Cross
      final Paint cross = Paint()
        ..color = sundayLit ? const Color(0xFFFFD56E) : const Color(0xFF6B3D25)
        ..strokeWidth = 2;
      canvas.drawLine(Offset(cx, cy - 52), Offset(cx, cy - 45), cross);
      canvas.drawLine(Offset(cx - 3.5, cy - 49), Offset(cx + 3.5, cy - 49), cross);
      // Lit window glow when Sunday Church Check-In is done
      if (sundayLit) {
        canvas.drawCircle(
          Offset(cx, cy - 14),
          14 + breath * 2,
          Paint()..color = const Color(0xFFFFCE66).withValues(alpha: 0.25),
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(cx - 3, cy - 8, 6, 9),
        Paint()..color = sundayLit ? const Color(0xFFFFD56E) : const Color(0xFF6B3D25),
      );
    }

    // 5. Foreground Psalm 23 green-sage meadow hill
    final Path frontHill = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.50, h * 0.58, w, h * 0.74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      frontHill,
      Paint()
        ..color = isDark
            ? const Color(0xFF4A5338)
            : (resting ? const Color(0xFF56634F) : const Color(0xFF9EB284)),
    );

    // 6. Stage 3+: Shimmering still-water brook (`शांत जल`)
    if (stage >= 3) {
      final Path brook = Path()
        ..moveTo(w * 0.08, h * 0.90)
        ..quadraticBezierTo(w * 0.26, h * 0.78, w * 0.44, h * 0.95)
        ..lineTo(w * 0.26, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        brook,
        Paint()
          ..color = (resting ? const Color(0xFF5B738F) : const Color(0xFF7FA8C9))
              .withValues(alpha: 0.68),
      );
    }

    // 7. Stage 2+: Olive sprig on the lower right
    if (stage >= 2) {
      final Paint stem = Paint()
        ..color = isDark ? const Color(0xFF8AA872) : const Color(0xFF4B643B)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;
      final Path twig = Path()
        ..moveTo(w * 0.87, h * 0.92)
        ..quadraticBezierTo(w * 0.84, h * 0.82, w * 0.89, h * 0.76);
      canvas.drawPath(twig, stem);
      final Paint leaf = Paint()
        ..color = isDark ? const Color(0xFF9EC181) : const Color(0xFF627E4D);
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.835, h * 0.83), width: 10, height: 5), leaf);
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.89, h * 0.80), width: 10, height: 5), leaf);
    }

    // 8. Stage 3+: Warm glowing sanctuary lantern on the left
    if (stage >= 3) {
      final Offset lx = Offset(w * 0.16, h * 0.74);
      final Paint lanternGlow = Paint()
        ..color = const Color(0xFFF6C25A).withValues(alpha: 0.24 + breath * 0.06);
      canvas.drawCircle(lx, 18, lanternGlow);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: lx, width: 12, height: 15), const Radius.circular(3)),
        Paint()..color = const Color(0xFFF6C25A),
      );
      canvas.drawRect(
        Rect.fromLTWH(lx.dx - 7, lx.dy - 9, 14, 3),
        Paint()..color = const Color(0xFF5E3A28),
      );
      canvas.drawRect(
        Rect.fromLTWH(lx.dx - 7, lx.dy + 6, 14, 3),
        Paint()..color = const Color(0xFF5E3A28),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PastureScenePainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.stage != stage ||
        oldDelegate.momentumTier != momentumTier ||
        oldDelegate.sundayLit != sundayLit ||
        oldDelegate.resting != resting ||
        oldDelegate.isDark != isDark;
  }
}
