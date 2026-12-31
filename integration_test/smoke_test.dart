import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sakshi_vani/main.dart' as app;

Finder _skipButton() => find.byWidgetPredicate(
      (Widget w) =>
          w is Text &&
          (w.data == 'छोड़ें / Skip' || w.data == 'छोड़ें' || w.data == 'Skip'),
    );

Finder _homeReady() => find.byWidgetPredicate(
      (Widget w) =>
          (w is Text &&
              (w.data == 'मुख्य' || w.data == 'Home' || w.data == 'HOME')) ||
          (w is Icon && w.icon == Icons.menu_book_outlined),
    );

Future<void> pumpUntilAppReady(
  WidgetTester tester, {
  Duration timeout = const Duration(seconds: 120),
}) async {
  final DateTime end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 400));
    if (_skipButton().evaluate().isNotEmpty ||
        _homeReady().evaluate().isNotEmpty ||
        find.text('Initialization failed').evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for app UI');
}

Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final DateTime end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 400));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for $finder');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('skip onboarding, reach home, open Bible tab', (WidgetTester tester) async {
    final ErrorWidgetBuilder prevErrorBuilder = ErrorWidget.builder;
    try {
      app.main();
      await pumpUntilAppReady(tester);

      if (find.text('Initialization failed').evaluate().isNotEmpty) {
        fail('App bootstrap failed on device');
      }

      if (_skipButton().evaluate().isNotEmpty) {
        await tester.tap(_skipButton().first);
        await pumpUntilFound(tester, _homeReady());
      }

      expect(_homeReady(), findsWidgets);

      final Finder bibleTab = find.text('बाइबल').evaluate().isNotEmpty
          ? find.text('बाइबल').first
          : find.byIcon(Icons.menu_book_outlined).first;
      await tester.tap(bibleTab);
      await tester.pump(const Duration(seconds: 2));

      final Finder bibleUi = find.byWidgetPredicate(
        (Widget w) =>
            (w is Text &&
                (w.data?.contains('Downloading Bible') == true ||
                    w.data?.contains('Loading Bible') == true ||
                    w.data?.contains('बाइबल डेटा डाउनलोड') == true ||
                    w.data == 'Retry download')) ||
            w is DropdownButtonFormField<int>,
      );
      await pumpUntilFound(tester, bibleUi, timeout: const Duration(seconds: 45));

      expect(bibleUi, findsWidgets);
    } finally {
      ErrorWidget.builder = prevErrorBuilder;
    }
  });
}
