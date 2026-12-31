import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/features/onboarding/presentation/widgets/awassi_sheep_mascot.dart';
import 'package:sakshi_vani/shared/widgets/sakshi_loading_screen.dart';
import 'package:sakshi_vani/shared/widgets/tactile_button.dart';

void main() {
  Widget wrapReduced(Widget child) {
    return MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Scaffold(body: Center(child: child)),
      ),
    );
  }

  testWidgets('TactileButton fires on tap, blocks when null, and settles under reduced motion',
      (WidgetTester tester) async {
    int taps = 0;
    await tester.pumpWidget(
      wrapReduced(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TactileButton(
              onPressed: () => taps++,
              child: const Text('Go'),
            ),
            const TactileButton(
              onPressed: null,
              child: Text('Disabled'),
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(taps, 1);

    await tester.tap(find.text('Disabled'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('TactileSegmentBar switches selection cleanly under reduced motion',
      (WidgetTester tester) async {
    int selected = 0;
    await tester.pumpWidget(
      wrapReduced(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return SizedBox(
              width: 320,
              child: TactileSegmentBar(
                labels: const <String>['Path', 'Pasture', 'Church'],
                selectedIndex: selected,
                onSelected: (int i) => setState(() => selected = i),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Pasture'));
    await tester.pumpAndSettle();
    expect(selected, 1);
  });

  testWidgets('AwassiSheepMascot and SakshiLoadingScreen settle under reduced motion',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      wrapReduced(
        const Column(
          children: <Widget>[
            SizedBox(height: 120, child: AwassiSheepMascot(size: 96, mood: SheepMood.celebrate)),
            Expanded(child: SakshiLoadingScreen()),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
