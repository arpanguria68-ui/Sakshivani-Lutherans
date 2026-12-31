import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/shared/widgets/error_boundary.dart';

void main() {
  test('friendlyErrorMessage maps network/permission errors and hides raw internals', () {
    expect(
      friendlyErrorMessage(Exception('SocketException: Failed host lookup')),
      'No internet connection or request timed out. Please try again.',
    );
    expect(
      friendlyErrorMessage(Exception('Location permission denied')),
      'Permission was denied. Check app permissions in Settings and try again.',
    );
    expect(
      friendlyErrorMessage(
        Exception('SQLITE_CORRUPT /data/user/0/secret.db'),
        fallback: 'Could not load song. Please try again.',
      ),
      'Could not load song. Please try again.',
    );
  });

  testWidgets('SakshiErrorBoundaryWidget renders recoverable fallback card',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SakshiErrorBoundaryWidget(
          details: FlutterErrorDetails(exception: StateError('boom')),
        ),
      ),
    );
    expect(find.text('This section could not load.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });
}
