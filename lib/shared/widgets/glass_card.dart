import 'package:flutter/material.dart';

/// Editorial card: softly rounded corners, flat tinted surface, hairline
/// border, gentle lift shadow. Ported from the "Sacred Gallery" / dashboard
/// prototype — a subtle background shift on tap is the only extra affordance.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.tone,
    this.borderRadius = const BorderRadius.all(Radius.circular(22)),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Optional background tint override (e.g. secondaryContainer for an
  /// accent card). Defaults to surfaceContainerLow.
  final Color? tone;

  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color top = tone ?? (isDark ? const Color(0xFF2E201B) : const Color(0xFFFDF8F3));
    final Color bottom = tone != null
        ? Color.lerp(tone, isDark ? Colors.black : const Color(0xFFEEDDD0), 0.14)!
        : (isDark ? const Color(0xFF211713) : const Color(0xFFF3E7DB));

    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: colors.primary.withValues(alpha: 0.04),
        splashColor: colors.primary.withValues(alpha: 0.06),
        highlightColor: colors.primary.withValues(alpha: 0.04),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[top, bottom],
            ),
            borderRadius: borderRadius,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.30)
                    : colors.primary.withValues(alpha: 0.09),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
