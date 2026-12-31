import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/core/l10n/app_language_controller.dart';
import 'package:sakshi_vani/core/l10n/app_strings.dart';
import 'package:sakshi_vani/core/providers.dart';
import 'package:sakshi_vani/core/theme/app_theme.dart';
import 'package:sakshi_vani/data/local/local_storage_service.dart';
import 'package:sakshi_vani/data/repositories/auth_repository.dart';
import 'package:sakshi_vani/features/auth/controller/auth_controller.dart';
import 'package:sakshi_vani/features/auth/domain/app_user.dart';
import 'package:sakshi_vani/features/auth/domain/auth_state.dart';
import 'package:sakshi_vani/features/settings/presentation/settings_screen.dart';
import 'package:sakshi_vani/services/purchase_service.dart';
import 'package:sakshi_vani/services/sync_service.dart';
import 'package:sakshi_vani/services/tinyasr_stt_service.dart';
import 'package:sakshi_vani/services/tts_service.dart';

class _FakeAuthController extends AuthController {
  _FakeAuthController()
      : super(_UnusedAuthRepo(), _UnusedSyncService(), LocalStorageService()) {
    state = const AuthState(
      status: AuthStatus.localGuest,
      user: AppUser(uid: 'guest', isAnonymous: true, isLocalOnly: true),
    );
  }
}

class _FakeTtsService implements TtsService {
  @override
  Future<List<TtsEngineInfo>> availableEngines() async => const <TtsEngineInfo>[];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeTinyAsr implements TinyAsrSttService {
  @override
  Future<bool> isDownloaded() async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakePurchaseService implements PurchaseService {
  @override
  ProductDetails? get removeAdsProduct => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeLangController extends AppLanguageController {
  _FakeLangController(AppLanguage initial) : super(LocalStorageService()) {
    state = initial;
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
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget buildSettings({
    required AppLanguage lang,
    required ThemeMode themeMode,
    required double fontScale,
  }) {
    return ProviderScope(
      overrides: <Override>[
        appLanguageControllerProvider.overrideWith((Ref ref) => _FakeLangController(lang)),
        authControllerProvider.overrideWith((Ref ref) => _FakeAuthController()),
        ttsServiceProvider.overrideWithValue(_FakeTtsService()),
        tinyAsrSttServiceProvider.overrideWithValue(_FakeTinyAsr()),
        purchaseServiceProvider.overrideWithValue(_FakePurchaseService()),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 800),
            textScaler: TextScaler.linear(fontScale),
            disableAnimations: true,
          ),
          child: const SettingsScreen(),
        ),
      ),
    );
  }

  testWidgets('SettingsScreen in Hindi mode renders Hindi headers with no English section leaks',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      buildSettings(lang: AppLanguage.hi, themeMode: ThemeMode.light, fontScale: 1.0),
    );
    await tester.pumpAndSettle();

    expect(find.text('सेटिंग्स'), findsOneWidget);
    expect(find.text('वचन पृष्ठभूमि'), findsOneWidget);
    expect(find.text('Verse Background'), findsNothing);
    expect(find.text('Church Courtesy Mode'), findsNothing);
    expect(find.text('Daily Reminder'), findsNothing);
    expect(find.text('Danger zone'), findsNothing);
  });

  testWidgets('SettingsScreen handles 1.3x and 2.0x font scale in Dark Mode without overflow',
      (WidgetTester tester) async {
    for (final double scale in const <double>[1.3, 2.0]) {
      await tester.pumpWidget(
        buildSettings(lang: AppLanguage.hi, themeMode: ThemeMode.dark, fontScale: scale),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Overflow at ${scale}x dark mode');
    }
  });
}
