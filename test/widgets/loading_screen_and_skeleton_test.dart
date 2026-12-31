import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/core/theme/app_theme.dart';
import 'package:sakshi_vani/features/onboarding/presentation/widgets/awassi_sheep_mascot.dart';
import 'package:sakshi_vani/shared/widgets/loading_skeleton.dart';
import 'package:sakshi_vani/shared/widgets/sakshi_loading_screen.dart';

Widget _wrap(
  Widget child, {
  Brightness brightness = Brightness.light,
  bool disableAnimations = false,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(390, 844),
      disableAnimations: disableAnimations,
    ),
    child: MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('SakshiLoadingScreen renders brand, Nuri mascot, and progress bar in light and dark mode',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _wrap(const SakshiLoadingScreen(), disableAnimations: true),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AwassiSheepMascot), findsOneWidget);
    expect(find.text('साक्षी वाणी'), findsOneWidget);
    expect(find.text('Sakshi Vani'), findsOneWidget);
    expect(find.text('भजन और वचन तैयार हो रहे हैं…'), findsOneWidget);
    expect(find.text('Preparing your hymns & scripture…'), findsNothing);

    await tester.pumpWidget(
      _wrap(
        const SakshiLoadingScreen(),
        brightness: Brightness.dark,
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('साक्षी वाणी'), findsOneWidget);
  });

  testWidgets('SakshiLoadingScreen animates smoothly without overflow',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_wrap(const SakshiLoadingScreen()));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.byType(AwassiSheepMascot), findsOneWidget);
  });

  testWidgets('All editorial skeletons render cleanly and settle under reduced motion',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final List<Widget> skeletons = <Widget>[
      const VerseHeroSkeleton(caption: 'Downloading Bible data…'),
      const ContinuityStripSkeleton(),
      const CatechismListSkeleton(),
      const SongListSkeleton(),
      const ChapterBodySkeleton(),
      const PlannerCardSkeleton(),
    ];

    for (final Widget sk in skeletons) {
      await tester.pumpWidget(_wrap(sk, disableAnimations: true));
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonShimmer), findsOneWidget);

      await tester.pumpWidget(
        _wrap(sk, brightness: Brightness.dark, disableAnimations: true),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonShimmer), findsOneWidget);
    }
  });
}
