import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/widgets/tactile_button.dart';
import '../../../onboarding/presentation/widgets/awassi_sheep_mascot.dart';

/// 60fps pure-Flutter animated renderers aligned 1:1 with the 8 OpenRive `.riv`
/// Duolingo-style Learning Section assets in `assets/animations/`:
/// - `duolingo_puck_complete.riv`
/// - `duolingo_puck_active.riv`
/// - `duolingo_treasure_chest_3d.riv`
/// - `duolingo_unit_trophy_chalice.riv`
/// - `duolingo_mascot_pedestal.riv`
/// - `duolingo_streak_flame_hud.riv`
/// - `duolingo_jyoti_gem_hud.riv`
/// - `duolingo_callout_banner.riv`
/// - `duo_gem_fly_burst.riv`
/// - `duo_chest_open_rays.riv`
/// - `duo_unit_banner_shimmer.riv`
/// - `duo_lesson_ring_progress.riv`
/// - `duo_trophy_confetti_burst.riv`
/// - `duo_locked_nudge_shake.riv`
/// - `duo_mascot_cheer_burst.riv`
/// - `duo_streak_fire_upgrade.riv`

// ─────────────────────────────────────────────────────────────────────────────
// 1. 3D ISOMETRIC LESSON PUCK (`duolingo_puck_complete.riv` / `active.riv`)
// ─────────────────────────────────────────────────────────────────────────────

class DuolingoLessonPuck extends StatefulWidget {
  const DuolingoLessonPuck({
    super.key,
    required this.icon,
    required this.unitColor,
    required this.unitLipColor,
    required this.completed,
    required this.unlocked,
    required this.isActive,
    required this.selected,
    required this.ambientPhase,
    required this.startLabel,
    required this.onTap,
    this.onTapStartBadge,
  });

  final IconData icon;
  final Color unitColor;
  final Color unitLipColor;
  final bool completed;
  final bool unlocked;
  final bool isActive;
  final bool selected;
  final double ambientPhase;
  final String startLabel;
  final VoidCallback onTap;
  final VoidCallback? onTapStartBadge;

  @override
  State<DuolingoLessonPuck> createState() => _DuolingoLessonPuckState();
}

class _DuolingoLessonPuckState extends State<DuolingoLessonPuck>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  double _shakeOffset(double t) {
    if (t == 0 || t == 1) return 0.0;
    return math.sin(t * math.pi * 5) * (1.0 - t) * 7.0;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final Color faceColor = widget.completed
        ? widget.unitColor
        : (widget.isActive
            ? widget.unitColor
            : (widget.unlocked
                ? (isDark ? const Color(0xFF3E2D26) : const Color(0xFFF3E6D8))
                : (isDark ? const Color(0xFF2D211C) : const Color(0xFFE5DDD4))));

    final Color rimColor = widget.completed
        ? widget.unitLipColor
        : (widget.isActive
            ? widget.unitLipColor
            : (widget.unlocked
                ? (isDark ? const Color(0xFF261A15) : const Color(0xFFCBB5A0))
                : (isDark ? const Color(0xFF1E1512) : const Color(0xFFC9BEB2))));

    final Color glyphColor = (widget.completed || widget.isActive)
        ? Colors.white
        : (widget.unlocked
            ? widget.unitColor
            : (isDark ? const Color(0xFF7D695E) : const Color(0xFFA29285)));

    final double bob = (!reduced && widget.isActive)
        ? math.sin(widget.ambientPhase * 2 * math.pi) * -4.0
        : 0.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.isActive)
          Transform.translate(
            offset: Offset(0, bob),
            child: GestureDetector(
              onTap: widget.onTapStartBadge ?? widget.onTap,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF2B1E19) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : const Color(0xFFE5D8CC),
                          width: 2,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.10),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        widget.startLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: widget.unitColor,
                        ),
                      ),
                    ),
                    CustomPaint(
                      size: const Size(14, 7),
                      painter: _DownTrianglePainter(
                        fill: isDark ? const Color(0xFF2B1E19) : Colors.white,
                        border: isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : const Color(0xFFE5D8CC),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Listener(
          onPointerDown: (_) => _setPressed(true),
          onPointerUp: (_) => _setPressed(false),
          onPointerCancel: (_) => _setPressed(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!widget.unlocked && !reduced) {
                HapticFeedback.selectionClick();
                _shakeCtrl.forward(from: 0);
              } else {
                HapticFeedback.lightImpact();
              }
              widget.onTap();
            },
            child: AnimatedBuilder(
              animation: _shakeCtrl,
              builder: (BuildContext context, Widget? child) {
                return Transform.translate(
                  offset: Offset(reduced ? 0.0 : _shakeOffset(_shakeCtrl.value), 0),
                  child: child,
                );
              },
              child: AnimatedScale(
              duration: reduced
                  ? Duration.zero
                  : Duration(milliseconds: _pressed ? 90 : 170),
              curve: _pressed ? Curves.easeOut : const Cubic(0.23, 1.0, 0.32, 1.0),
              scale: _pressed ? 0.95 : (widget.selected ? 1.05 : 1.0),
              child: SizedBox(
                width: 92,
                height: 82,
                child: CustomPaint(
                  painter: _Puck3DPainter(
                    faceColor: faceColor,
                    rimColor: rimColor,
                    completed: widget.completed,
                    isActive: widget.isActive,
                    selected: widget.selected,
                    pressed: _pressed,
                    phase: reduced ? 0.25 : widget.ambientPhase,
                    isDark: isDark,
                  ),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: _pressed ? 1 : 7),
                      child: Icon(
                        widget.completed
                            ? Icons.check_rounded
                            : (widget.unlocked ? widget.icon : Icons.lock_rounded),
                        size: widget.completed ? 33 : 28,
                        color: glyphColor,
                      ),
                    ),
                  ),
                ),
              ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DownTrianglePainter extends CustomPainter {
  _DownTrianglePainter({required this.fill, required this.border});

  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    final Path strokePath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);
    canvas.drawPath(
      strokePath,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _DownTrianglePainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.border != border;
}

class _Puck3DPainter extends CustomPainter {
  _Puck3DPainter({
    required this.faceColor,
    required this.rimColor,
    required this.completed,
    required this.isActive,
    required this.selected,
    required this.pressed,
    required this.phase,
    required this.isDark,
  });

  final Color faceColor;
  final Color rimColor;
  final bool completed;
  final bool isActive;
  final bool selected;
  final bool pressed;
  final double phase;
  final bool isDark;

  void _drawFourPointSparkle(Canvas canvas, Offset c, double r, Paint p) {
    final Path star = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(star, p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2 - 3;
    const double rx = 36.0;
    const double ry = 30.0;
    final double extrude = pressed ? 3.0 : 8.0;
    final double shiftY = pressed ? 5.0 : 0.0;

    // Active / selected orbiting halo ring + progress sweep + orbiting sparkle
    // beacon (matched to `duo_lesson_ring_progress.riv`).
    if (isActive || selected) {
      final double pulse = 1.0 + math.sin(phase * 2 * math.pi) * 0.04;
      final Rect haloRect = Rect.fromCenter(
        center: Offset(cx, cy + 4),
        width: (rx * 2 + 18) * pulse,
        height: (ry * 2 + 18) * pulse,
      );
      canvas.drawOval(
        haloRect,
        Paint()
          ..color = faceColor.withValues(alpha: isDark ? 0.28 : 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0,
      );
      if (isActive) {
        final double startAngle = phase * 2 * math.pi - math.pi / 2;
        canvas.drawArc(
          haloRect,
          startAngle,
          math.pi * 0.72,
          false,
          Paint()
            ..color = const Color(0xFFE3A95F).withValues(alpha: 0.92)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.2
            ..strokeCap = StrokeCap.round,
        );
        // Orbiting 4-point beacon spark riding the leading edge of the arc
        final double ba = startAngle + math.pi * 0.72;
        final Offset beacon = Offset(
          haloRect.center.dx + (haloRect.width / 2) * math.cos(ba),
          haloRect.center.dy + (haloRect.height / 2) * math.sin(ba),
        );
        _drawFourPointSparkle(
          canvas,
          beacon,
          5.2,
          Paint()..color = const Color(0xFFFFE59E),
        );
      }
    }

    // Soft ambient ground shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + extrude + shiftY + 5),
        width: rx * 1.92,
        height: ry * 1.82,
      ),
      Paint()..color = Colors.black.withValues(alpha: isDark ? 0.28 : 0.10),
    );

    // 3D cylinder extrusion rim
    final Rect bottomOval = Rect.fromCenter(
      center: Offset(cx, cy + extrude + shiftY),
      width: rx * 2,
      height: ry * 2,
    );
    final Paint rimPaint = Paint()..color = rimColor;
    canvas.drawRect(
      Rect.fromLTRB(cx - rx, cy + shiftY, cx + rx, cy + extrude + shiftY),
      rimPaint,
    );
    canvas.drawOval(bottomOval, rimPaint);

    // Top coin face
    final Rect topOval = Rect.fromCenter(
      center: Offset(cx, cy + shiftY),
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(topOval, Paint()..color = faceColor);

    // Glossy inner bevel ring + specular diagonal sheen (matching Duolingo screenshot)
    canvas.save();
    canvas.clipPath(Path()..addOval(topOval));

    if (completed || isActive) {
      // Diagonal soft specular sheen bar
      canvas.save();
      canvas.translate(cx, cy + shiftY);
      canvas.rotate(-0.55);
      canvas.drawRect(
        const Rect.fromLTWH(-10, -42, 13, 84),
        Paint()..color = Colors.white.withValues(alpha: 0.16),
      );
      canvas.drawRect(
        const Rect.fromLTWH(8, -42, 5, 84),
        Paint()..color = Colors.white.withValues(alpha: 0.10),
      );
      canvas.restore();
    }

    // Inner bevel ring
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + shiftY),
        width: rx * 1.62,
        height: ry * 1.60,
      ),
      Paint()
        ..color = Colors.white.withValues(
          alpha: (completed || isActive) ? 0.22 : (isDark ? 0.07 : 0.36),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
    canvas.restore();

    // Twinkling 4-point sparkles on completed pucks (matching Duolingo's check coins!)
    if (completed) {
      final double tw1 = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(phase * 2 * math.pi));
      final double tw2 = 0.45 + 0.55 * (0.5 + 0.5 * math.cos(phase * 2 * math.pi));
      _drawFourPointSparkle(
        canvas,
        Offset(cx - 19, cy + shiftY - 12),
        5.5 * (0.8 + 0.3 * tw1),
        Paint()..color = Colors.white.withValues(alpha: 0.88 * tw1),
      );
      _drawFourPointSparkle(
        canvas,
        Offset(cx + 20, cy + shiftY + 10),
        4.2 * (0.8 + 0.3 * tw2),
        Paint()..color = const Color(0xFFFFF3CC).withValues(alpha: 0.85 * tw2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Puck3DPainter oldDelegate) =>
      oldDelegate.faceColor != faceColor ||
      oldDelegate.rimColor != rimColor ||
      oldDelegate.completed != completed ||
      oldDelegate.isActive != isActive ||
      oldDelegate.selected != selected ||
      oldDelegate.pressed != pressed ||
      oldDelegate.phase != phase ||
      oldDelegate.isDark != isDark;
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. 3D ILLUSTRATED TREASURE CHEST (`duolingo_treasure_chest_3d.riv`)
// ─────────────────────────────────────────────────────────────────────────────

class DuolingoTreasureChest3D extends StatefulWidget {
  const DuolingoTreasureChest3D({
    super.key,
    required this.readyToClaim,
    required this.claimed,
    required this.selected,
    required this.unitColor,
    required this.ambientPhase,
    required this.onTap,
  });

  final bool readyToClaim;
  final bool claimed;
  final bool selected;
  final Color unitColor;
  final double ambientPhase;
  final VoidCallback onTap;

  @override
  State<DuolingoTreasureChest3D> createState() => _DuolingoTreasureChest3DState();
}

class _DuolingoTreasureChest3DState extends State<DuolingoTreasureChest3D>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final double rock = (!reduced && widget.readyToClaim && !widget.claimed)
        ? math.sin(widget.ambientPhase * 2 * math.pi) * 0.055
        : 0.0;
    final double hop = (!reduced && widget.readyToClaim && !widget.claimed)
        ? -math.max(0.0, math.sin(widget.ambientPhase * 2 * math.pi)) * 4.0
        : 0.0;

    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!widget.readyToClaim && !widget.claimed && !reduced) {
            HapticFeedback.selectionClick();
            _shakeCtrl.forward(from: 0);
          } else {
            HapticFeedback.mediumImpact();
          }
          widget.onTap();
        },
        child: AnimatedBuilder(
          animation: _shakeCtrl,
          builder: (BuildContext context, Widget? child) {
            final double s = _shakeCtrl.value;
            final double dx = (reduced || s == 0 || s == 1)
                ? 0.0
                : math.sin(s * math.pi * 5) * (1.0 - s) * 6.5;
            return Transform.translate(offset: Offset(dx, hop), child: child);
          },
          child: AnimatedScale(
            duration: reduced ? Duration.zero : const Duration(milliseconds: 140),
            curve: const Cubic(0.23, 1.0, 0.32, 1.0),
            scale: _pressed ? 0.94 : (widget.selected ? 1.06 : 1.0),
            child: Transform.rotate(
              angle: rock,
              child: SizedBox(
                width: 96,
                height: 92,
                child: CustomPaint(
                  painter: _TreasureChest3DPainter(
                    readyToClaim: widget.readyToClaim,
                    claimed: widget.claimed,
                    unitColor: widget.unitColor,
                    phase: reduced ? 0.3 : widget.ambientPhase,
                    isDark: isDark,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TreasureChest3DPainter extends CustomPainter {
  _TreasureChest3DPainter({
    required this.readyToClaim,
    required this.claimed,
    required this.unitColor,
    required this.phase,
    required this.isDark,
  });

  final bool readyToClaim;
  final bool claimed;
  final Color unitColor;
  final double phase;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final bool lit = readyToClaim || claimed;

    // 3D pedestal base (just like Duolingo's dark rounded square pad under the chest)
    final RRect padLip = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, 74), width: 84, height: 26),
      const Radius.circular(10),
    );
    final RRect padTop = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, 69), width: 84, height: 24),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      padLip,
      Paint()..color = isDark ? const Color(0xFF19120F) : const Color(0xFFCBBBA9),
    );
    canvas.drawRRect(
      padTop,
      Paint()..color = isDark ? const Color(0xFF2B201B) : const Color(0xFFE5DACD),
    );

    final Color boxColor = lit
        ? unitColor
        : (isDark ? const Color(0xFF3A2C26) : const Color(0xFFD7CBC0));
    final Color strapColor = claimed
        ? const Color(0xFFE3A95F)
        : (readyToClaim
            ? const Color(0xFFF0BE78)
            : (isDark ? const Color(0xFF56433B) : const Color(0xFFBEB0A3)));
    final Color lidColor = claimed
        ? const Color(0xFFD5924E)
        : (readyToClaim
            ? Color.lerp(unitColor, Colors.white, 0.22)!
            : (isDark ? const Color(0xFF4A3830) : const Color(0xFFE6DDD4)));

    // Radiant golden aura + rotating sunburst rays when ready or opened
    // (matched to `duo_chest_open_rays.riv` & Duolingo 1376352273).
    if (lit) {
      final double glowAlpha = 0.22 + 0.14 * math.sin(phase * 2 * math.pi);
      canvas.drawCircle(
        Offset(cx, 42),
        42,
        Paint()..color = const Color(0xFFE3A95F).withValues(alpha: glowAlpha),
      );
      canvas.save();
      canvas.translate(cx, 38);
      canvas.rotate(phase * 2 * math.pi * 0.5);
      final Paint rayPaint = Paint()
        ..color = const Color(0xFFFFE59E).withValues(alpha: claimed ? 0.48 : 0.28);
      for (int i = 0; i < 8; i++) {
        canvas.save();
        canvas.rotate(i * math.pi / 4);
        final Path ray = Path()
          ..moveTo(0, 0)
          ..lineTo(-5, -42)
          ..lineTo(5, -42)
          ..close();
        canvas.drawPath(ray, rayPaint);
        canvas.restore();
      }
      canvas.restore();
    } else {
      // Soft metallic idle glint so locked chest still reads tactile & inviting
      final double glint = 0.16 + 0.18 * (0.5 + 0.5 * math.sin(phase * 2 * math.pi));
      canvas.drawCircle(
        Offset(cx + 18, 30),
        3.2,
        Paint()..color = Colors.white.withValues(alpha: glint),
      );
    }

    // Chest lower box
    final RRect boxRRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, 54), width: 64, height: 34),
      const Radius.circular(7),
    );
    canvas.drawRRect(boxRRect, Paint()..color = boxColor);

    // Recessed inner panel
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 55), width: 44, height: 22),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.14),
    );

    // Vertical brass straps
    for (final double sx in <double>[-21, 21]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx + sx, 54), width: 8, height: 34),
          const Radius.circular(2),
        ),
        Paint()..color = strapColor,
      );
    }

    // Lid lift when claimed or breathing when ready
    final double lidLift = claimed
        ? -7.0
        : (readyToClaim ? -2.0 * (0.5 + 0.5 * math.sin(phase * 2 * math.pi)) : 0.0);

    if (claimed) {
      // Golden treasure light strip inside open seam
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, 36), width: 56, height: 7),
        Paint()..color = const Color(0xFFFFE59E),
      );
    }

    // Chest top lid + ears (matching Duolingo chest silhouette)
    final double lidY = 30 + lidLift;
    for (final double ex in <double>[-21, 21]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx + ex, lidY - 10), width: 13, height: 10),
          const Radius.circular(3),
        ),
        Paint()..color = strapColor,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, lidY), width: 70, height: 18),
        const Radius.circular(6),
      ),
      Paint()..color = lidColor,
    );

    // Central keyhole lock plate
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, lidY + 4), width: 16, height: 15),
        const Radius.circular(4),
      ),
      Paint()..color = lit ? const Color(0xFFFFE5A8) : strapColor,
    );
    canvas.drawCircle(
      Offset(cx, lidY + 3),
      2.6,
      Paint()..color = isDark ? const Color(0xFF241712) : const Color(0xFF6B3D25),
    );

    // Twinkling 4-point sparkle on chest
    if (lit) {
      final double s = 4.5 + 1.8 * math.sin(phase * 2 * math.pi);
      final Offset sc = Offset(cx + 22, 46);
      final Path star = Path()
        ..moveTo(sc.dx, sc.dy - s)
        ..lineTo(sc.dx + 1.5, sc.dy - 1.5)
        ..lineTo(sc.dx + s, sc.dy)
        ..lineTo(sc.dx + 1.5, sc.dy + 1.5)
        ..lineTo(sc.dx, sc.dy + s)
        ..lineTo(sc.dx - 1.5, sc.dy + 1.5)
        ..lineTo(sc.dx - s, sc.dy)
        ..lineTo(sc.dx - 1.5, sc.dy - 1.5)
        ..close();
      canvas.drawPath(star, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _TreasureChest3DPainter oldDelegate) =>
      oldDelegate.readyToClaim != readyToClaim ||
      oldDelegate.claimed != claimed ||
      oldDelegate.unitColor != unitColor ||
      oldDelegate.phase != phase ||
      oldDelegate.isDark != isDark;
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. MASCOT ON 3D PEDESTAL STAGE (`duolingo_mascot_pedestal.riv`)
// ─────────────────────────────────────────────────────────────────────────────

class DuolingoMascotPedestal extends StatelessWidget {
  const DuolingoMascotPedestal({
    super.key,
    required this.mood,
    required this.ambientPhase,
    required this.onTap,
  });

  final SheepMood mood;
  final double ambientPhase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final double shadowScale = reduced
        ? 1.0
        : (0.94 + 0.06 * math.cos(ambientPhase * 2 * math.pi));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 118,
        height: 118,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: <Widget>[
            // 3D elliptical pedestal stage (matching Duo's circular base disc)
            Positioned(
              bottom: 2,
              child: Container(
                width: 102,
                height: 36,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A120F) : const Color(0xFFCBBBA9),
                  borderRadius: const BorderRadius.all(Radius.elliptical(102, 36)),
                ),
              ),
            ),
            Positioned(
              bottom: 7,
              child: Container(
                width: 102,
                height: 34,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C201B) : const Color(0xFFE9DFD3),
                  borderRadius: const BorderRadius.all(Radius.elliptical(102, 34)),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.70),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Transform.scale(
                    scaleX: shadowScale,
                    child: Container(
                      width: 62,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.10),
                        borderRadius: const BorderRadius.all(Radius.elliptical(62, 14)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 14,
              child: AwassiSheepMascot(
                mood: mood,
                size: 98,
              ),
            ),
            // Floating ambient cheer sparkles around Nuri (`duo_mascot_cheer_burst.riv`)
            if (!reduced)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _MascotCheerSparklesPainter(
                      phase: ambientPhase,
                      celebrating: mood == SheepMood.celebrate || mood == SheepMood.happy,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MascotCheerSparklesPainter extends CustomPainter {
  _MascotCheerSparklesPainter({
    required this.phase,
    required this.celebrating,
  });

  final double phase;
  final bool celebrating;

  void _star(Canvas canvas, Offset c, double r, Color color) {
    final Path p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final List<(double x, double y, double r, Color col, double shift)> pts =
        <(double, double, double, Color, double)>[
      (16, 30, celebrating ? 6.5 : 4.2, const Color(0xFFE3A95F), 0.0),
      (102, 26, celebrating ? 7.0 : 4.6, const Color(0xFF93452B), 0.3),
      (12, 68, celebrating ? 5.0 : 3.2, const Color(0xFF4A6FA5), 0.55),
      (106, 62, celebrating ? 5.6 : 3.6, const Color(0xFFC17D3C), 0.78),
    ];
    for (final (double x, double y, double r, Color col, double shift) in pts) {
      final double w = math.sin((phase + shift) * 2 * math.pi);
      final double scale = 0.65 + 0.45 * (0.5 + 0.5 * w);
      final double dy = w * (celebrating ? -6.0 : -3.0);
      _star(
        canvas,
        Offset(x, y + dy),
        r * scale,
        col.withValues(alpha: celebrating ? 0.92 : 0.48),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MascotCheerSparklesPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.celebrating != celebrating;
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. UNIT FINALE 3D CROWNED GEMSTONE TROPHY (`duolingo_unit_trophy_chalice.riv`)
// ─────────────────────────────────────────────────────────────────────────────

class DuolingoUnitTrophyChalice extends StatefulWidget {
  const DuolingoUnitTrophyChalice({
    super.key,
    required this.unitNumber,
    required this.unlocked,
    required this.selected,
    required this.unitColor,
    required this.unitLipColor,
    required this.ambientPhase,
    required this.onTap,
  });

  final int unitNumber;
  final bool unlocked;
  final bool selected;
  final Color unitColor;
  final Color unitLipColor;
  final double ambientPhase;
  final VoidCallback onTap;

  @override
  State<DuolingoUnitTrophyChalice> createState() =>
      _DuolingoUnitTrophyChaliceState();
}

class _DuolingoUnitTrophyChaliceState extends State<DuolingoUnitTrophyChalice>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final double floatY = (!reduced && widget.unlocked)
        ? math.sin(widget.ambientPhase * 2 * math.pi) * -3.5
        : 0.0;

    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!widget.unlocked && !reduced) {
            HapticFeedback.selectionClick();
            _shakeCtrl.forward(from: 0);
          } else {
            HapticFeedback.mediumImpact();
          }
          widget.onTap();
        },
        child: AnimatedBuilder(
          animation: _shakeCtrl,
          builder: (BuildContext context, Widget? child) {
            final double s = _shakeCtrl.value;
            final double dx = (reduced || s == 0 || s == 1)
                ? 0.0
                : math.sin(s * math.pi * 5) * (1.0 - s) * 6.5;
            return Transform.translate(offset: Offset(dx, floatY), child: child);
          },
          child: AnimatedScale(
            duration: reduced ? Duration.zero : const Duration(milliseconds: 150),
            curve: const Cubic(0.23, 1.0, 0.32, 1.0),
            scale: _pressed ? 0.94 : (widget.selected ? 1.06 : 1.0),
            child: SizedBox(
              width: 118,
              height: 108,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  CustomPaint(
                    size: const Size(118, 108),
                    painter: _UnitTrophyChalicePainter(
                      unlocked: widget.unlocked,
                      unitColor: widget.unitColor,
                      unitLipColor: widget.unitLipColor,
                      phase: reduced ? 0.2 : widget.ambientPhase,
                      isDark: isDark,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      '${widget.unitNumber}',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                        color: widget.unlocked
                            ? Colors.white
                            : (isDark
                                ? const Color(0xFF7D695E)
                                : const Color(0xFF9C8C7E)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UnitTrophyChalicePainter extends CustomPainter {
  _UnitTrophyChalicePainter({
    required this.unlocked,
    required this.unitColor,
    required this.unitLipColor,
    required this.phase,
    required this.isDark,
  });

  final bool unlocked;
  final Color unitColor;
  final Color unitLipColor;
  final double phase;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;

    final Color cupLight = unlocked
        ? Color.lerp(unitColor, Colors.white, 0.36)!
        : (isDark ? const Color(0xFF3D2E27) : const Color(0xFFE4DCD3));
    final Color cupMid = unlocked
        ? Color.lerp(unitColor, const Color(0xFFE3A95F), 0.32)!
        : (isDark ? const Color(0xFF31241E) : const Color(0xFFD5CBBF));
    final Color cupDark = unlocked
        ? unitLipColor
        : (isDark ? const Color(0xFF211713) : const Color(0xFFBEB2A5));
    final Color gemMain = unlocked
        ? unitColor
        : (isDark ? const Color(0xFF4B3931) : const Color(0xFFCEC3B6));
    final Color gemFacet = unlocked
        ? Color.lerp(unitColor, Colors.white, 0.26)!
        : (isDark ? const Color(0xFF5A453C) : const Color(0xFFDDD4C9));

    if (unlocked) {
      // Rotating sunburst rays + floating confetti ribbons (`duo_trophy_confetti_burst.riv`)
      final double pulse = 0.92 + 0.10 * math.sin(phase * 2 * math.pi);
      canvas.drawCircle(
        Offset(cx, 50),
        46 * pulse,
        Paint()..color = const Color(0xFFE3A95F).withValues(alpha: 0.22),
      );
      canvas.save();
      canvas.translate(cx, 50);
      canvas.rotate(phase * 2 * math.pi * 0.35);
      final Paint rayP = Paint()..color = const Color(0xFFFFE59E).withValues(alpha: 0.34);
      for (int i = 0; i < 8; i++) {
        canvas.save();
        canvas.rotate(i * math.pi / 4);
        final Path r = Path()
          ..moveTo(0, 0)
          ..lineTo(-5, -50)
          ..lineTo(5, -50)
          ..close();
        canvas.drawPath(r, rayP);
        canvas.restore();
      }
      canvas.restore();
      final List<(double x, double y, Color col, double ang)> ribbons =
          <(double, double, Color, double)>[
        (16, 22, const Color(0xFF93452B), -0.4),
        (102, 24, const Color(0xFF4A6FA5), 0.35),
        (20, 74, const Color(0xFFC17D3C), 0.3),
        (98, 72, const Color(0xFF76546A), -0.35),
      ];
      for (int i = 0; i < ribbons.length; i++) {
        final (double rx, double ry, Color rc, double ra) = ribbons[i];
        final double dy = math.sin((phase + i * 0.25) * 2 * math.pi) * -5.0;
        canvas.save();
        canvas.translate(rx, ry + dy);
        canvas.rotate(ra + math.sin((phase + i * 0.2) * 2 * math.pi) * 0.22);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-5, -2.5, 10, 5),
            const Radius.circular(2),
          ),
          Paint()..color = rc,
        );
        canvas.restore();
      }
    }

    // Ground contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, 98), width: 64, height: 14),
      Paint()..color = Colors.black.withValues(alpha: isDark ? 0.28 : 0.10),
    );

    // Winged handles (left & right, matching Duolingo trophy handles!)
    final Path wingL = Path()
      ..moveTo(cx - 24, 42)
      ..lineTo(cx - 50, 34)
      ..quadraticBezierTo(cx - 44, 56, cx - 20, 62)
      ..close();
    final Path wingR = Path()
      ..moveTo(cx + 24, 42)
      ..lineTo(cx + 50, 34)
      ..quadraticBezierTo(cx + 44, 56, cx + 20, 62)
      ..close();
    canvas.drawPath(wingL, Paint()..color = cupLight);
    canvas.drawPath(wingR, Paint()..color = cupLight);

    // Inner wing cutouts
    canvas.drawCircle(
      Offset(cx - 33, 47),
      4.5,
      Paint()..color = isDark ? const Color(0xFF211612) : const Color(0xFFF8F2EA),
    );
    canvas.drawCircle(
      Offset(cx + 33, 47),
      4.5,
      Paint()..color = isDark ? const Color(0xFF211612) : const Color(0xFFF8F2EA),
    );

    // Stepped 3D pedestal base & stem
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, 92), width: 46, height: 14),
      Paint()..color = cupDark,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, 87), width: 42, height: 12),
      Paint()..color = cupLight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 78), width: 16, height: 14),
        const Radius.circular(5),
      ),
      Paint()..color = cupMid,
    );

    // Faceted gemstone nested in the top of the chalice (matching Duolingo trophy!)
    final Path gem = Path()
      ..moveTo(cx, 12)
      ..lineTo(cx + 25, 26)
      ..lineTo(cx + 22, 44)
      ..lineTo(cx - 22, 44)
      ..lineTo(cx - 25, 26)
      ..close();
    canvas.drawPath(gem, Paint()..color = gemMain);

    final Path facetLeft = Path()
      ..moveTo(cx, 12)
      ..lineTo(cx - 25, 26)
      ..lineTo(cx - 6, 35)
      ..close();
    canvas.drawPath(facetLeft, Paint()..color = gemFacet);

    final Path facetShine = Path()
      ..moveTo(cx - 12, 23)
      ..lineTo(cx + 4, 29)
      ..lineTo(cx - 10, 34)
      ..close();
    canvas.drawPath(
      facetShine,
      Paint()..color = Colors.white.withValues(alpha: unlocked ? 0.65 : 0.25),
    );

    // Chalice bowl front
    final Path bowl = Path()
      ..moveTo(cx - 28, 38)
      ..quadraticBezierTo(cx, 44, cx + 28, 38)
      ..quadraticBezierTo(cx + 26, 72, cx, 75)
      ..quadraticBezierTo(cx - 26, 72, cx - 28, 38)
      ..close();
    canvas.drawPath(bowl, Paint()..color = cupMid);

    // Rim lip curve
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, 38), width: 56, height: 10),
      0,
      math.pi,
      false,
      Paint()
        ..color = cupLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );

    if (unlocked) {
      final double tw = 0.5 + 0.5 * math.sin(phase * 2 * math.pi);
      canvas.drawCircle(
        Offset(cx - 38, 22),
        2.5 + 1.2 * tw,
        Paint()..color = const Color(0xFFFFE59E),
      );
      canvas.drawCircle(
        Offset(cx + 38, 25),
        2.2 + 1.2 * (1 - tw),
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _UnitTrophyChalicePainter oldDelegate) =>
      oldDelegate.unlocked != unlocked ||
      oldDelegate.unitColor != unitColor ||
      oldDelegate.unitLipColor != unitLipColor ||
      oldDelegate.phase != phase ||
      oldDelegate.isDark != isDark;
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. DUOLINGO SPEECH CALLOUT POPOVER (`duolingo_callout_banner.riv`)
// ─────────────────────────────────────────────────────────────────────────────

class DuolingoCalloutPopover extends StatelessWidget {
  const DuolingoCalloutPopover({
    super.key,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.color,
    required this.lipColor,
    required this.pointerDx,
    required this.locked,
    required this.onPressedCta,
  });

  final String title;
  final String subtitle;
  final String ctaLabel;
  final Color color;
  final Color lipColor;
  final double pointerDx;
  final bool locked;
  final VoidCallback? onPressedCta;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Color cardColor = locked
        ? (isDark ? const Color(0xFF332620) : const Color(0xFFEAE1D7))
        : color;
    final Color cardLip = locked
        ? (isDark ? const Color(0xFF211814) : const Color(0xFFCEC0B2))
        : lipColor;
    final Color textColor = locked
        ? (isDark ? const Color(0xFFF4EAE2) : const Color(0xFF3B261A))
        : Colors.white;

    return TweenAnimationBuilder<double>(
      duration: reduced ? Duration.zero : const Duration(milliseconds: 190),
      curve: const Cubic(0.23, 1.0, 0.32, 1.0),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (BuildContext context, double t, Widget? child) {
        final double scale = 0.94 + 0.06 * t;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            alignment: Alignment(
              (pointerDx / 150.0).clamp(-0.75, 0.75),
              -1.0,
            ),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Upward triangle pointer aimed right at the tapped puck / chest / trophy
            Align(
              alignment: Alignment.center,
              child: Transform.translate(
                offset: Offset(pointerDx.clamp(-110.0, 110.0), 1),
                child: CustomPaint(
                  size: const Size(22, 11),
                  painter: _UpTrianglePainter(color: cardColor),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: cardLip,
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Newsreader',
                      fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                      fontSize: 18.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textColor.withValues(alpha: 0.86),
                    ),
                  ),
                  if (onPressedCta != null) ...<Widget>[
                    const SizedBox(height: 14),
                    TactileButton(
                      onPressed: onPressedCta,
                      color: Colors.white,
                      lipColor: const Color(0xFFDCCEC0),
                      borderRadius: 14,
                      lipHeight: 4,
                      minHeight: 46,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      child: Center(
                        child: Text(
                          ctaLabel,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: locked ? const Color(0xFF8A7A6D) : color,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpTrianglePainter extends CustomPainter {
  _UpTrianglePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _UpTrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. ANIMATED TOP STAT HUD CUSTOM ICONS (`duolingo_streak_flame_hud.riv` +
//    `duolingo_jyoti_gem_hud.riv` + `grace_day_shield.riv`)
// ─────────────────────────────────────────────────────────────────────────────

enum DuolingoHudBadgeKind { jyotiGem, streakFlame, graceShield }

class DuolingoAnimatedHudIcon extends StatefulWidget {
  const DuolingoAnimatedHudIcon({
    super.key,
    required this.kind,
    this.size = 20,
  });

  final DuolingoHudBadgeKind kind;
  final double size;

  @override
  State<DuolingoAnimatedHudIcon> createState() =>
      _DuolingoAnimatedHudIconState();
}

class _DuolingoAnimatedHudIconState extends State<DuolingoAnimatedHudIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduced && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!_reduced && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduced) {
      return CustomPaint(
        size: Size.square(widget.size),
        painter: _HudBadgePainter(kind: widget.kind, t: 0.25),
      );
    }
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (BuildContext context, _) {
        return CustomPaint(
          size: Size.square(widget.size),
          painter: _HudBadgePainter(kind: widget.kind, t: _ctrl.value),
        );
      },
    );
  }
}

class _HudBadgePainter extends CustomPainter {
  _HudBadgePainter({required this.kind, required this.t});

  final DuolingoHudBadgeKind kind;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double cx = w / 2;
    final double cy = h / 2;

    switch (kind) {
      case DuolingoHudBadgeKind.jyotiGem:
        // Faceted hexagonal amber/gold gem (matching Duolingo top-right gem!)
        final Path hex = Path()
          ..moveTo(cx, h * 0.06)
          ..lineTo(w * 0.90, h * 0.28)
          ..lineTo(w * 0.90, h * 0.72)
          ..lineTo(cx, h * 0.94)
          ..lineTo(w * 0.10, h * 0.72)
          ..lineTo(w * 0.10, h * 0.28)
          ..close();
        canvas.drawPath(hex, Paint()..color = const Color(0xFFC17D3C));

        final Path facetL = Path()
          ..moveTo(cx, h * 0.08)
          ..lineTo(w * 0.12, h * 0.29)
          ..lineTo(w * 0.12, h * 0.70)
          ..lineTo(cx, cy)
          ..close();
        canvas.drawPath(facetL, Paint()..color = const Color(0xFFE3A95F));

        final Path facetTop = Path()
          ..moveTo(cx, h * 0.18)
          ..lineTo(w * 0.74, h * 0.36)
          ..lineTo(cx, h * 0.54)
          ..lineTo(w * 0.26, h * 0.36)
          ..close();
        canvas.drawPath(
          facetTop,
          Paint()
            ..color = Colors.white.withValues(
              alpha: 0.48 + 0.30 * math.sin(t * 2 * math.pi),
            ),
        );
      case DuolingoHudBadgeKind.streakFlame:
        // Two-tone flickering flame (matching Duolingo streak flame!)
        final double sy = 0.96 + 0.06 * math.sin(t * 2 * math.pi);
        canvas.save();
        canvas.translate(cx, h * 0.92);
        canvas.scale(1.0, sy);
        canvas.translate(-cx, -h * 0.92);

        final Path outer = Path()
          ..moveTo(cx, h * 0.06)
          ..quadraticBezierTo(w * 0.92, h * 0.44, w * 0.84, h * 0.70)
          ..quadraticBezierTo(w * 0.76, h * 0.94, cx, h * 0.94)
          ..quadraticBezierTo(w * 0.24, h * 0.94, w * 0.16, h * 0.70)
          ..quadraticBezierTo(w * 0.10, h * 0.46, cx, h * 0.06)
          ..close();
        canvas.drawPath(outer, Paint()..color = const Color(0xFFD96236));

        final Path inner = Path()
          ..moveTo(cx, h * 0.38)
          ..quadraticBezierTo(w * 0.72, h * 0.60, w * 0.66, h * 0.78)
          ..quadraticBezierTo(cx, h * 0.94, w * 0.34, h * 0.78)
          ..quadraticBezierTo(w * 0.28, h * 0.60, cx, h * 0.38)
          ..close();
        canvas.drawPath(inner, Paint()..color = const Color(0xFFFFC452));
        // Rising warm ember spark (`duo_streak_fire_upgrade.riv`)
        final double ep = t;
        canvas.drawCircle(
          Offset(cx + w * 0.16 * math.sin(ep * 2 * math.pi), h * (0.34 - ep * 0.30)),
          w * 0.08 * (1.0 - ep * 0.4),
          Paint()..color = const Color(0xFFFFE59E).withValues(alpha: (1.0 - ep) * 0.92),
        );
        canvas.restore();
      case DuolingoHudBadgeKind.graceShield:
        // Two-tone heraldic shield with warm pulse
        final Path shield = Path()
          ..moveTo(cx, h * 0.08)
          ..lineTo(w * 0.86, h * 0.22)
          ..quadraticBezierTo(w * 0.84, h * 0.68, cx, h * 0.94)
          ..quadraticBezierTo(w * 0.16, h * 0.68, w * 0.14, h * 0.22)
          ..close();
        canvas.drawPath(shield, Paint()..color = const Color(0xFF4A6FA5));
        final Path leftHalf = Path()
          ..moveTo(cx, h * 0.08)
          ..lineTo(cx, h * 0.94)
          ..quadraticBezierTo(w * 0.16, h * 0.68, w * 0.14, h * 0.22)
          ..close();
        canvas.drawPath(leftHalf, Paint()..color = const Color(0xFF6389C0));
        // Subtle cross highlight
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: w * 0.13, height: h * 0.42),
            const Radius.circular(2),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.92),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, h * 0.44),
              width: w * 0.36,
              height: h * 0.13,
            ),
            const Radius.circular(2),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.92),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _HudBadgePainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.t != t;
}

// ─────────────────────────────────────────────────────────────────────────────
// 7. FLYING JYOTI GEM BURST OVERLAY (`duo_gem_fly_burst.riv` / Duolingo 1632153786)
// ─────────────────────────────────────────────────────────────────────────────

/// One-shot reward celebration overlay matching `duo_gem_fly_burst.riv`:
/// launches 7 staggered faceted golden Jyoti gems & 4-point sparkles along
/// curved upward Bezier arcs straight toward the top-left HUD gem counter.
///
/// Trigger a new burst by incrementing [burstId].
class DuolingoRewardBurstOverlay extends StatefulWidget {
  const DuolingoRewardBurstOverlay({
    super.key,
    required this.burstId,
    required this.label,
  });

  final int burstId;
  final String label;

  @override
  State<DuolingoRewardBurstOverlay> createState() =>
      _DuolingoRewardBurstOverlayState();
}

class _DuolingoRewardBurstOverlayState extends State<DuolingoRewardBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
  }

  @override
  void didUpdateWidget(covariant DuolingoRewardBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.burstId != oldWidget.burstId && widget.burstId > 0) {
      final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (!reduced) {
        _ctrl.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.burstId == 0) return const SizedBox.shrink();
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduced) return const SizedBox.shrink();

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (BuildContext context, _) {
          if (_ctrl.value <= 0 || _ctrl.value >= 1.0) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            size: Size.infinite,
            painter: _GemFlyBurstPainter(t: _ctrl.value),
          );
        },
      ),
    );
  }
}

class _GemFlyBurstPainter extends CustomPainter {
  _GemFlyBurstPainter({required this.t});

  final double t;

  void _drawGem(Canvas canvas, Offset c, double size, Color fill, Color facet) {
    final Path hex = Path()
      ..moveTo(c.dx, c.dy - size)
      ..lineTo(c.dx + size * 0.78, c.dy - size * 0.42)
      ..lineTo(c.dx + size * 0.78, c.dy + size * 0.42)
      ..lineTo(c.dx, c.dy + size)
      ..lineTo(c.dx - size * 0.78, c.dy + size * 0.42)
      ..lineTo(c.dx - size * 0.78, c.dy - size * 0.42)
      ..close();
    canvas.drawPath(hex, Paint()..color = fill);
    final Path top = Path()
      ..moveTo(c.dx, c.dy - size * 0.8)
      ..lineTo(c.dx + size * 0.56, c.dy - size * 0.25)
      ..lineTo(c.dx, c.dy + size * 0.22)
      ..lineTo(c.dx - size * 0.56, c.dy - size * 0.25)
      ..close();
    canvas.drawPath(top, Paint()..color = facet);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Offset start = Offset(size.width * 0.50, size.height * 0.56);
    final Offset target = const Offset(82, 34); // Top HUD Jyoti gem pill

    // Expanding center golden ring on launch
    final double ringT = (t / 0.45).clamp(0.0, 1.0);
    if (ringT < 1.0) {
      canvas.drawCircle(
        start,
        24 + ringT * 86,
        Paint()
          ..color = const Color(0xFFE3A95F).withValues(alpha: (1.0 - ringT) * 0.48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0 * (1.0 - ringT),
      );
    }

    // 7 staggered flying gems curving upward to the HUD pill
    for (int i = 0; i < 7; i++) {
      final double delay = i * 0.055;
      final double local = ((t - delay) / 0.62).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1.0) continue;
      final double ease = 1.0 - math.pow(1.0 - local, 3).toDouble();
      final double spreadX = (i - 3) * 34.0;
      final Offset ctrl = Offset(
        size.width * 0.50 + spreadX,
        size.height * (0.24 + (i.isEven ? 0.06 : -0.04)),
      );
      final double u = 1.0 - ease;
      final Offset pos = Offset(
        u * u * start.dx + 2 * u * ease * ctrl.dx + ease * ease * target.dx,
        u * u * start.dy + 2 * u * ease * ctrl.dy + ease * ease * target.dy,
      );
      final double scale = local < 0.2
          ? 0.55 + (local / 0.2) * 0.65
          : 1.2 - ((local - 0.2) / 0.8) * 0.55;
      final double alpha = local > 0.82 ? (1.0 - (local - 0.82) / 0.18) : 1.0;

      _drawGem(
        canvas,
        pos,
        11.0 * scale,
        const Color(0xFFC17D3C).withValues(alpha: alpha),
        const Color(0xFFFFE59E).withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GemFlyBurstPainter oldDelegate) =>
      oldDelegate.t != t;
}
