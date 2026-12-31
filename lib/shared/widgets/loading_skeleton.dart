import 'package:flutter/material.dart';

/// Shared single-ticker shimmer coordinator for editorial loading skeletons.
///
/// Uses one [AnimationController] for an entire skeleton subtree instead of one
/// per placeholder row, and pauses cleanly inside [didChangeDependencies] when
/// `MediaQuery.disableAnimations` is enabled.
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({
    super.key,
    required this.child,
  });

  final Widget child;

  /// Current shimmer phase `0..1`, or `null` when reduced motion is enabled.
  static double? maybePhaseOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_ShimmerScope>()?.phase;
  }

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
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
      return _ShimmerScope(phase: null, child: widget.child);
    }
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (BuildContext context, Widget? child) {
        return _ShimmerScope(phase: _ctrl.value, child: child!);
      },
      child: widget.child,
    );
  }
}

class _ShimmerScope extends InheritedWidget {
  const _ShimmerScope({required this.phase, required super.child});

  final double? phase;

  @override
  bool updateShouldNotify(covariant _ShimmerScope oldWidget) =>
      oldWidget.phase != phase;
}

/// Warm clay/espresso skeleton block tuned to Sakshi Vani's editorial palette.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.shape = BoxShape.rectangle,
  });

  final double? width;
  final double height;
  final BorderRadiusGeometry borderRadius;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double? phase = SkeletonShimmer.maybePhaseOf(context);
    final Color base = isDark
        ? const Color(0xFF2D201B)
        : const Color(0xFFEDE2D6);
    final Color highlight = isDark
        ? const Color(0xFF433028)
        : const Color(0xFFF9F3EB);

    final BoxDecoration decoration;
    if (phase == null) {
      decoration = BoxDecoration(
        color: base,
        shape: shape,
        borderRadius: shape == BoxShape.circle ? null : borderRadius,
      );
    } else {
      final double slide = -1.3 + phase * 2.6;
      decoration = BoxDecoration(
        shape: shape,
        borderRadius: shape == BoxShape.circle ? null : borderRadius,
        gradient: LinearGradient(
          begin: Alignment(slide - 0.65, -0.2),
          end: Alignment(slide + 0.65, 0.2),
          colors: <Color>[base, highlight, base],
          stops: const <double>[0.15, 0.5, 0.85],
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: decoration,
    );
  }
}

/// Convenience rounded text-line placeholder.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({
    super.key,
    this.width = double.infinity,
    this.height = 14,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(height / 2),
    );
  }
}

/// Convenience circular avatar/badge placeholder.
class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(
      width: size,
      height: size,
      shape: BoxShape.circle,
    );
  }
}

/// Helper card shell matching `GlassCard`'s warm surface & rounded geometry.
class _SkeletonCardShell extends StatelessWidget {
  const _SkeletonCardShell({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF251A16) : const Color(0xFFFDF8F3),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: (isDark ? Colors.white : const Color(0xFF93452B))
              .withValues(alpha: isDark ? 0.06 : 0.08),
        ),
      ),
      child: child,
    );
  }
}

/// Layout-matched skeleton for `HomeTab`'s daily verse hero plate.
class VerseHeroSkeleton extends StatelessWidget {
  const VerseHeroSkeleton({super.key, this.caption});

  final String? caption;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Semantics(
      label: caption ?? 'Loading today’s verse',
      liveRegion: true,
      child: SkeletonShimmer(
        child: AspectRatio(
          aspectRatio: 21 / 12,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? const <Color>[Color(0xFF281B16), Color(0xFF1A1210)]
                    : const <Color>[Color(0xFFFBEFE5), Color(0xFFFCF9F4)],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const SkeletonLine(width: 96, height: 10),
                  const SizedBox(height: 18),
                  const SkeletonLine(width: double.infinity, height: 18),
                  const SizedBox(height: 10),
                  const FractionallySizedBox(
                    widthFactor: 0.78,
                    child: SkeletonLine(height: 18),
                  ),
                  const SizedBox(height: 18),
                  const SkeletonLine(width: 40, height: 2),
                  if (caption != null) ...<Widget>[
                    const SizedBox(height: 12),
                    ExcludeSemantics(
                      child: Text(
                        caption!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.62),
                            ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact skeleton matching Home's Journey continuity strip.
class ContinuityStripSkeleton extends StatelessWidget {
  const ContinuityStripSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading journey progress',
      child: SkeletonShimmer(
        child: _SkeletonCardShell(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const <Widget>[
              SkeletonLine(width: 148, height: 14),
              SizedBox(height: 10),
              SkeletonLine(width: 210, height: 11),
              SizedBox(height: 14),
              SkeletonLine(height: 6),
            ],
          ),
        ),
      ),
    );
  }
}

/// Layout-matched skeleton for `CatechismScreen`'s chapter cards.
class CatechismListSkeleton extends StatelessWidget {
  const CatechismListSkeleton({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading catechism chapters',
      child: SkeletonShimmer(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (BuildContext context, int index) {
            final double titleFactor = index.isEven ? 0.78 : 0.62;
            return _SkeletonCardShell(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: <Widget>[
                  const SkeletonCircle(size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: titleFactor,
                      child: const SkeletonLine(height: 15),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const SkeletonCircle(size: 20),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Layout-matched skeleton for `SongsTab`, search results, and `FavoritesScreen`.
class SongListSkeleton extends StatelessWidget {
  const SongListSkeleton({super.key, this.itemCount = 7});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading songs',
      child: SkeletonShimmer(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (BuildContext context, int index) {
            final double titleFactor = index % 3 == 0
                ? 0.72
                : (index % 3 == 1 ? 0.58 : 0.84);
            return _SkeletonCardShell(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              radius: 18,
              child: Row(
                children: <Widget>[
                  const SkeletonBox(
                    width: 42,
                    height: 42,
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        FractionallySizedBox(
                          widthFactor: titleFactor,
                          child: const SkeletonLine(height: 14),
                        ),
                        const SizedBox(height: 8),
                        const FractionallySizedBox(
                          widthFactor: 0.44,
                          child: SkeletonLine(height: 10),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const SkeletonCircle(size: 22),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Layout-matched prose skeleton for Bible, Song, and Catechism readers.
class ChapterBodySkeleton extends StatelessWidget {
  const ChapterBodySkeleton({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading reading content',
      child: SkeletonShimmer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 48),
          physics: const NeverScrollableScrollPhysics(),
          children: <Widget>[
            if (showHeader) ...<Widget>[
              const Row(
                children: <Widget>[
                  SkeletonCircle(size: 38),
                  SizedBox(width: 12),
                  Expanded(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.68,
                      child: SkeletonLine(height: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            const FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.52,
              child: SkeletonLine(height: 16),
            ),
            const SizedBox(height: 14),
            for (final double f in const <double>[
              1.0,
              0.94,
              0.86,
              0.62,
              1.0,
              0.90,
              0.96,
              0.74,
              0.98,
              0.82,
              0.56,
            ]) ...<Widget>[
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: f,
                child: const SkeletonLine(height: 13),
              ),
              SizedBox(height: f < 0.66 ? 22 : 11),
            ],
          ],
        ),
      ),
    );
  }
}

/// Card skeleton for Planner and Quiz screens.
class PlannerCardSkeleton extends StatelessWidget {
  const PlannerCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading plan',
      child: SkeletonShimmer(
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const NeverScrollableScrollPhysics(),
          children: <Widget>[
            _SkeletonCardShell(
              padding: const EdgeInsets.all(20),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SkeletonLine(width: 110, height: 11),
                  SizedBox(height: 12),
                  SkeletonLine(width: 220, height: 20),
                  SizedBox(height: 14),
                  SkeletonLine(height: 8),
                  SizedBox(height: 14),
                  SkeletonLine(width: 160, height: 12),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (int i = 0; i < 3; i++) ...<Widget>[
              _SkeletonCardShell(
                padding: const EdgeInsets.all(16),
                radius: 18,
                child: Row(
                  children: const <Widget>[
                    SkeletonCircle(size: 32),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          FractionallySizedBox(
                            widthFactor: 0.72,
                            child: SkeletonLine(height: 14),
                          ),
                          SizedBox(height: 8),
                          FractionallySizedBox(
                            widthFactor: 0.45,
                            child: SkeletonLine(height: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
