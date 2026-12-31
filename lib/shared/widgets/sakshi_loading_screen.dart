import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../features/onboarding/presentation/widgets/awassi_sheep_mascot.dart';

/// Branded Sakshi Vani launch/loading screen shown while `appBootstrapProvider`
/// initializes SQLite, bundled hymns, and preferences.
///
/// Design details:
/// - Warm cream/terracotta (light) or warm espresso (dark) palette
/// - Soft Clay 3D Nuri mascot with gentle amber lantern glow
/// - Devanagari `साक्षी वाणी` kept at `letterSpacing: 0` & normal style so the
///   shirorekha top bar never splits
/// - Goal-gradient progress bar starting at `24%` (never starts empty) with a
///   calm shimmer sweep; pauses cleanly under `MediaQuery.disableAnimations`
class SakshiLoadingScreen extends StatefulWidget {
  const SakshiLoadingScreen({
    super.key,
    this.subtitleHi = 'भजन और वचन तैयार हो रहे हैं…',
    this.subtitleEn,
  });

  final String subtitleHi;
  final String? subtitleEn;

  @override
  State<SakshiLoadingScreen> createState() => _SakshiLoadingScreenState();
}

class _SakshiLoadingScreenState extends State<SakshiLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _barCtrl;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _barCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduced && _barCtrl.isAnimating) {
      _barCtrl.stop();
    } else if (!_reduced && !_barCtrl.isAnimating) {
      _barCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _barCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? const Color(0xFFE39E84) : const Color(0xFF93452B);
    final Color amber = const Color(0xFFC17D3C);
    final Color ink = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E);
    final Color muted = isDark ? const Color(0xFFCBB6AA) : const Color(0xFF6B3D25);
    final List<Color> bgColors = isDark
        ? const <Color>[Color(0xFF1A1210), Color(0xFF261813)]
        : const <Color>[Color(0xFFFCF9F4), Color(0xFFF3E7DB)];

    final SystemUiOverlayStyle overlay = (isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(statusBarColor: Colors.transparent);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: bgColors,
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Soft lantern halo framing Soft Clay 3D Nuri
                    SizedBox(
                      width: 176,
                      height: 158,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          Container(
                            width: 156,
                            height: 156,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: <Color>[
                                  amber.withValues(alpha: isDark ? 0.28 : 0.22),
                                  amber.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                          const AwassiSheepMascot(
                            mood: SheepMood.wave,
                            size: 132,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Brand title (Devanagari: zero tracking, normal style)
                    Text(
                      'साक्षी वाणी',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'NotoSerifDevanagari',
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.0,
                        color: primary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Sakshi Vani',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.headlineFont,
                        fontSize: 16,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w500,
                        color: ink.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Goal-gradient non-empty rounded loading bar (starts >= 24%)
                    SizedBox(
                      width: 220,
                      height: 8,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: ColoredBox(
                                color: primary.withValues(alpha: isDark ? 0.22 : 0.14),
                              ),
                            ),
                            if (_reduced)
                              FractionallySizedBox(
                                widthFactor: 0.45,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: <Color>[primary, amber],
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                ),
                              )
                            else
                              AnimatedBuilder(
                                animation: _barCtrl,
                                builder: (BuildContext context, _) {
                                  final double t = _barCtrl.value;
                                  final double fill = 0.24 +
                                      0.56 * Curves.easeInOut.transform(t < 0.5 ? t * 2 : 2 - t * 2);
                                  return Stack(
                                    children: <Widget>[
                                      FractionallySizedBox(
                                        widthFactor: fill.clamp(0.24, 0.88),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: <Color>[
                                                primary,
                                                amber,
                                                const Color(0xFFE3A95F),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(100),
                                          ),
                                          child: const SizedBox.expand(),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.subtitleHi,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'NotoSansDevanagari',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.0,
                        color: muted,
                      ),
                    ),
                    if (widget.subtitleEn != null && widget.subtitleEn!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitleEn!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.labelFont,
                          fontSize: 12,
                          color: muted.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
