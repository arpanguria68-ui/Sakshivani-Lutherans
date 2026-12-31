import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/core/l10n/app_language_controller.dart';
import 'package:sakshi_vani/core/l10n/app_strings.dart';
import 'package:sakshi_vani/core/providers.dart';
import 'package:sakshi_vani/core/theme/app_theme.dart';
import 'package:sakshi_vani/data/local/local_storage_service.dart';
import 'package:sakshi_vani/data/models/catechism_chapter.dart';
import 'package:sakshi_vani/data/models/song.dart';
import 'package:sakshi_vani/data/repositories/content_repository.dart';
import 'package:sakshi_vani/data/search/hybrid_tracker.dart';
import 'package:sakshi_vani/features/journey/presentation/journey_visualizations.dart';
import 'package:sakshi_vani/features/learn/data/companion_repository.dart';
import 'package:sakshi_vani/features/learn/data/live_corpus_provider.dart';
import 'package:sakshi_vani/features/settings/presentation/legal_document_screen.dart';

class _FakeLangController extends AppLanguageController {
  _FakeLangController(AppLanguage initial) : super(LocalStorageService()) {
    state = initial;
  }
}

class _FakeContentRepository implements ContentRepository {
  @override
  Future<List<Song>> getSongs({
    String query = '',
    String book = 'sakshivani',
  }) async =>
      const <Song>[];

  @override
  Future<List<CatechismChapter>> getCatechismChapters() async => const <CatechismChapter>[
        CatechismChapter(
          id: '10-app4',
          title: 'परिशिष्ट 4: व्यक्तिगत प्रार्थनाएँ',
          content:
              '# शीर्षक\n**प्रार्थना:**\n> [cite_start]"हे सर्वशक्तिमान परमेश्वर मेरी सहायता कर"\n> मैं तेरे नाम का धन्यवाद करता हूँ।',
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('First Learn Path lesson is Hindi (Psalm 23:1 Hindi before English)', () {
    expect(kLearningPathNodes.first.id, 'psalm_23_1_hi');
    expect(kLearningPathNodes.first.languageCode, 'hi');
    expect(kLearningPathNodes[1].id, 'psalm_23_1_en');
  });

  test('liveHybridMatcherProvider strips markdown and [cite_start] from Catechism lines',
      () async {
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        contentRepositoryProvider.overrideWithValue(_FakeContentRepository()),
      ],
    );
    addTearDown(container.dispose);

    final HybridCorpusMatcher matcher =
        await container.read(liveHybridMatcherProvider.future);
    final List<HybridMatch> hits = matcher.search('हे सर्वशक्तिमान परमेश्वर');
    expect(hits, isNotEmpty);
    for (final String line in hits.first.doc.lines) {
      expect(line, isNot(contains('[cite_start]')));
      expect(line, isNot(contains('**')));
      expect(line, isNot(startsWith('>')));
      expect(line, isNot(startsWith('#')));
    }
  });

  testWidgets('LegalDocumentScreen opens in Hindi when app language is Hindi',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appLanguageControllerProvider
              .overrideWith((Ref ref) => _FakeLangController(AppLanguage.hi)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LegalDocumentScreen(document: LegalDocument.privacy),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('गोपनीयता नीति'), findsOneWidget);
    expect(find.text('Privacy policy'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ThirtyDayHeatmap uses Hindi labels and units in Hindi mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ThirtyDayHeatmap(
            activeDates: const <String>{},
            dailySeconds: const <String, int>{},
            insights: RhythmInsights.compute(const <String>{}),
            strings: const AppStrings(AppLanguage.hi),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('दिन'), findsWidgets);
    expect(find.textContaining('बार'), findsWidgets);
    expect(find.text('0d'), findsNothing);
    expect(find.text('30d'), findsNothing);
    expect(find.text('0x'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (Widget w) => w is Tooltip && (w.message?.contains('Rest day') ?? false),
      ),
      findsNothing,
    );
  });
}
