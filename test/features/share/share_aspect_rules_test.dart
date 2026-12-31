import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/features/share/domain/share_aspect_rules.dart';

void main() {
  group('Social aspect ratio rules', () {
    test('exact 9:16 match returns isMatched=true and cover fit', () {
      final AspectRuleEvaluation ev = evaluatePhotoForPreset(
        imageWidth: 1080,
        imageHeight: 1920,
        preset: SocialAspectPreset.story9x16,
      );
      expect(ev.isMatched, isTrue);
      expect(ev.needsFitAdjustment, isFalse);
      expect(ev.isLowResolution, isFalse);
      expect(ev.recommendedFit, PhotoFitMode.cover);
      expect(ev.suggestedPreset, SocialAspectPreset.story9x16);
    });

    test('landscape photo in 9:16 recommends Blur Fit and 16:9 preset', () {
      final AspectRuleEvaluation ev = evaluatePhotoForPreset(
        imageWidth: 1920,
        imageHeight: 1080,
        preset: SocialAspectPreset.story9x16,
      );
      expect(ev.isMatched, isFalse);
      expect(ev.needsFitAdjustment, isTrue);
      expect(ev.recommendedFit, PhotoFitMode.blurFit);
      expect(ev.suggestedPreset, SocialAspectPreset.landscape16x9);
    });

    test('low resolution photo triggers soft-export warning', () {
      final AspectRuleEvaluation ev = evaluatePhotoForPreset(
        imageWidth: 320,
        imageHeight: 240,
        preset: SocialAspectPreset.portrait4x5,
      );
      expect(ev.isLowResolution, isTrue);
      expect(ev.message.toLowerCase(), contains('low resolution'));
    });

    test('exportPixelRatio hits exact 1080 / 1920 target widths', () {
      final double storyPr = exportPixelRatio(214, SocialAspectPreset.story9x16);
      expect((214 * storyPr).round(), SocialAspectPreset.story9x16.targetWidth);

      final double widePr = exportPixelRatio(400, SocialAspectPreset.landscape16x9);
      expect((400 * widePr).round(), SocialAspectPreset.landscape16x9.targetWidth);
    });
  });
}
