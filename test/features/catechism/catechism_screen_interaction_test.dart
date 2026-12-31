import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/core/l10n/app_strings.dart';
import 'package:sakshi_vani/core/providers.dart';
import 'package:sakshi_vani/core/theme/app_theme.dart';
import 'package:sakshi_vani/data/local/local_storage_service.dart';
import 'package:sakshi_vani/data/models/catechism_chapter.dart';
import 'package:sakshi_vani/features/catechism/presentation/catechism_chapter_screen.dart';
import 'package:sakshi_vani/features/catechism/presentation/catechism_screen.dart';
import 'package:sakshi_vani/features/reader/controller/reader_settings_controller.dart';
import 'package:sakshi_vani/services/tts_service.dart';
import 'package:sakshi_vani/shared/widgets/sakshi_openrive_elements.dart';

class _NoOpTtsService extends Fake implements TtsService {
  @override
  Future<void> stop() async {}

  @override
  Future<void> pause() async {}
}

const List<CatechismChapter> _sampleChapters = <CatechismChapter>[
  CatechismChapter(
    id: 'commandments',
    title: 'दस आज्ञा (The Ten Commandments)',
    content: '''
# पहली आज्ञा
परमेश्वर तेरा ईश्वर मैं हूँ, किसी दूसरे को ईश्वर मत मान।
इसका क्या अर्थ है?
हम सब वस्तुओं से अधिक ईश्वर का भय, प्रेम और भरोसा रखें।
''',
  ),
  CatechismChapter(
    id: 'creed',
    title: 'प्रेरितों का विश्वास दर्पण (The Creed)',
    content: '''
# पहला भाग: सृष्टि के विषय में
मैं सर्वशक्तिमान पिता परमेश्वर पर विश्वास रखता हूँ।
जिसने आकाश और पृथ्वी को बनाया।
''',
  ),
  CatechismChapter(
    id: 'prayer',
    title: "प्रभु की प्रार्थना (The Lord's Prayer)",
    content: '''
# प्रवेशन
हे हमारे पिता तू जो स्वर्ग में है।
तेरा नाम पवित्र माना जाए, तेरा राज्य आए।
''',
  ),
];

Widget _buildTestApp({
  bool disableAnimations = false,
  AppLanguage language = AppLanguage.en,
}) {
  final GoRouter router = GoRouter(
    initialLocation: '/catechism',
    routes: <RouteBase>[
      GoRoute(
        path: '/catechism',
        builder: (_, __) => const CatechismScreen(),
      ),
      GoRoute(
        path: '/catechism/:chapterId',
        builder: (_, GoRouterState state) => CatechismChapterScreen(
          chapterId: state.pathParameters['chapterId'] ?? '',
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: <Override>[
      catechismChaptersProvider.overrideWith((Ref ref) async => _sampleChapters),
      appStringsProvider.overrideWithValue(AppStrings(language)),
      readerSettingsControllerProvider.overrideWith(
        (Ref ref) => ReaderSettingsController(LocalStorageService()),
      ),
      ttsServiceProvider.overrideWithValue(_NoOpTtsService()),
    ],
    child: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        disableAnimations: disableAnimations,
      ),
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    ),
  );
}

Future<void> _pumpFrames(WidgetTester tester, {int ms = 320}) async {
  // OpenRiveCatechismSeal runs an ambient loop when animations are enabled, so
  // advance finite frames instead of calling pumpAndSettle().
  final int steps = (ms / 16).ceil().clamp(1, 30);
  for (int i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('touch expands inline accordion, switches cleanly, and navigates to reader',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_buildTestApp());
    await _pumpFrames(tester, ms: 160);

    // Header wax seal crest and count badge stay anchored above list.
    expect(find.byType(OpenRiveCatechismSeal), findsOneWidget);
    expect(find.text('3 chapters'), findsOneWidget);
    expect(find.text('Read chapter'), findsNothing);

    // Tap chapter 1 to expand inline preview (Amie 1317709420).
    await tester.tap(find.text('दस आज्ञा (The Ten Commandments)'));
    await _pumpFrames(tester, ms: 300);

    expect(find.text('Read chapter'), findsOneWidget);
    expect(find.textContaining('परमेश्वर तेरा ईश्वर मैं हूँ'), findsOneWidget);

    // Mid-switch: tapping chapter 2 collapses chapter 1 and opens chapter 2.
    await tester.tap(find.text('प्रेरितों का विश्वास दर्पण (The Creed)'));
    await _pumpFrames(tester, ms: 300);

    expect(find.text('Read chapter'), findsOneWidget);
    expect(find.textContaining('मैं सर्वशक्तिमान पिता परमेश्वर'), findsOneWidget);
    expect(find.textContaining('परमेश्वर तेरा ईश्वर मैं हूँ'), findsNothing);

    // Open chapter reader via CTA -> anchored badge & title appear (Agora 1129464228).
    await tester.tap(find.text('Read chapter'));
    await _pumpFrames(tester, ms: 400);

    expect(find.byType(CatechismChapterScreen), findsOneWidget);
    expect(find.text('प्रेरितों का विश्वास दर्पण (The Creed)'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
  });

  testWidgets('pointer cancel does not activate chapter card', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_buildTestApp());
    await _pumpFrames(tester, ms: 120);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('दस आज्ञा (The Ten Commandments)')),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.cancel();
    await _pumpFrames(tester, ms: 200);

    expect(find.text('Read chapter'), findsNothing);
  });

  testWidgets('search filters live, keeps wax seal anchored on empty state, and clears',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_buildTestApp());
    await _pumpFrames(tester, ms: 120);

    await tester.enterText(find.byType(TextField), 'Creed');
    await _pumpFrames(tester, ms: 160);

    expect(find.text('1 of 3 chapters'), findsOneWidget);
    expect(find.text('प्रेरितों का विश्वास दर्पण (The Creed)'), findsOneWidget);
    expect(find.text('दस आज्ञा (The Ten Commandments)'), findsNothing);

    // Empty state preserves anchored wax seal crest + clear action.
    await tester.enterText(find.byType(TextField), 'zzzz-no-match');
    await _pumpFrames(tester, ms: 160);

    expect(find.byType(OpenRiveCatechismSeal), findsOneWidget);
    expect(find.text('0 of 3 chapters'), findsOneWidget);
    expect(find.textContaining('No catechism chapters match'), findsOneWidget);

    await tester.tap(find.text('Clear search'));
    await _pumpFrames(tester, ms: 160);

    expect(find.text('3 chapters'), findsOneWidget);
  });

  testWidgets('keyboard Enter/Space toggles, Enter opens reader, Escape closes & restores focus',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(720, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_buildTestApp());
    await _pumpFrames(tester, ms: 160);

    // Focus the first chapter header directly via its debugLabel.
    final FocusNode headerNode = FocusManager.instance.rootScope.descendants.firstWhere(
      (FocusNode n) => n.debugLabel == 'catechism-header-commandments',
    );
    headerNode.requestFocus();
    await _pumpFrames(tester, ms: 80);

    // Press Enter to expand inline preview.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _pumpFrames(tester, ms: 280);
    expect(find.text('Read chapter'), findsOneWidget);

    // Press Escape to collapse and verify focus stays on the opener header.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _pumpFrames(tester, ms: 280);
    expect(find.text('Read chapter'), findsNothing);
    expect(headerNode.hasFocus, isTrue);

    // Press Space to re-expand.
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await _pumpFrames(tester, ms: 280);
    expect(find.text('Read chapter'), findsOneWidget);

    // Escape on search with active query clears query first.
    await tester.enterText(find.byType(TextField), 'प्रार्थना');
    await _pumpFrames(tester, ms: 120);
    expect(find.text('1 of 3 chapters'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _pumpFrames(tester, ms: 160);
    expect(find.text('3 chapters'), findsOneWidget);

    // Tab into Read chapter CTA and activate with Enter -> Escape pops reader.
    final FocusNode ch1Node = FocusManager.instance.rootScope.descendants.firstWhere(
      (FocusNode n) => n.debugLabel == 'catechism-header-commandments',
    );
    ch1Node.requestFocus();
    await _pumpFrames(tester, ms: 60);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _pumpFrames(tester, ms: 260);
    expect(find.text('Read chapter'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await _pumpFrames(tester, ms: 60);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _pumpFrames(tester, ms: 400);
    expect(find.byType(CatechismChapterScreen), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _pumpFrames(tester, ms: 400);
    expect(find.byType(CatechismScreen), findsOneWidget);
  });

  testWidgets('reduced motion disables Hero flights and settles expansion immediately',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_buildTestApp(disableAnimations: true));
    await tester.pump();
    await tester.pump();

    // Every HeroMode wrapper in CatechismScreen is disabled under reduced motion.
    final Iterable<HeroMode> heroModes = tester.widgetList<HeroMode>(find.byType(HeroMode));
    expect(heroModes, isNotEmpty);
    for (final HeroMode mode in heroModes) {
      expect(mode.enabled, isFalse);
    }

    // Pressing chapter 1 does not scale down under reduced motion.
    final TestGesture hold = await tester.startGesture(
      tester.getCenter(find.text('दस आज्ञा (The Ten Commandments)')),
    );
    await tester.pump();
    final Iterable<AnimatedScale> scales =
        tester.widgetList<AnimatedScale>(find.byType(AnimatedScale));
    for (final AnimatedScale s in scales) {
      expect(s.scale, 1.0);
    }
    await hold.up();
    await tester.pump();

    // Expansion settles cleanly on the very next frame with zero lag.
    expect(find.text('Read chapter'), findsOneWidget);
    expect(find.textContaining('परमेश्वर तेरा ईश्वर मैं हूँ'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('Hindi UI mode translates chrome while preserving verbatim sacred text',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_buildTestApp(language: AppLanguage.hi, disableAnimations: true));
    await tester.pumpAndSettle();

    expect(find.text('धर्मशिक्षा'), findsOneWidget);
    expect(find.text('3 अध्याय'), findsOneWidget);

    await tester.tap(find.text('दस आज्ञा (The Ten Commandments)'));
    await tester.pumpAndSettle();

    expect(find.text('अध्याय पढ़ें'), findsOneWidget);
    expect(find.text('समेतें'), findsOneWidget);
    expect(find.textContaining('परमेश्वर तेरा ईश्वर मैं हूँ'), findsOneWidget);
  });
}
