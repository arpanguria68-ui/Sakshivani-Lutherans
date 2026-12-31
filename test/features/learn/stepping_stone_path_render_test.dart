import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakshi_vani/features/learn/data/companion_repository.dart';
import 'package:sakshi_vani/features/learn/presentation/widgets/duolingo_learn_assets.dart';
import 'package:sakshi_vani/features/learn/presentation/widgets/stepping_stone_path.dart';

void main() {
  testWidgets(
    'SteppingStonePath renders 3D pucks, treasure chest, mascot pedestal, trophy, and callout popover without overflow',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final CompanionState state = CompanionState(
        completedNodeIds: <String>{
          kLearningPathNodes[0].id,
          kLearningPathNodes[1].id,
        },
      );
      int? claimedUnit;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(1.25),
              disableAnimations: true,
            ),
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: <Widget>[
                  SteppingStonePath(
                    state: state,
                    isHi: false,
                    selectedNodeId: null,
                    onSelectNode: (_) {},
                    onOpenStudyPlans: () {},
                    onClaimUnitChest: (int u) async {
                      claimedUnit = u;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Start'), findsOneWidget);
      expect(find.byType(DuolingoLessonPuck), findsWidgets);
      expect(find.byType(DuolingoTreasureChest3D), findsWidgets);
      expect(find.byType(DuolingoMascotPedestal), findsWidgets);

      // Tap the ready Unit 1 treasure chest to open the Duolingo speech-callout popover
      await tester.tap(find.byType(DuolingoTreasureChest3D).first);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(DuolingoCalloutPopover), findsOneWidget);
      expect(find.text('Open Chest +35 Jyoti'), findsOneWidget);

      await tester.tap(find.text('Open Chest +35 Jyoti'));
      await tester.pump();
      expect(claimedUnit, equals(1));
    },
  );
}
