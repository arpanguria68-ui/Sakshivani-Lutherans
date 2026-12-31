import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 60fps pure-Flutter animated widgets matched 1:1 to Sakshi Vani's 10 new
/// OpenRive `.riv` elements in `assets/animations/`:
/// - `church_steeple_glow.riv` (`ChurchSM`)
/// - `catechism_seal_wax.riv` (`CatechismSealSM`)
/// - `quiz_crown_burst.riv` (`QuizCrownSM`)
/// - `whatsapp_share_card_fx.riv` (`ShareCardSM`)
/// - `audio_equalizer_bars.riv` (`EqBarsSM`)
/// - `journal_quill_write.riv` (`JournalQuillSM`)
/// - `offline_cloud_safe.riv` (`OfflineSafeSM`)
/// - `candle_evening_vespers.riv` (`CandleSM`)
/// - `streak_compass_rose.riv` (`CompassSM`)
/// - `supporter_heart_cross.riv` (`SupporterSM`)
///
/// Every widget respects `MediaQuery.disableAnimations` automatically.

class _LoopingPaint extends StatefulWidget {
  const _LoopingPaint({
    required this.size,
    required this.duration,
    required this.active,
    required this.painterBuilder,
    this.maxCycles,
  });

  final double size;
  final Duration duration;
  final bool active;
  final int? maxCycles;
  final CustomPainter Function(double t, bool isDark) painterBuilder;

  @override
  State<_LoopingPaint> createState() => _LoopingPaintState();
}

class _LoopingPaintState extends State<_LoopingPaint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _completedCycles = 0;

  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    _ctrl.addStatusListener(_onStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _syncController();
  }

  void _syncController() {
    final bool shouldAnimate = widget.active && !_reduced;
    if (shouldAnimate && !_ctrl.isAnimating) {
      if (widget.maxCycles != null) {
        if (_completedCycles < widget.maxCycles!) {
          _ctrl.forward(from: _ctrl.value == 1.0 ? 0.0 : _ctrl.value);
        }
      } else {
        _ctrl.repeat();
      }
    } else if (!shouldAnimate && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (widget.maxCycles == null || !widget.active || _reduced) return;
    if (status == AnimationStatus.completed) {
      _completedCycles++;
      if (_completedCycles < widget.maxCycles!) {
        _ctrl.forward(from: 0);
      }
    }
  }

  @override
  void didUpdateWidget(covariant _LoopingPaint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _completedCycles = 0;
    }
    _syncController();
  }

  @override
  void dispose() {
    _ctrl.removeStatusListener(_onStatus);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduced || !widget.active) {
      return CustomPaint(
        size: Size.square(widget.size),
        painter: widget.painterBuilder(0.25, isDark),
      );
    }
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (BuildContext context, _) {
        return CustomPaint(
          size: Size.square(widget.size),
          painter: widget.painterBuilder(_ctrl.value, isDark),
        );
      },
    );
  }
}

/// 1. Glowing church steeple (`church_steeple_glow.riv`).
class OpenRiveChurchSteeple extends StatelessWidget {
  const OpenRiveChurchSteeple({super.key, this.size = 44, this.sundayActive = true});
  final double size;
  final bool sundayActive;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 2200),
        active: sundayActive,
        painterBuilder: (double t, bool isDark) => _ChurchPainter(t, isDark, sundayActive),
      );
}

class _ChurchPainter extends CustomPainter {
  _ChurchPainter(this.t, this.isDark, this.lit);
  final double t;
  final bool isDark;
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);
    final double pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);

    if (lit) {
      canvas.drawCircle(
        const Offset(50, 44),
        34 + pulse * 6,
        Paint()..color = const Color(0xFFF5C97B).withValues(alpha: 0.22 + pulse * 0.14),
      );
    }
    // Nave
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(26, 54, 48, 34), const Radius.circular(4)),
      Paint()..color = isDark ? const Color(0xFF3E2D26) : const Color(0xFFFDF7F2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(26, 54, 48, 34), const Radius.circular(4)),
      Paint()
        ..color = const Color(0xFF93452B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Roof
    final Path roof = Path()
      ..moveTo(20, 56)
      ..lineTo(50, 36)
      ..lineTo(80, 56)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF93452B));
    // Tower
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(40, 26, 20, 30), const Radius.circular(3)),
      Paint()..color = isDark ? const Color(0xFF3E2D26) : const Color(0xFFFDF7F2),
    );
    final Path spire = Path()
      ..moveTo(36, 28)
      ..lineTo(50, 10)
      ..lineTo(64, 28)
      ..close();
    canvas.drawPath(spire, Paint()..color = const Color(0xFF93452B));
    // Cross
    final Paint crossP = Paint()..color = const Color(0xFFC17D3C);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(48.5, 2, 3, 12), const Radius.circular(1.5)), crossP);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(44.5, 5, 11, 3), const Radius.circular(1.5)), crossP);
    // Glowing bell window
    canvas.drawOval(
      const Rect.fromLTWH(45, 34, 10, 12),
      Paint()..color = const Color(0xFFFFE59E).withValues(alpha: 0.65 + pulse * 0.35),
    );
    // Door
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(43, 66, 14, 22), const Radius.circular(7)),
      Paint()..color = const Color(0xFFC17D3C),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChurchPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark || oldDelegate.lit != lit;
}

/// 2. Luther-rose inspired Catechism wax seal (`catechism_seal_wax.riv`).
class OpenRiveCatechismSeal extends StatelessWidget {
  const OpenRiveCatechismSeal({super.key, this.size = 46});
  final double size;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 2800),
        active: true,
        painterBuilder: (double t, bool isDark) => _SealPainter(t),
      );
}

class _SealPainter extends CustomPainter {
  _SealPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);
    final double breathe = 1.0 + math.sin(t * 2 * math.pi) * 0.035;

    // Gold ribbons
    canvas.save();
    canvas.translate(40, 78);
    canvas.rotate(0.24);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -10, 12, 26), const Radius.circular(3)), Paint()..color = const Color(0xFFC17D3C));
    canvas.restore();
    canvas.save();
    canvas.translate(60, 78);
    canvas.rotate(-0.24);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -10, 12, 26), const Radius.circular(3)), Paint()..color = const Color(0xFFA6672E));
    canvas.restore();

    canvas.translate(50, 44);
    canvas.scale(breathe);
    canvas.drawCircle(Offset.zero, 34, Paint()..color = const Color(0xFF6B2E1B));
    canvas.drawCircle(Offset.zero, 30, Paint()..color = const Color(0xFF93452B));
    canvas.drawCircle(Offset.zero, 23, Paint()..color = const Color(0xFF4A6FA5));
    canvas.drawCircle(
      Offset.zero,
      23,
      Paint()
        ..color = const Color(0xFFE3A95F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    // 5-petal cream rose
    canvas.save();
    canvas.rotate(math.sin(t * 2 * math.pi) * 0.08);
    for (int i = 0; i < 5; i++) {
      final double a = (i * 2 * math.pi / 5) - math.pi / 2;
      canvas.drawCircle(Offset(math.cos(a) * 10, math.sin(a) * 10), 8.2, Paint()..color = const Color(0xFFFDF7F2));
    }
    canvas.restore();
    // Terracotta heart & espresso cross
    canvas.drawCircle(const Offset(0, 1), 9, Paint()..color = const Color(0xFF93452B));
    canvas.drawRect(const Rect.fromLTWH(-1.6, -5.5, 3.2, 13), Paint()..color = const Color(0xFF2D1A0E));
    canvas.drawRect(const Rect.fromLTWH(-4.6, -2.6, 9.2, 3.2), Paint()..color = const Color(0xFF2D1A0E));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SealPainter oldDelegate) => oldDelegate.t != t;
}

/// 3. Animated Quiz result golden crown burst (`quiz_crown_burst.riv`).
class OpenRiveQuizCrown extends StatelessWidget {
  const OpenRiveQuizCrown({super.key, this.size = 76});
  final double size;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 1400),
        active: true,
        maxCycles: 2,
        painterBuilder: (double t, bool isDark) => _CrownPainter(t),
      );
}

class _CrownPainter extends CustomPainter {
  _CrownPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);

    // Expanding burst ring
    final double ringR = 26 + t * 22;
    canvas.drawCircle(
      const Offset(50, 50),
      ringR,
      Paint()
        ..color = const Color(0xFFC17D3C).withValues(alpha: (1.0 - t) * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final double floatY = math.sin(t * 2 * math.pi) * -4.0;
    canvas.translate(0, floatY);
    final Path crown = Path()
      ..moveTo(22, 62)
      ..lineTo(16, 36)
      ..lineTo(36, 48)
      ..lineTo(50, 26)
      ..lineTo(64, 48)
      ..lineTo(84, 36)
      ..lineTo(78, 62)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFFE3A95F));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(20, 60, 60, 12), const Radius.circular(6)),
      Paint()..color = const Color(0xFFC17D3C),
    );
    canvas.drawCircle(const Offset(50, 66), 4.2, Paint()..color = const Color(0xFF93452B));
    canvas.drawCircle(const Offset(33, 66), 3.2, Paint()..color = const Color(0xFF4A6FA5));
    canvas.drawCircle(const Offset(67, 66), 3.2, Paint()..color = const Color(0xFF4A6FA5));
    // Tip sparkle
    final double tw = 0.5 + 0.5 * math.sin(t * 2 * math.pi);
    canvas.drawCircle(const Offset(50, 18), 3.0 + tw * 2.0, Paint()..color = const Color(0xFFFFE59E));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CrownPainter oldDelegate) => oldDelegate.t != t;
}

/// 4. Smooth 5-bar hymn/TTS equalizer wave (`audio_equalizer_bars.riv`).
class OpenRiveAudioEqualizer extends StatelessWidget {
  const OpenRiveAudioEqualizer({
    super.key,
    this.size = 24,
    this.playing = true,
  });

  final double size;
  final bool playing;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 950),
        active: playing,
        painterBuilder: (double t, bool isDark) => _EqPainter(t, playing),
      );
}

class _EqPainter extends CustomPainter {
  _EqPainter(this.t, this.playing);
  final double t;
  final bool playing;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);
    const List<Color> cols = <Color>[
      Color(0xFF93452B),
      Color(0xFFC17D3C),
      Color(0xFF76546A),
      Color(0xFFC17D3C),
      Color(0xFF93452B),
    ];
    for (int i = 0; i < 5; i++) {
      final double h = playing
          ? (26.0 + 52.0 * (0.5 + 0.5 * math.sin((t * 2 * math.pi) + i * 1.1)))
          : 22.0;
      final double x = 14.0 + i * 18.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, 50), width: 11, height: h),
          const Radius.circular(6),
        ),
        Paint()..color = cols[i],
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EqPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.playing != playing;
}

/// 5. Heartbeat cross gratitude badge (`supporter_heart_cross.riv`).
class OpenRiveSupporterHeart extends StatelessWidget {
  const OpenRiveSupporterHeart({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 1600),
        active: true,
        painterBuilder: (double t, bool isDark) => _SupporterHeartPainter(t),
      );
}

class _SupporterHeartPainter extends CustomPainter {
  _SupporterHeartPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);
    // Lub-dub double heartbeat pulse
    final double beat = t < 0.22
        ? math.sin(t / 0.22 * math.pi) * 0.10
        : (t < 0.44 ? math.sin((t - 0.22) / 0.22 * math.pi) * 0.06 : 0.0);

    canvas.drawCircle(
      const Offset(50, 50),
      38 + beat * 40,
      Paint()..color = const Color(0xFFC45C42).withValues(alpha: 0.16),
    );
    canvas.translate(50, 52);
    canvas.scale(1.0 + beat);

    final Path heart = Path()
      ..moveTo(0, 26)
      ..cubicTo(-34, 4, -34, -22, -16, -24)
      ..cubicTo(-6, -25, 0, -16, 0, -12)
      ..cubicTo(0, -16, 6, -25, 16, -24)
      ..cubicTo(34, -22, 34, 4, 0, 26)
      ..close();
    canvas.drawPath(heart, Paint()..color = const Color(0xFFC45C42));

    // Cream cross inside heart
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-3.5, -13, 7, 26), const Radius.circular(3)),
      Paint()..color = const Color(0xFFFDF7F2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-10, -7, 20, 7), const Radius.circular(3)),
      Paint()..color = const Color(0xFFFDF7F2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SupporterHeartPainter oldDelegate) => oldDelegate.t != t;
}

/// 6. Calm flickering prayer candle (`candle_evening_vespers.riv`).
class OpenRiveEveningCandle extends StatelessWidget {
  const OpenRiveEveningCandle({super.key, this.size = 42, this.lit = true});
  final double size;
  final bool lit;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 1300),
        active: lit,
        painterBuilder: (double t, bool isDark) => _CandlePainter(t, isDark, lit),
      );
}

class _CandlePainter extends CustomPainter {
  _CandlePainter(this.t, this.isDark, this.lit);
  final double t;
  final bool isDark;
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);
    final double sway = math.sin(t * 2 * math.pi);

    if (lit) {
      canvas.drawCircle(
        const Offset(50, 28),
        28 + sway * 3,
        Paint()..color = const Color(0xFFF5C97B).withValues(alpha: 0.28 + sway.abs() * 0.14),
      );
    }
    canvas.drawOval(const Rect.fromLTWH(26, 80, 48, 12), Paint()..color = const Color(0xFF93452B));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(38, 42, 24, 42), const Radius.circular(6)), Paint()..color = isDark ? const Color(0xFFEDE0D3) : const Color(0xFFFDF7F2));
    canvas.drawRect(const Rect.fromLTWH(49, 34, 2, 9), Paint()..color = const Color(0xFF2D1A0E));
    if (lit) {
      canvas.save();
      canvas.translate(50, 35);
      canvas.rotate(sway * 0.08);
      canvas.scale(1.0, 1.0 + sway * 0.09);
      canvas.drawOval(const Rect.fromLTWH(-7, -20, 14, 22), Paint()..color = const Color(0xFFE3A95F));
      canvas.drawOval(const Rect.fromLTWH(-3.5, -12, 7, 12), Paint()..color = const Color(0xFFFFF2C6));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CandlePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark || oldDelegate.lit != lit;
}

/// 7. Animated golden-brass reading-plan compass (`streak_compass_rose.riv`).
class OpenRiveCompassRose extends StatelessWidget {
  const OpenRiveCompassRose({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 2600),
        active: true,
        painterBuilder: (double t, bool isDark) => _CompassPainter(t, isDark),
      );
}

class _CompassPainter extends CustomPainter {
  _CompassPainter(this.t, this.isDark);
  final double t;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);
    canvas.drawCircle(const Offset(50, 50), 42, Paint()..color = const Color(0xFFC17D3C));
    canvas.drawCircle(const Offset(50, 50), 34, Paint()..color = isDark ? const Color(0xFF2B1E19) : const Color(0xFFFDF7F2));
    canvas.save();
    canvas.translate(50, 50);
    canvas.rotate(math.sin(t * 2 * math.pi) * 0.28);
    final Path n = Path()..moveTo(0, -24)..lineTo(8, 0)..lineTo(-8, 0)..close();
    final Path st = Path()..moveTo(0, 24)..lineTo(8, 0)..lineTo(-8, 0)..close();
    canvas.drawPath(n, Paint()..color = const Color(0xFF93452B));
    canvas.drawPath(st, Paint()..color = const Color(0xFF4A6FA5));
    canvas.drawCircle(Offset.zero, 5.5, Paint()..color = const Color(0xFFC17D3C));
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark;
}

/// 8. Offline-safe cloud with breathing check badge (`offline_cloud_safe.riv`).
class OpenRiveOfflineCloudSafe extends StatelessWidget {
  const OpenRiveOfflineCloudSafe({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 2400),
        active: true,
        painterBuilder: (double t, bool isDark) => _CloudSafePainter(t, isDark),
      );
}

class _CloudSafePainter extends CustomPainter {
  _CloudSafePainter(this.t, this.isDark);
  final double t;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);
    final double dy = math.sin(t * 2 * math.pi) * -3.0;
    canvas.translate(0, dy);
    final Color c = isDark ? const Color(0xFFEBE0D6) : Colors.white;
    canvas.drawCircle(const Offset(30, 54), 18, Paint()..color = c);
    canvas.drawCircle(const Offset(70, 56), 16, Paint()..color = c);
    canvas.drawCircle(const Offset(49, 40), 22, Paint()..color = c);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 52, 52, 20), const Radius.circular(10)), Paint()..color = c);
    canvas.drawCircle(const Offset(50, 58), 14, Paint()..color = const Color(0xFF4B643B));
    final Path chk = Path()
      ..moveTo(43, 58)
      ..lineTo(48, 63)
      ..lineTo(57, 53);
    canvas.drawPath(
      chk,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CloudSafePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark;
}

/// 9. Animated terracotta quill writing on cream parchment (`journal_quill_write.riv`).
class OpenRiveJournalQuill extends StatelessWidget {
  const OpenRiveJournalQuill({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) => _LoopingPaint(
        size: size,
        duration: const Duration(milliseconds: 2000),
        active: true,
        painterBuilder: (double t, bool isDark) => _QuillPainter(t, isDark),
      );
}

class _QuillPainter extends CustomPainter {
  _QuillPainter(this.t, this.isDark);
  final double t;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(20, 18, 52, 66), const Radius.circular(8)),
      Paint()..color = isDark ? const Color(0xFF3E2D26) : const Color(0xFFFDF7F2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(28, 34, 34, 4), const Radius.circular(2)),
      Paint()..color = const Color(0xFFC17D3C),
    );
    final double prog = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(t * 2 * math.pi));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(28, 48, 34 * prog, 4), const Radius.circular(2)),
      Paint()..color = const Color(0xFF93452B),
    );
    canvas.save();
    canvas.translate(30 + 32 * prog, 46 - math.sin(t * 4 * math.pi) * 2);
    canvas.rotate(0.55);
    canvas.drawOval(const Rect.fromLTWH(-5, -34, 12, 32), Paint()..color = const Color(0xFF93452B));
    canvas.drawRect(const Rect.fromLTWH(-1, -4, 2.5, 10), Paint()..color = const Color(0xFF2D1A0E));
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QuillPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark;
}
