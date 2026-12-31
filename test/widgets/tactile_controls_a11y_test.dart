import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/core/theme/app_tokens.dart';
import 'package:sakshi_vani/shared/widgets/tactile_button.dart';

void main() {
  testWidgets('TactileButton blocks taps when isLoading is true', (WidgetTester tester) async {
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TactileButton(
              isLoading: true,
              onPressed: () => taps++,
              child: const Text('Submit'),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(TactileButton));
    await tester.pump();
    expect(taps, 0);
  });

  testWidgets('TactileButton activates via keyboard Tab + Enter/Space', (WidgetTester tester) async {
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TactileButton(
              onPressed: () => taps++,
              child: const Text('Continue'),
            ),
          ),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taps, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(taps, 2);
  });

  test('AppColors.safePrimaryText returns dark-safe color on dark brightness', () {
    expect(AppColors.safePrimaryText(Brightness.light), AppColors.primary);
    expect(AppColors.safePrimaryText(Brightness.dark), AppColors.primaryDarkText);
  });
}
