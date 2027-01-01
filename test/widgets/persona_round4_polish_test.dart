import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/core/l10n/app_language_controller.dart';
import 'package:sakshi_vani/core/l10n/app_strings.dart';
import 'package:sakshi_vani/core/providers.dart';
import 'package:sakshi_vani/core/theme/app_theme.dart';
import 'package:sakshi_vani/data/local/local_storage_service.dart';
import 'package:sakshi_vani/features/bible/presentation/bible_tab.dart';
import 'package:sakshi_vani/features/settings/presentation/settings_screen.dart';
import 'package:sakshi_vani/features/shell/presentation/main_shell_screen.dart';
import 'package:sakshi_vani/features/shell/providers/shell_tabs_provider.dart';

class _FakeLangController extends AppLanguageController {
  _FakeLangController(AppLanguage initial) : super(LocalStorageService()) {
    state = initial;
  }
}

double _relativeLuminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrastRatio(Color a, Color b) {
  final double l1 = _relativeLuminance(a);
  final double l2 = _relativeLuminance(b);
  final double lighter = math.max(l1, l2);
  final double darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('Search hints are concise enough to avoid premature truncation', () {
    final AppStrings en = AppStrings(AppLanguage.en);
    final AppStrings hi = AppStrings(AppLanguage.hi);

    expect(en.songsSearchHint.length, lessThanOrEqualTo(30));
    expect(hi.songsSearchHint.length, lessThanOrEqualTo(30));
    expect(en.globalSearchHint.length, lessThanOrEqualTo(30));
    expect(hi.globalSearchHint.length, lessThanOrEqualTo(30));
  });

  testWidgets('BibleTab shows only one loading spinner while downloading Bible data',
      (WidgetTester tester) async {
    final Completer<void> completer = Completer<void>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appLanguageControllerProvider
              .overrideWith((Ref ref) => _FakeLangController(AppLanguage.hi)),
          bibleAssetReadyProvider.overrideWith((Ref ref) => completer.future),
          bibleLastReadProvider.overrideWith((Ref ref) async => null),
          bibleHistoryProvider.overrideWith((Ref ref) async => <Map<String, dynamic>>[]),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: BibleTab()),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bottom nav labels share the same vertical baseline across all four tabs',
      (WidgetTester tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/tab/home',
      routes: <RouteBase>[
        GoRoute(path: '/tab/home', builder: (_, __) => const MainShellScreen(initialIndex: 0)),
        GoRoute(path: '/tab/songs', builder: (_, __) => const MainShellScreen(initialIndex: 1)),
        GoRoute(path: '/tab/bible', builder: (_, __) => const MainShellScreen(initialIndex: 2)),
        GoRoute(path: '/tab/journey', builder: (_, __) => const MainShellScreen(initialIndex: 3)),
        GoRoute(path: '/search', builder: (_, __) => const SizedBox.shrink()),
        GoRoute(path: '/settings', builder: (_, __) => const SizedBox.shrink()),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appLanguageControllerProvider
              .overrideWith((Ref ref) => _FakeLangController(AppLanguage.hi)),
          shellTabsProvider.overrideWithValue(const <Widget>[
            Text('HomeBody'),
            Text('SongsBody'),
            Text('BibleBody'),
            Text('JourneyBody'),
          ]),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final double homeY = tester.getCenter(find.text('मुख्य')).dy;
    final double songsY = tester.getCenter(find.text('गीत')).dy;
    final double bibleY = tester.getCenter(find.text('बाइबल')).dy;
    final double journeyY = tester.getCenter(find.text('यात्रा')).dy;

    expect((songsY - homeY).abs(), lessThanOrEqualTo(0.5),
        reason: 'Songs label baseline ($songsY) drifted from Home ($homeY)');
    expect((bibleY - homeY).abs(), lessThanOrEqualTo(0.5));
    expect((journeyY - homeY).abs(), lessThanOrEqualTo(0.5));
  });

  testWidgets('RemoveAdsCard disabled Loading button meets WCAG 4.5:1 contrast in dark & light mode',
      (WidgetTester tester) async {
    final AppStrings en = AppStrings(AppLanguage.en);
    for (final ThemeMode mode in const <ThemeMode>[ThemeMode.dark, ThemeMode.light]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey<ThemeMode>(mode),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: Scaffold(
            body: RemoveAdsCard(
              s: en,
              adFree: false,
              pending: false,
              product: null,
              onBuy: () {},
              onRestore: () {},
              onOpenDetails: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      final Finder loadingLabel = find.text('Loading…');
      expect(loadingLabel, findsOneWidget);

      final FilledButton btn = tester.widget<FilledButton>(
        find.ancestor(of: loadingLabel, matching: find.byType(FilledButton)),
      );
      final Color? bg = btn.style?.backgroundColor?.resolve(<WidgetState>{WidgetState.disabled});
      final Color? fg = btn.style?.foregroundColor?.resolve(<WidgetState>{WidgetState.disabled});
      expect(bg, isNotNull);
      expect(fg, isNotNull);
      final double ratio = _contrastRatio(bg!, fg!);
      expect(ratio, greaterThanOrEqualTo(4.5),
          reason: 'Disabled Loading button contrast in $mode was ${ratio.toStringAsFixed(2)}:1');
    }
  });
}
