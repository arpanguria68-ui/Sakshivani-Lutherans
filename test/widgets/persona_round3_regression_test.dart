import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/core/l10n/app_language_controller.dart';
import 'package:sakshi_vani/core/l10n/app_strings.dart';
import 'package:sakshi_vani/core/providers.dart';
import 'package:sakshi_vani/core/theme/app_theme.dart';
import 'package:sakshi_vani/data/local/local_storage_service.dart';
import 'package:sakshi_vani/services/session_tracker_service.dart';
import 'package:sakshi_vani/features/journey/presentation/journey_visualizations.dart';
import 'package:sakshi_vani/features/onboarding/presentation/onboarding_screen.dart';
import 'package:sakshi_vani/features/shell/presentation/main_shell_screen.dart';
import 'package:sakshi_vani/features/shell/providers/shell_tabs_provider.dart';
import 'package:sakshi_vani/shared/widgets/loading_skeleton.dart';
import 'package:sakshi_vani/shared/widgets/tactile_button.dart';

class _FakeLangController extends AppLanguageController {
  _FakeLangController(AppLanguage initial) : super(LocalStorageService()) {
    state = initial;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('Bottom nav English JOURNEY tab does not overflow at 1.3x or 2.0x on 360px wide',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final double scale in const <double>[1.3, 2.0]) {
      final GoRouter router = GoRouter(
        initialLocation: '/tab/journey',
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
                .overrideWith((Ref ref) => _FakeLangController(AppLanguage.en)),
            shellTabsProvider.overrideWithValue(const <Widget>[
              Text('Home'),
              Text('Songs'),
              Text('Bible'),
              Text('Journey'),
            ]),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            builder: (BuildContext context, Widget? child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: const Size(360, 640),
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Bottom nav overflowed at ${scale}x');
    }
  });

  testWidgets('Hindi MaterialLocalizations translates AppBar Back button tooltip',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hi'),
        supportedLocales: const <Locale>[Locale('hi'), Locale('en')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (BuildContext context) {
            final String backTooltip = MaterialLocalizations.of(context).backButtonTooltip;
            return Scaffold(appBar: AppBar(title: Text(backTooltip)));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Back'), findsNothing);
    expect(find.byType(Text), findsOneWidget);
    final String localized = tester.widget<Text>(find.byType(Text)).data!;
    expect(RegExp(r'[\u0900-\u097F]').hasMatch(localized), isTrue,
        reason: 'Expected Devanagari Back tooltip, got "$localized"');
  });

  testWidgets('OnboardingScreen exposes EN/हिंदी toggle with >=48dp target',
      (WidgetTester tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/onboarding',
      routes: <RouteBase>[
        GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
        GoRoute(path: '/tab/home', builder: (_, __) => const Scaffold(body: Text('Home'))),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appLanguageControllerProvider
              .overrideWith((Ref ref) => _FakeLangController(AppLanguage.hi)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder enBtn = find.text('EN');
    expect(enBtn, findsOneWidget);
    expect(find.text('आगे बढ़ें'), findsOneWidget);

    final RenderBox box = tester.renderObject<RenderBox>(
      find.ancestor(of: enBtn, matching: find.byType(TextButton)),
    );
    expect(box.size.height, greaterThanOrEqualTo(48));

    await tester.tap(enBtn);
    await tester.pumpAndSettle();

    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('हिंदी'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('VerseHeroSkeleton does not duplicate caption in Semantics tree',
      (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: VerseHeroSkeleton(caption: 'बाइबल डेटा डाउनलोड हो रहा है…'),
        ),
      ),
    );
    await tester.pump();

    expect(find.bySemanticsLabel('बाइबल डेटा डाउनलोड हो रहा है…'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('TactileSegmentBar meets 48dp touch target height', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TactileSegmentBar(
            labels: const <String>['पथ', 'चरागाह', 'कलीसिया'],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Size size = tester.getSize(find.byType(TactileSegmentBar));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  test('stopBtn copy clarifies audio stop instead of ambiguous close', () {
    expect(const AppStrings(AppLanguage.hi).stopBtn, 'ऑडियो रोकें');
    expect(const AppStrings(AppLanguage.en).stopBtn, 'Stop audio');
  });

  testWidgets('RhythmRingCard renders cleanly at 2.0x font scale on 360px wide',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const SessionSummary summary = SessionSummary(
      totalSeconds: 720,
      weekSeconds: 300,
      todaySeconds: 120,
      sessionCount: 6,
      morningSeconds: 400,
      afternoonSeconds: 200,
      eveningSeconds: 120,
      nightSeconds: 0,
      dailySeconds: <String, int>{},
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2.0),
              disableAnimations: true,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: RhythmRingCard(
                summary: summary,
                insights: RhythmInsights.compute(const <String>{}),
                strings: const AppStrings(AppLanguage.en),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2.0 min'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
