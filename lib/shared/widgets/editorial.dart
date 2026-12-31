import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Clay palette for [BentoCard] — matches the dashboard-web prototype's
/// `.bento-card` / `.bento-card.accent` gradients exactly.
class _ClayColors {
  static const Color cream = Color(0xFFFDF7F2);
  static const Color creamDeep = Color(0xFFEEDDD0);
  static const Color accentLt = Color(0xFFFFF0EA);
  static const Color accentDp = Color(0xFFF5D5C4);
  static const Color primary = Color(0xFF93452B);

  /// Warm espresso equivalents for Dark Mode — keeps the same terracotta palette.
  static const Color darkSurface = Color(0xFF2B1E19);
  static const Color darkSurfaceDeep = Color(0xFF201612);
  static const Color darkAccent = Color(0xFF3A241C);
  static const Color darkAccentDeep = Color(0xFF291A14);
  static const Color darkInk = Color(0xFFF4EAE2);
  static const Color darkPrimary = Color(0xFFE39E84);

  /// Fixed dark ink for text painted on the light clay card.
  static const Color ink = Color(0xFF2A1810);
}

bool _containsDevanagari(String value) {
  for (final int r in value.runes) {
    if (r >= 0x0900 && r <= 0x097F) return true;
  }
  return false;
}

/// Small uppercase, letter-spaced label — the "eyebrow" text used throughout
/// the editorial design (e.g. "THE DAILY REMEMBRANCE", "SPIRITUALITY PROGRESS").
/// Automatically disables positive tracking for Devanagari so the top
/// shirorekha bar never splits apart (e.g. `मुख्य`, `धर्मशिक्षा`).
class EyebrowLabel extends StatelessWidget {
  const EyebrowLabel(
    this.text, {
    super.key,
    this.color,
    this.fontSize = 11,
  });

  final String text;
  final Color? color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool devanagari = _containsDevanagari(text);
    return Text(
      devanagari ? text : text.toUpperCase(),
      style: TextStyle(
        fontFamily: AppTheme.labelFont,
        fontFamilyFallback: const <String>['NotoSansDevanagari'],
        fontSize: devanagari ? fontSize + 1 : fontSize,
        letterSpacing: devanagari ? 0.0 : 1.6,
        fontWeight: FontWeight.w600,
        color: color ?? colors.secondary,
      ),
    );
  }
}

/// A hairline (1px) progress indicator with an eyebrow label + percentage row
/// above it — replaces the chunky Material [LinearProgressIndicator] for the
/// editorial look.
class ThinProgressLine extends StatelessWidget {
  const ThinProgressLine({
    super.key,
    required this.label,
    required this.value,
    this.valueLabel,
  });

  final String label;
  final double value; // 0..1
  final String? valueLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double clamped = value.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            EyebrowLabel(label),
            EyebrowLabel(valueLabel ?? '${(clamped * 100).round()}%'),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 1,
          child: Stack(
            children: <Widget>[
              Container(color: colors.outlineVariant.withValues(alpha: 0.3)),
              FractionallySizedBox(
                widthFactor: clamped,
                child: Container(color: colors.secondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The hero "verse plate": a tinted banner with an eyebrow label, a large
/// italic serif quote, and a thin center divider — the editorial stand-in for
/// a full-bleed photograph (kept illustrative/gradient since the app ships
/// no stock photography).
class VersePlate extends StatelessWidget {
  const VersePlate({
    super.key,
    required this.eyebrow,
    required this.quote,
    this.onTap,
    this.accentSrc,
    this.backgroundSrc,
    this.glowIntensity = 0.30,
  });

  final String eyebrow;
  final String quote;
  final VoidCallback? onTap;

  /// Optional clay/3D icon watermark in the top-right corner.
  final String? accentSrc;

  /// Optional photo background (e.g. `assets/backgrounds/sunrise.png`).
  /// Falls back to a luminous warm gradient when omitted.
  final String? backgroundSrc;

  /// Soft radial glow intensity (0.0..1.0) that brightens as the user
  /// completes daily devotion tasks.
  final double glowIntensity;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double glow = glowIntensity.clamp(0.15, 0.90);
    final Color glowColor = isDark ? const Color(0xFFE39E84) : const Color(0xFFD98456);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: 4 / 3.4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              image: backgroundSrc != null
                  ? DecorationImage(image: AssetImage(backgroundSrc!), fit: BoxFit.cover)
                  : null,
              gradient: backgroundSrc != null
                  ? null
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? const <Color>[Color(0xFF281B16), Color(0xFF1A1210)]
                          : const <Color>[Color(0xFFFBEFE5), Color(0xFFFCF9F4)],
                    ),
            ),
            child: Stack(
              children: <Widget>[
                if (backgroundSrc != null)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Colors.black.withValues(alpha: 0.42),
                            Colors.black.withValues(alpha: 0.28),
                            Colors.black.withValues(alpha: 0.56),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Soft ambient radial glow behind the centered verse star
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.05),
                        radius: 0.72,
                        colors: <Color>[
                          glowColor.withValues(alpha: glow * (backgroundSrc != null ? 0.36 : 0.42)),
                          glowColor.withValues(alpha: glow * 0.12),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                if (accentSrc != null)
                  Positioned(
                    top: 14,
                    right: 18,
                    child: Opacity(
                      opacity: 0.42,
                      child: Image.asset(accentSrc!, width: 44, height: 44, fit: BoxFit.contain),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      EyebrowLabel(
                        eyebrow,
                        color: backgroundSrc != null
                            ? Colors.white.withValues(alpha: 0.78)
                            : colors.onSurface.withValues(alpha: 0.58),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '"$quote"',
                        textAlign: TextAlign.center,
                        style: text.headlineMedium?.copyWith(
                          fontFamily: AppTheme.headlineFont,
                          fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                          fontStyle: _containsDevanagari(quote)
                              ? FontStyle.normal
                              : FontStyle.italic,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                          color: backgroundSrc != null ? Colors.white : colors.onSurface,
                        ),
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: 36,
                        height: 1.5,
                        decoration: BoxDecoration(
                          color: (backgroundSrc != null ? Colors.white : colors.primary)
                              .withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A bento-grid quick-action card: icon, italic title, short description, and
/// a footer row (status label + arrow) — mirrors the "Morning Prayer /
/// Sacred Study / The Sanctuary" cards in the reference design.
class BentoCard extends StatelessWidget {
  const BentoCard({
    super.key,
    this.icon,
    this.claySrc,
    required this.title,
    required this.description,
    required this.footerLabel,
    required this.actionLabel,
    required this.onTap,
    this.accent = false,
    this.iconColor,
  }) : assert(icon != null || claySrc != null, 'Provide icon or claySrc');

  /// Material glyph, used when [claySrc] is not provided.
  final IconData? icon;

  /// Path to a bundled clay/3D icon asset — takes priority over [icon] when set.
  final String? claySrc;

  final String title;
  final String description;
  final String footerLabel;
  final String actionLabel;
  final VoidCallback onTap;

  /// Peach/rose clay tint instead of the plain cream card — mirrors the
  /// prototype's alternating `.bento-card.accent` styling.
  final bool accent;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? _ClayColors.darkPrimary : _ClayColors.primary;
    final Color ink = isDark ? _ClayColors.darkInk : _ClayColors.ink;
    final Color tint = iconColor ?? primary;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? (accent
                      ? const <Color>[_ClayColors.darkAccent, _ClayColors.darkAccentDeep]
                      : const <Color>[_ClayColors.darkSurface, _ClayColors.darkSurfaceDeep])
                  : (accent
                      ? const <Color>[_ClayColors.accentLt, _ClayColors.accentDp]
                      : const <Color>[_ClayColors.cream, _ClayColors.creamDeep]),
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: isDark
                ? <BoxShadow>[
                    BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 5)),
                  ]
                : <BoxShadow>[
                    BoxShadow(color: _ClayColors.primary.withValues(alpha: 0.14), blurRadius: 14, offset: const Offset(5, 6)),
                    BoxShadow(color: Colors.white.withValues(alpha: 0.75), blurRadius: 8, offset: const Offset(-3, -3)),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: isDark ? 0.18 : 0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: claySrc != null
                      ? Image.asset(claySrc!, fit: BoxFit.contain)
                      : Icon(icon, color: tint, size: 22),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: text.titleLarge?.copyWith(
                  fontStyle: _containsDevanagari(title)
                      ? FontStyle.normal
                      : FontStyle.italic,
                  color: ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: text.bodySmall?.copyWith(
                  color: ink.withValues(alpha: 0.72),
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(child: EyebrowLabel(footerLabel, color: primary.withValues(alpha: 0.85))),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      '$actionLabel →',
                      style: TextStyle(
                        fontFamily: AppTheme.labelFont,
                        fontFamilyFallback: const <String>['NotoSansDevanagari'],
                        fontSize: _containsDevanagari(actionLabel) ? 12 : 11,
                        letterSpacing: _containsDevanagari(actionLabel) ? 0.0 : 1.0,
                        fontWeight: FontWeight.w700,
                        color: tint,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
