import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/core/theme/app_theme.dart';

double _channel(int c) {
  final double v = c / 255.0;
  return v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final int r = (color.r * 255.0).round() & 0xff;
  final int g = (color.g * 255.0).round() & 0xff;
  final int b = (color.b * 255.0).round() & 0xff;
  return 0.2126 * _channel(r) + 0.7152 * _channel(g) + 0.0722 * _channel(b);
}

double _contrastRatio(Color a, Color b) {
  final double l1 = _relativeLuminance(a);
  final double l2 = _relativeLuminance(b);
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  void verifyScheme(String name, ColorScheme cs) {
    final List<(String, Color, Color, double)> checks = <(String, Color, Color, double)>[
      ('onPrimary on primary', cs.onPrimary, cs.primary, 4.5),
      ('onSecondary on secondary', cs.onSecondary, cs.secondary, 4.5),
      ('onError on error', cs.onError, cs.error, 4.5),
      ('onSurface on surface', cs.onSurface, cs.surface, 4.5),
      ('onSurface on surfaceContainerLow', cs.onSurface, cs.surfaceContainerLow, 4.5),
      ('primary on surface (large/accent)', cs.primary, cs.surface, 3.0),
      ('secondary on surface (large/accent)', cs.secondary, cs.surface, 3.0),
      ('error on surface', cs.error, cs.surface, 4.5),
    ];

    for (final (String label, Color fg, Color bg, double minRatio) in checks) {
      final double ratio = _contrastRatio(fg, bg);
      expect(
        ratio,
        greaterThanOrEqualTo(minRatio),
        reason: '$name $label contrast ${ratio.toStringAsFixed(2)}:1 < $minRatio:1',
      );
    }
  }

  test('AppTheme light ColorScheme meets WCAG contrast floors', () {
    verifyScheme('Light', AppTheme.lightTheme.colorScheme);
  });

  test('AppTheme dark ColorScheme meets WCAG contrast floors', () {
    verifyScheme('Dark', AppTheme.darkTheme.colorScheme);
  });

  test('TactileSegmentBar explicit idle/active pairs meet AA 4.5:1', () {
    expect(_contrastRatio(const Color(0xFF6B3D25), const Color(0xFFECE2D9)), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(const Color(0xFF2D1A0E), Colors.white), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(const Color(0xFFCBB6AA), const Color(0xFF281C18)), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(Colors.white, const Color(0xFF93452B)), greaterThanOrEqualTo(4.5));
  });
}
