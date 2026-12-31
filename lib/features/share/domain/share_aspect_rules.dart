import 'dart:math' as math;

/// Social media aspect ratio presets with exact export dimensions.
enum SocialAspectPreset {
  story9x16(
    label: '9:16',
    platformLabel: 'WhatsApp / IG Story',
    aspectRatio: 9 / 16,
    targetWidth: 1080,
    targetHeight: 1920,
    previewWidth: 214,
  ),
  portrait4x5(
    label: '4:5',
    platformLabel: 'Instagram Feed',
    aspectRatio: 4 / 5,
    targetWidth: 1080,
    targetHeight: 1350,
    previewWidth: 232,
  ),
  square1x1(
    label: '1:1',
    platformLabel: 'Square Post',
    aspectRatio: 1.0,
    targetWidth: 1080,
    targetHeight: 1080,
    previewWidth: 228,
  ),
  landscape16x9(
    label: '16:9',
    platformLabel: 'X / Facebook',
    aspectRatio: 16 / 9,
    targetWidth: 1920,
    targetHeight: 1080,
    previewWidth: 276,
  );

  const SocialAspectPreset({
    required this.label,
    required this.platformLabel,
    required this.aspectRatio,
    required this.targetWidth,
    required this.targetHeight,
    required this.previewWidth,
  });

  final String label;
  final String platformLabel;
  final double aspectRatio;
  final int targetWidth;
  final int targetHeight;
  final double previewWidth;
}

/// How a user-uploaded photo fits inside the locked social aspect frame.
enum PhotoFitMode {
  cover('Fill'),
  blurFit('Blur Fit');

  const PhotoFitMode(this.label);
  final String label;
}

/// Output of evaluating a custom user photo against a target social ratio.
class AspectRuleEvaluation {
  const AspectRuleEvaluation({
    required this.sourceRatio,
    required this.ratioDelta,
    required this.isMatched,
    required this.needsFitAdjustment,
    required this.isLowResolution,
    required this.recommendedFit,
    required this.suggestedPreset,
    required this.message,
  });

  final double sourceRatio;
  final double ratioDelta;
  final bool isMatched;
  final bool needsFitAdjustment;
  final bool isLowResolution;
  final PhotoFitMode recommendedFit;
  final SocialAspectPreset suggestedPreset;
  final String message;
}

/// Finds the social media preset whose ratio is closest to [sourceRatio]
/// using symmetric log-ratio distance.
SocialAspectPreset closestPresetForRatio(double sourceRatio) {
  SocialAspectPreset best = SocialAspectPreset.values.first;
  double bestDist = double.infinity;
  for (final SocialAspectPreset preset in SocialAspectPreset.values) {
    final double dist = (math.log(sourceRatio / preset.aspectRatio)).abs();
    if (dist < bestDist) {
      bestDist = dist;
      best = preset;
    }
  }
  return best;
}

/// Rule-based validation checking photo resolution and orientation/crop match
/// against the chosen social media aspect ratio preset.
AspectRuleEvaluation evaluatePhotoForPreset({
  required int imageWidth,
  required int imageHeight,
  required SocialAspectPreset preset,
}) {
  final int safeW = imageWidth <= 0 ? 1 : imageWidth;
  final int safeH = imageHeight <= 0 ? 1 : imageHeight;
  final double sourceRatio = safeW / safeH;
  final double ratioDelta = (sourceRatio / preset.aspectRatio - 1.0).abs();
  final bool isLowRes = safeW < 480 || safeH < 480;
  final SocialAspectPreset closest = closestPresetForRatio(sourceRatio);

  if (isLowRes) {
    return AspectRuleEvaluation(
      sourceRatio: sourceRatio,
      ratioDelta: ratioDelta,
      isMatched: ratioDelta <= 0.15,
      needsFitAdjustment: ratioDelta > 0.45,
      isLowResolution: true,
      recommendedFit: ratioDelta > 0.45 ? PhotoFitMode.blurFit : PhotoFitMode.cover,
      suggestedPreset: closest,
      message: 'Photo is low resolution — export may look soft',
    );
  }

  if (ratioDelta > 0.45) {
    final String orient = sourceRatio > 1.08
        ? 'Landscape'
        : (sourceRatio < 0.92 ? 'Portrait' : 'Square');
    return AspectRuleEvaluation(
      sourceRatio: sourceRatio,
      ratioDelta: ratioDelta,
      isMatched: false,
      needsFitAdjustment: true,
      isLowResolution: false,
      recommendedFit: PhotoFitMode.blurFit,
      suggestedPreset: closest,
      message: '$orient photo in ${preset.label} — use Blur Fit or match ${closest.label}',
    );
  }

  if (ratioDelta > 0.15) {
    return AspectRuleEvaluation(
      sourceRatio: sourceRatio,
      ratioDelta: ratioDelta,
      isMatched: false,
      needsFitAdjustment: false,
      isLowResolution: false,
      recommendedFit: PhotoFitMode.cover,
      suggestedPreset: closest,
      message: 'Drag photo to frame inside ${preset.label}',
    );
  }

  return AspectRuleEvaluation(
    sourceRatio: sourceRatio,
    ratioDelta: ratioDelta,
    isMatched: true,
    needsFitAdjustment: false,
    isLowResolution: false,
    recommendedFit: PhotoFitMode.cover,
    suggestedPreset: preset,
    message: 'Matched ${preset.label} (${preset.targetWidth}×${preset.targetHeight})',
  );
}

/// Computes the Flutter `toImage(pixelRatio: ...)` factor so exported PNGs
/// match exact social platform target resolution (clamped to `[2.0, 6.0]`).
double exportPixelRatio(double logicalWidth, SocialAspectPreset preset) {
  if (logicalWidth <= 0) return 3.0;
  return (preset.targetWidth / logicalWidth).clamp(2.0, 6.0);
}
