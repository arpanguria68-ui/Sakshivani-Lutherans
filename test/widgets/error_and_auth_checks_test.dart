import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/core/providers.dart';
import 'package:sakshi_vani/data/local/local_storage_service.dart';
import 'package:sakshi_vani/data/repositories/auth_repository.dart';
import 'package:sakshi_vani/features/auth/controller/auth_controller.dart';
import 'package:sakshi_vani/features/auth/domain/app_user.dart';
import 'package:sakshi_vani/features/auth/domain/auth_state.dart';
import 'package:sakshi_vani/features/auth/presentation/forgot_password_screen.dart';
import 'package:sakshi_vani/services/sync_service.dart';

class _FakeAuthController extends AuthController {
  _FakeAuthController({required this.result})
      : super(
          _UnusedAuthRepo(),
          _UnusedSyncService(),
          LocalStorageService(),
        ) {
    state = const AuthState(
      status: AuthStatus.localGuest,
      user: AppUser(uid: 'guest', isAnonymous: true, isLocalOnly: true),
    );
  }

  final bool result;
  final List<String> sentEmails = <String>[];

  @override
  Future<bool> sendPasswordReset(String email) async {
    sentEmails.add(email);
    if (!result) {
      state = state.copyWith(errorMessage: 'Unable to send reset email right now.');
    } else {
      state = state.copyWith(errorMessage: null);
    }
    return result;
  }
}

class _UnusedAuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedSyncService implements SyncService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('ForgotPasswordScreen ignores empty submit', (WidgetTester tester) async {
    final _FakeAuthController ctrl = _FakeAuthController(result: true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith((Ref ref) => ctrl),
        ],
        child: const MaterialApp(home: ForgotPasswordScreen()),
      ),
    );

    await tester.tap(find.text('Send reset link'));
    await tester.pump();
    expect(ctrl.sentEmails, isEmpty);
  });

  testWidgets('ForgotPasswordScreen retains email and shows error on failure', (WidgetTester tester) async {
    final _FakeAuthController ctrl = _FakeAuthController(result: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith((Ref ref) => ctrl),
        ],
        child: const MaterialApp(home: ForgotPasswordScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'reader@example.com');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();

    expect(ctrl.sentEmails, <String>['reader@example.com']);
    expect(find.text('reader@example.com'), findsOneWidget);
    expect(find.text('Unable to send reset email right now.'), findsOneWidget);
  });

  testWidgets('ForgotPasswordScreen shows non-enumerating success message', (WidgetTester tester) async {
    final _FakeAuthController ctrl = _FakeAuthController(result: true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith((Ref ref) => ctrl),
        ],
        child: const MaterialApp(home: ForgotPasswordScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), '  reader@example.com  ');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();

    expect(ctrl.sentEmails, <String>['reader@example.com']);
    expect(
      find.text('If this email exists, password reset instructions have been sent.'),
      findsOneWidget,
    );
  });
}
