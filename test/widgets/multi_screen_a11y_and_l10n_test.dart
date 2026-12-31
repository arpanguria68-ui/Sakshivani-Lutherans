import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/core/l10n/app_language_controller.dart';
import 'package:sakshi_vani/core/l10n/app_strings.dart';
import 'package:sakshi_vani/core/providers.dart';
import 'package:sakshi_vani/core/theme/app_theme.dart';
import 'package:sakshi_vani/data/local/local_storage_service.dart';
import 'package:sakshi_vani/data/models/quiz_question.dart';
import 'package:sakshi_vani/data/repositories/planner_repository.dart';
import 'package:sakshi_vani/features/planner/presentation/planner_screen.dart';
import 'package:sakshi_vani/features/quiz/presentation/quiz_screen.dart';
import 'package:sakshi_vani/features/reader/presentation/reader_settings_sheet.dart';
import 'package:sakshi_vani/features/search/presentation/global_search_screen.dart';
import 'package:sakshi_vani/shared/widgets/voice_search_mic_button.dart';

class _FakeLangController extends AppLanguageController {
  _FakeLangController(AppLanguage initial) : super(LocalStorageService()) {
    state = initial;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget wrap({
    required Widget child,
    required List<Override> overrides,
    ThemeMode themeMode = ThemeMode.dark,
    double fontScale = 2.0,
    Size size = const Size(360, 800),
  }) {
    return ProviderScope(
      overrides: <Override>[
        appLanguageControllerProvider
            .overrideWith((Ref ref) => _FakeLangController(AppLanguage.hi)),
        ...overrides,
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(fontScale),
            disableAnimations: true,
          ),
          child: child,
        ),
      ),
    );
  }

  testWidgets('ReaderSettingsSheet renders Hindi chrome with zero overflow at 2.0x dark mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        overrides: const <Override>[],
        child: Scaffold(
          body: Builder(
            builder: (BuildContext context) => ElevatedButton(
              onPressed: () => showReaderSettingsSheet(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('पठन सेटिंग्स'), findsOneWidget);
    expect(find.text('अक्षर आकार'), findsOneWidget);
    expect(find.text('सेपिया'), findsOneWidget);
    expect(find.text('Reading settings'), findsNothing);
    expect(find.text('Sepia'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PlannerScreen picker renders Hindi with zero overflow at 2.0x dark mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        overrides: <Override>[
          activePlanProvider.overrideWith((Ref ref) async => null),
        ],
        child: const PlannerScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('पठन योजना चुनें'), findsOneWidget);
    expect(find.text('Choose a reading plan'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PlannerScreen active plan renders Hindi with zero overflow at 2.0x dark mode',
      (WidgetTester tester) async {
    final ActivePlan plan = ActivePlan(
      planKey: 'gospels_30',
      startDate: DateTime.now(),
    );
    await tester.pumpWidget(
      wrap(
        overrides: <Override>[
          activePlanProvider.overrideWith((Ref ref) async => plan),
          completedDaysProvider('gospels_30').overrideWith((Ref ref) async => <int>{}),
          activityDatesProvider.overrideWith((Ref ref) async => <DateTime>{}),
        ],
        child: const PlannerScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('बदलें'), findsOneWidget);
    expect(find.text('प्रगति'), findsOneWidget);
    expect(find.text('आगामी'), findsOneWidget);
    expect(find.text('Change'), findsNothing);
    expect(find.text('Progress'), findsNothing);
    expect(find.text('Coming up'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QuizScreen renders Hindi chrome and completes cleanly at 2.0x dark mode',
      (WidgetTester tester) async {
    const List<QuizQuestion> qs = <QuizQuestion>[
      QuizQuestion(
        id: 'q1',
        text: 'नौका किसने बनाई?',
        options: <String>['नूह', 'मूसा'],
        correctOptionIndex: 0,
        difficulty: 'easy',
        explanation: 'उत्पत्ति 6।',
      ),
    ];

    await tester.pumpWidget(
      wrap(
        overrides: <Override>[
          quizQuestionsProvider.overrideWith((Ref ref) async => qs),
        ],
        child: const QuizScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('बाइबल प्रश्नोत्तरी'), findsOneWidget);
    expect(find.text('प्रश्न 1/1'), findsOneWidget);
    expect(find.text('Bible Quiz'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('नूह'));
    await tester.pumpAndSettle();
    expect(find.text('व्याख्या'), findsOneWidget);
    expect(find.text('समाप्त करें'), findsOneWidget);

    await tester.tap(find.text('समाप्त करें'));
    await tester.pumpAndSettle();
    expect(find.text('प्रश्नोत्तरी पूर्ण'), findsOneWidget);
    expect(find.text('अंक: 1 / 1'), findsOneWidget);
    expect(find.text('फिर से खेलें'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GlobalSearchScreen renders Hindi prompt and tooltip at 2.0x dark mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        overrides: const <Override>[],
        child: const GlobalSearchScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('संपूर्ण खोज'), findsOneWidget);
    expect(find.byTooltip('बोलकर आदेश दें या खोजें (TinyASR)'), findsOneWidget);
    expect(find.textContaining('Type or tap the mic'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('VoiceSearchMicButton uses localized Hindi tooltip by default',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        overrides: const <Override>[],
        child: Scaffold(
          body: VoiceSearchMicButton(onTranscript: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('ऑफ़लाइन ध्वनि खोज (TinyASR)'), findsOneWidget);
    expect(find.byTooltip('Offline voice search (TinyASR)'), findsNothing);
  });
}
