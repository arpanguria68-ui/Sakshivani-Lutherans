import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reactive mood & Tamagotchi action states backed by Bob's `mascot-designer`
/// Soft Clay 3D **Nuri** pose pack (`assets/mascot/nuri/*.webp`, 232 KB total)
/// and matching OpenRive rig (`awassi_sheep.riv` / `tamagotchi_sheep_actions.riv`).
enum SheepMood {
  idle,
  wave,
  happy,
  sleep,
  eat,
  pet,
  sing,
  pray,
  celebrate,
  think,
  oops,
}

/// Studio-crafted Soft Clay 3D Levant Awassi lamb companion (**Nuri**) with
/// mastered `mascot-designer` motion physics:
/// - All 9 transparent 1024px-aligned `.webp` poses anchored on one ground line
/// - Natural automatic blink splicing (`idle.webp` → `blink.webp`)
/// - Squash-and-stretch around the feet (`Alignment.bottomCenter`), anticipation,
///   overshoot-and-settle hops, and playful tap-poke squish
/// - Full `MediaQuery.disableAnimations` reduced-motion support
class AwassiSheepMascot extends StatefulWidget {
  const AwassiSheepMascot({
    super.key,
    this.mood = SheepMood.idle,
    this.size = 148,
    this.onTap,
  });

  final SheepMood mood;
  final double size;
  final VoidCallback? onTap;

  @override
  State<AwassiSheepMascot> createState() => _AwassiSheepMascotState();
}

class _AwassiSheepMascotState extends State<AwassiSheepMascot>
    with TickerProviderStateMixin {
  static const String _assetDir = 'assets/mascot/nuri';

  late final AnimationController _idleController;
  late final AnimationController _actionController;
  SheepMood _activeAction = SheepMood.idle;
  bool _precached = false;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
    _actionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
    if (_isActionMood(widget.mood)) {
      _activeAction = widget.mood;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduced) {
      if (_idleController.isAnimating) _idleController.stop();
      if (_actionController.isAnimating) _actionController.stop();
    } else {
      if (!_idleController.isAnimating) _idleController.repeat();
      if (_isActionMood(widget.mood) && _actionController.value == 0.0) {
        _playAction(widget.mood);
      }
    }
    if (_precached) return;
    _precached = true;
    for (final String file in const <String>[
      'idle.webp',
      'blink.webp',
      'wave.webp',
      'think.webp',
      'celebrate.webp',
      'oops.webp',
      'sleep.webp',
      'point.webp',
      'love.webp',
    ]) {
      precacheImage(AssetImage('$_assetDir/$file'), context);
    }
  }

  static bool _isActionMood(SheepMood mood) =>
      mood == SheepMood.wave ||
      mood == SheepMood.happy ||
      mood == SheepMood.eat ||
      mood == SheepMood.pet ||
      mood == SheepMood.sing ||
      mood == SheepMood.pray ||
      mood == SheepMood.celebrate ||
      mood == SheepMood.think ||
      mood == SheepMood.oops;

  @override
  void didUpdateWidget(covariant AwassiSheepMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mood != oldWidget.mood && _isActionMood(widget.mood)) {
      _playAction(widget.mood);
    }
  }

  void _playAction(SheepMood mood) {
    _activeAction = mood;
    if (!_reduced) {
      _actionController.forward(from: 0);
    }
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _playAction(SheepMood.happy);
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _idleController.dispose();
    _actionController.dispose();
    super.dispose();
  }

  static String _poseAssetFor(SheepMood mood, {required bool blinking}) {
    return switch (mood) {
      SheepMood.wave => '$_assetDir/wave.webp',
      SheepMood.happy => '$_assetDir/celebrate.webp',
      SheepMood.celebrate => '$_assetDir/celebrate.webp',
      SheepMood.sleep => '$_assetDir/sleep.webp',
      SheepMood.eat => '$_assetDir/wave.webp',
      SheepMood.pet => '$_assetDir/love.webp',
      SheepMood.sing => '$_assetDir/celebrate.webp',
      SheepMood.pray => '$_assetDir/blink.webp',
      SheepMood.think => '$_assetDir/think.webp',
      SheepMood.oops => '$_assetDir/oops.webp',
      SheepMood.idle =>
        blinking ? '$_assetDir/blink.webp' : '$_assetDir/idle.webp',
    };
  }

  @override
  Widget build(BuildContext context) {
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (reduced) {
      final String asset = _poseAssetFor(widget.mood, blinking: false);
      return Semantics(
        label: 'Nuri, Sakshi Vani Awassi lamb companion',
        button: widget.onTap != null,
        child: GestureDetector(
          onTap: _handleTap,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Image.asset(
              asset,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Nuri, Sakshi Vani Awassi lamb companion. Tap to greet.',
      button: true,
      child: GestureDetector(
        onTap: _handleTap,
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            _idleController,
            _actionController,
          ]),
          builder: (BuildContext context, _) {
            final double idleT = _idleController.value;
            final double actionT = _actionController.value;
            final bool actionRunning = _actionController.isAnimating;
            final SheepMood active = actionRunning ? _activeAction : SheepMood.idle;
            final SheepMood visualMood =
                actionRunning ? _activeAction : widget.mood;

            final double breath = math.sin(idleT * math.pi * 2);
            final bool isSleeping =
                widget.mood == SheepMood.sleep && active == SheepMood.idle;
            final bool blinking = visualMood == SheepMood.idle &&
                idleT > 0.66 &&
                idleT < 0.72;

            double hopY = 0;
            double sx = 1.0 - breath * 0.014;
            double sy = 1.0 + breath * 0.020;
            double tiltRad = isSleeping ? 0.028 * breath : 0.016 * breath;
            double auraBoost = 0.0;
            double shadowScale = 1.0;

            if (active == SheepMood.happy) {
              final double arc = math.sin(actionT * math.pi);
              hopY = -arc * widget.size * 0.14;
              if (actionT < 0.16) {
                final double dip = actionT / 0.16;
                sy = 1.0 - dip * 0.10;
                sx = 1.0 + dip * 0.08;
              } else if (actionT < 0.78) {
                sy = 1.0 + arc * 0.06;
                sx = 1.0 - arc * 0.04;
              } else {
                final double land = math.sin((actionT - 0.78) / 0.22 * math.pi);
                sy = 1.0 - land * 0.06;
                sx = 1.0 + land * 0.05;
              }
              tiltRad += math.sin(actionT * math.pi * 2) * 0.045;
              auraBoost = arc * 0.18;
              shadowScale = 1.0 - arc * 0.24;
            } else if (active == SheepMood.celebrate) {
              final double doubleHop = math.sin(actionT * math.pi * 2).abs();
              hopY = -doubleHop * widget.size * 0.16;
              sy = 1.0 + doubleHop * 0.07;
              sx = 1.0 - doubleHop * 0.05;
              tiltRad += math.sin(actionT * math.pi * 4) * 0.04;
              auraBoost = doubleHop * 0.24;
              shadowScale = 1.0 - doubleHop * 0.28;
            } else if (active == SheepMood.eat) {
              tiltRad += math.sin(actionT * math.pi * 6) * 0.055;
              sy = 1.0 - math.sin(actionT * math.pi * 6).abs() * 0.045;
              sx = 1.0 + math.sin(actionT * math.pi * 6).abs() * 0.035;
              auraBoost = math.sin(actionT * math.pi) * 0.14;
            } else if (active == SheepMood.pet) {
              tiltRad += math.sin(actionT * math.pi * 4) * 0.065;
              sx = 1.0 + math.sin(actionT * math.pi * 4).abs() * 0.035;
              sy = 1.0 - math.sin(actionT * math.pi * 4).abs() * 0.025;
              auraBoost = math.sin(actionT * math.pi) * 0.20;
            } else if (active == SheepMood.sing) {
              final double bounce = math.sin(actionT * math.pi * 4).abs();
              hopY = -bounce * widget.size * 0.08;
              tiltRad += math.sin(actionT * math.pi * 4) * 0.05;
              auraBoost = bounce * 0.18;
            } else if (active == SheepMood.pray) {
              tiltRad = 0.035 * math.sin(actionT * math.pi);
              auraBoost = math.sin(actionT * math.pi) * 0.26;
            } else if (active == SheepMood.think ||
                widget.mood == SheepMood.think) {
              tiltRad = -0.05 + breath * 0.02;
              auraBoost = 0.08;
            } else if (active == SheepMood.oops) {
              final double decay = (1.0 - actionT).clamp(0.0, 1.0);
              tiltRad = math.sin(actionT * math.pi * 5) * decay * 0.07;
              sy = 1.0 - math.sin(actionT * math.pi) * 0.05;
              sx = 1.0 + math.sin(actionT * math.pi) * 0.04;
            } else if (active == SheepMood.wave) {
              tiltRad += math.sin(actionT * math.pi * 3) * 0.055;
              sy = 1.0 + math.sin(actionT * math.pi) * 0.04;
              auraBoost = math.sin(actionT * math.pi) * 0.12;
            }

            final String poseAsset = _poseAssetFor(visualMood, blinking: blinking);

            return SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: <Widget>[
                  // Soft radial ambient glow aura behind Nuri
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: <Color>[
                              const Color(0xFFC17D3C).withValues(
                                alpha: ((isDark ? 0.26 : 0.20) + auraBoost)
                                    .clamp(0.05, 0.50),
                              ),
                              const Color(0xFFC17D3C).withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Ground contact shadow anchored directly below hooves
                  Positioned(
                    bottom: widget.size * 0.045,
                    child: Container(
                      width: widget.size * 0.44 * shadowScale,
                      height: widget.size * 0.07 * shadowScale,
                      decoration: BoxDecoration(
                        color: (isDark ? Colors.black : const Color(0xFF6B3D25))
                            .withValues(alpha: isDark ? 0.34 : 0.16),
                        borderRadius: const BorderRadius.all(
                          Radius.elliptical(100, 30),
                        ),
                      ),
                    ),
                  ),
                  // Studio Soft Clay 3D Nuri sprite with feet-anchored squash & stretch
                  Transform.translate(
                    offset: Offset(0, hopY),
                    child: Transform(
                      alignment: const Alignment(0, 0.88),
                      transform: Matrix4.identity()
                        ..rotateZ(tiltRad)
                        ..scaleByDouble(sx, sy, 1.0, 1.0),
                      child: Image.asset(
                        poseAsset,
                        width: widget.size,
                        height: widget.size,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                  // Ambient / action particle overlay (Zzz, hearts, music notes, sparkles)
                  if (active != SheepMood.idle ||
                      isSleeping ||
                      widget.mood == SheepMood.think ||
                      widget.mood == SheepMood.pray)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _NuriParticlePainter(
                            idleT: idleT,
                            actionT: actionT,
                            mood: widget.mood,
                            activeAction: active,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NuriParticlePainter extends CustomPainter {
  _NuriParticlePainter({
    required this.idleT,
    required this.actionT,
    required this.mood,
    required this.activeAction,
    required this.isDark,
  });

  final double idleT;
  final double actionT;
  final SheepMood mood;
  final SheepMood activeAction;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 500.0;
    canvas.save();
    canvas.scale(s, s);

    if (activeAction == SheepMood.pet) {
      final double fade = (1.0 - actionT).clamp(0.0, 1.0);
      _drawHeart(
        canvas,
        Offset(156, 152 - actionT * 58),
        26,
        const Color(0xFFC45C42).withValues(alpha: fade),
      );
      _drawHeart(
        canvas,
        Offset(250, 96 - actionT * 68),
        32,
        const Color(0xFFE39E84).withValues(alpha: fade),
      );
      _drawHeart(
        canvas,
        Offset(346, 146 - actionT * 50),
        24,
        const Color(0xFFC45C42).withValues(alpha: fade),
      );
    } else if (activeAction == SheepMood.eat) {
      final double drift = actionT * 52;
      final double fade = (1.0 - actionT * 0.85).clamp(0.0, 1.0);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(158 + drift, 240 - math.sin(actionT * math.pi) * 26),
          width: 24,
          height: 13,
        ),
        Paint()..color = const Color(0xFF627E4D).withValues(alpha: fade),
      );
      canvas.drawCircle(
        Offset(342 - drift, 232 - math.sin(actionT * math.pi) * 20),
        9,
        Paint()..color = const Color(0xFFF5C97B).withValues(alpha: fade),
      );
    } else if (activeAction == SheepMood.sing) {
      final double rise = actionT * 68;
      final double fade = (1.0 - actionT * 0.78).clamp(0.0, 1.0);
      _drawMusicNote(
        canvas,
        Offset(128, 174 - rise),
        1.1,
        const Color(0xFF93452B).withValues(alpha: fade),
      );
      _drawMusicNote(
        canvas,
        Offset(252, 118 - rise * 0.85),
        0.88,
        const Color(0xFF4A6FA5).withValues(alpha: fade),
      );
      _drawMusicNote(
        canvas,
        Offset(372, 156 - rise * 1.1),
        0.98,
        const Color(0xFFC17D3C).withValues(alpha: fade),
      );
    } else if (activeAction == SheepMood.oops) {
      final double fade = (1.0 - actionT * 0.85).clamp(0.0, 1.0);
      final double dropY = 148 + actionT * 52;
      final Path drop = Path()
        ..moveTo(356, dropY - 22)
        ..quadraticBezierTo(374, dropY + 4, 356, dropY + 14)
        ..quadraticBezierTo(338, dropY + 4, 356, dropY - 22)
        ..close();
      canvas.drawPath(
        drop,
        Paint()..color = const Color(0xFF4A6FA5).withValues(alpha: fade * 0.88),
      );
      canvas.drawCircle(
        Offset(351, dropY - 2),
        4,
        Paint()..color = Colors.white.withValues(alpha: fade * 0.72),
      );
    } else if (activeAction == SheepMood.celebrate ||
        activeAction == SheepMood.happy) {
      final double fade = (1.0 - actionT * 0.72).clamp(0.0, 1.0);
      _drawSparkStar(
        canvas,
        Offset(118, 146 - actionT * 46),
        22,
        const Color(0xFFF5C97B).withValues(alpha: fade),
      );
      _drawSparkStar(
        canvas,
        Offset(382, 140 - actionT * 50),
        20,
        const Color(0xFFE39E84).withValues(alpha: fade),
      );
      _drawSparkStar(
        canvas,
        Offset(250, 74 - actionT * 42),
        24,
        const Color(0xFFF5C97B).withValues(alpha: fade),
      );
    } else if (activeAction == SheepMood.pray || mood == SheepMood.pray) {
      final double pulse =
          math.sin((activeAction == SheepMood.pray ? actionT : idleT) * math.pi);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(250, 82), width: 146, height: 28),
        Paint()
          ..color = const Color(0xFFF5C97B).withValues(alpha: 0.48 + pulse * 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7,
      );
    } else if (activeAction == SheepMood.think || mood == SheepMood.think) {
      final double phase = idleT * math.pi * 2;
      final Color dotCol = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF93452B);
      canvas.drawCircle(
        const Offset(338, 148),
        7 + math.sin(phase) * 1.3,
        Paint()..color = dotCol.withValues(alpha: 0.50),
      );
      canvas.drawCircle(
        const Offset(364, 120),
        10.5 + math.sin(phase + 1.0) * 1.6,
        Paint()..color = dotCol.withValues(alpha: 0.60),
      );
      canvas.drawCircle(
        const Offset(396, 86),
        15 + math.sin(phase + 2.0) * 2.0,
        Paint()..color = const Color(0xFFC17D3C).withValues(alpha: 0.78),
      );
    } else if (mood == SheepMood.sleep && activeAction == SheepMood.idle) {
      // Soft floating Z dots while Nuri sleeps peacefully
      final double zLift = idleT * 48;
      final double zAlpha = math.sin(idleT * math.pi).clamp(0.0, 1.0) * 0.75;
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.w800,
            color: (isDark ? const Color(0xFFE39E84) : const Color(0xFF93452B))
                .withValues(alpha: zAlpha),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(352, 122 - zLift));
    }

    canvas.restore();
  }

  void _drawHeart(Canvas canvas, Offset center, double size, Color color) {
    final Paint p = Paint()..color = color;
    final double r = size * 0.32;
    canvas.drawCircle(Offset(center.dx - r * 0.9, center.dy - r * 0.3), r, p);
    canvas.drawCircle(Offset(center.dx + r * 0.9, center.dy - r * 0.3), r, p);
    final Path tip = Path()
      ..moveTo(center.dx - r * 1.78, center.dy)
      ..lineTo(center.dx, center.dy + r * 2.1)
      ..lineTo(center.dx + r * 1.78, center.dy)
      ..close();
    canvas.drawPath(tip, p);
  }

  void _drawMusicNote(Canvas canvas, Offset center, double scale, Color color) {
    final Paint p = Paint()..color = color;
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 22 * scale, height: 15 * scale),
      p,
    );
    canvas.drawLine(
      Offset(center.dx + 8 * scale, center.dy),
      Offset(center.dx + 8 * scale, center.dy - 36 * scale),
      Paint()
        ..color = color
        ..strokeWidth = 4.5 * scale
        ..strokeCap = StrokeCap.round,
    );
    final Path flag = Path()
      ..moveTo(center.dx + 8 * scale, center.dy - 36 * scale)
      ..quadraticBezierTo(
        center.dx + 26 * scale,
        center.dy - 30 * scale,
        center.dx + 22 * scale,
        center.dy - 14 * scale,
      );
    canvas.drawPath(
      flag,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2 * scale
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawSparkStar(Canvas canvas, Offset center, double r, Color color) {
    final Path star = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(
        center.dx + r * 0.18,
        center.dy - r * 0.18,
        center.dx + r,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + r * 0.18,
        center.dy + r * 0.18,
        center.dx,
        center.dy + r,
      )
      ..quadraticBezierTo(
        center.dx - r * 0.18,
        center.dy + r * 0.18,
        center.dx - r,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - r * 0.18,
        center.dy - r * 0.18,
        center.dx,
        center.dy - r,
      )
      ..close();
    canvas.drawPath(star, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _NuriParticlePainter oldDelegate) =>
      oldDelegate.idleT != idleT ||
      oldDelegate.actionT != actionT ||
      oldDelegate.mood != mood ||
      oldDelegate.activeAction != activeAction ||
      oldDelegate.isDark != isDark;
}
