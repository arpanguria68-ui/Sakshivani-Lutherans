import 'dart:io';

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
import 'package:sakshi_vani/data/models/bible_verse.dart';
import 'package:sakshi_vani/features/bible/presentation/bible_reader_screen.dart';
import 'package:sakshi_vani/features/bible/presentation/bible_tab.dart'
    show bibleVersesProvider, BibleLocation;
import 'package:sakshi_vani/features/onboarding/presentation/onboarding_screen.dart';
import 'package:sakshi_vani/features/reader/domain/reader_settings.dart';
import 'package:sakshi_vani/features/reader/presentation/reader_body.dart';
import 'package:sakshi_vani/features/shell/presentation/main_shell_screen.dart';
import 'package:sakshi_vani/features/shell/providers/shell_tabs_provider.dart';
import 'package:sakshi_vani/services/analytics_service.dart';
import 'package:sakshi_vani/services/tts_service.dart';
import 'package:sakshi_vani/shared/widgets/sakshi_loading_screen.dart';

class _FakeLangController extends AppLanguageController {
  _FakeLangController(AppLanguage initial) : super(LocalStorageService()) {
    state = initial;
  }
}

class _FakeTtsService implements TtsService {
  @override
  Future<void> stop() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeAnalytics implements AnalyticsService {
  @override
  Future<void> logBibleChapterRead({
    required String language,
    required int bookIndex,
    required int chapterIndex,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
      'BibleReaderScreen displays AppBar, verses, and a compact bottom bar (not full-screen blank)',
      (WidgetTester tester) async {
    const List<BibleVerse> sampleVerses = <BibleVerse>[
      BibleVerse(
        id: 'hi:0:0:1',
        book: 'उत्पत्ति',
        chapter: 1,
        verse: 1,
        text: 'आदि में परमेश्वर ने आकाश और पृथ्वी की सृष्टि की।',
        language: 'hi',
      ),
      BibleVerse(
        id: 'hi:0:0:2',
        book: 'उत्पत्ति',
        chapter: 1,
        verse: 2,
        text: 'और पृथ्वी बेडौल और सुनसान पड़ी थी।',
        language: 'hi',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appLanguageControllerProvider
              .overrideWith((Ref ref) => _FakeLangController(AppLanguage.hi)),
          ttsServiceProvider.overrideWithValue(_FakeTtsService()),
          analyticsServiceProvider.overrideWithValue(_FakeAnalytics()),
          bibleVersesProvider(
            const BibleLocation(language: 'hi', bookIndex: 0, chapterIndex: 0),
          ).overrideWith((Ref ref) async => sampleVerses),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.15),
              disableAnimations: true,
            ),
            child: BibleReaderScreen(language: 'hi', bookIndex: 0, chapterIndex: 0),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.textContaining('आदि में परमेश्वर ने आकाश और पृथ्वी की सृष्टि की।'), findsOneWidget);

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.bottomNavigationBar, isNotNull);
    final RenderBox navBox = tester.renderObject<RenderBox>(
      find.byWidget(scaffold.bottomNavigationBar!),
    );
    expect(
      navBox.size.height,
      lessThanOrEqualTo(100),
      reason: 'Bottom nav bar expanded vertically and covered the Bible reader!',
    );
    expect(find.text('पढ़ा हुआ चिह्नित करें'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'OnboardingScreen renders Hindi copy with zero overflow on 360x640 at 1.15x',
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
            data: MediaQuery.of(context).copyWith(
              size: const Size(360, 640),
              textScaler: const TextScaler.linear(1.15),
              disableAnimations: true,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Step 1 Hindi checks
    expect(find.text('छोड़ें'), findsOneWidget);
    expect(find.text('आगे बढ़ें'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
    expect(find.text('Where would you like to begin today?'), findsNothing);
    expect(tester.takeException(), isNull);

    // Move to step 2
    await tester.tap(find.text('आगे बढ़ें'));
    await tester.pumpAndSettle();

    expect(find.text('साक्षी वाणी खोलें'), findsOneWidget);
    expect(find.text('Open Sakshi Vani'), findsNothing);
    expect(find.text('अभी नहीं — कोई अनुस्मारक नहीं'), findsOneWidget);
    expect(find.text('Not now — no reminders'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MainShellScreen shows visible गीत label on Home tab',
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
          shellTabsProvider.overrideWithValue(const <Widget>[
            Text('HomeContent'),
            Text('SongsContent'),
            Text('BibleContent'),
            Text('JourneyContent'),
          ]),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    for (final String label in const <String>['मुख्य', 'गीत', 'बाइबल', 'यात्रा']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('SakshiLoadingScreen hides English subtitle by default in Hindi mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: SakshiLoadingScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('भजन और वचन तैयार हो रहे हैं…'), findsOneWidget);
    expect(find.text('Preparing your hymns & scripture…'), findsNothing);
  });

  test('AppStrings.backgroundName translates every WebP in assets/backgrounds to Hindi', () {
    const AppStrings hi = AppStrings(AppLanguage.hi);
    final Directory dir = Directory('assets/backgrounds');
    final List<FileSystemEntity> files =
        dir.listSync().where((FileSystemEntity e) => e.path.endsWith('.webp')).toList();
    expect(files, isNotEmpty);

    for (final FileSystemEntity f in files) {
      final String label = hi.backgroundName(f.path.replaceAll('\\', '/'));
      expect(
        RegExp(r'[A-Za-z]').hasMatch(label),
        isFalse,
        reason: 'Background ${f.path} leaked English label "$label" in Hindi mode',
      );
    }
  });

  testWidgets('ReaderBody preserves scroll offset across unmount and remount',
      (WidgetTester tester) async {
    final List<String> lines = List<String>.generate(60, (int i) => 'पंक्ति संख्या ${i + 1}');
    const ReaderSettings settings = ReaderSettings(paperTexture: false);
    final ReaderPalette palette = ReaderPalette.resolve(settings, Brightness.light);

    Widget buildReader() => MaterialApp(
          home: Scaffold(
            body: ReaderBody(
              lines: lines,
              settings: settings,
              palette: palette,
              scrollKey: 'song:sakshivani:999',
            ),
          ),
        );

    await tester.pumpWidget(buildReader());
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final ScrollableState scrolled = tester.state<ScrollableState>(find.byType(Scrollable));
    final double savedOffset = scrolled.position.pixels;
    expect(savedOffset, greaterThan(100));

    // Unmount (simulate Back navigation)
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('List'))));
    await tester.pumpAndSettle();

    // Remount same song
    await tester.pumpWidget(buildReader());
    await tester.pumpAndSettle();
    final ScrollableState restored = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(restored.position.pixels, closeTo(savedOffset, 1.0));
  });
}
