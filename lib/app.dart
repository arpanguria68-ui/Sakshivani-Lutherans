import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/app_strings.dart';
import 'core/providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'shared/widgets/error_boundary.dart';
import 'shared/widgets/sakshi_loading_screen.dart';

const List<LocalizationsDelegate<dynamic>> _kLocalizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

const List<Locale> _kSupportedLocales = <Locale>[
  Locale('hi'),
  Locale('en'),
];

class SakshiVaniApp extends ConsumerWidget {
  const SakshiVaniApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<void> bootstrap = ref.watch(appBootstrapProvider);
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final AppLanguage appLang = ref.watch(appLanguageControllerProvider);
    final Locale locale = Locale(appLang.name);

    return bootstrap.when(
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Sakshi Vani',
        locale: locale,
        supportedLocales: _kSupportedLocales,
        localizationsDelegates: _kLocalizationsDelegates,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: const SakshiLoadingScreen(),
      ),
      error: (error, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Sakshi Vani',
        locale: locale,
        supportedLocales: _kSupportedLocales,
        localizationsDelegates: _kLocalizationsDelegates,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: _BootstrapErrorScreen(
          error: error,
          onRetry: () => ref.invalidate(appBootstrapProvider),
        ),
      ),
      data: (_) {
        final router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'Sakshi Vani',
          locale: locale,
          supportedLocales: _kSupportedLocales,
          localizationsDelegates: _kLocalizationsDelegates,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: router,
          builder: (BuildContext context, Widget? child) {
            final bool isDark = Theme.of(context).brightness == Brightness.dark;
            final SystemUiOverlayStyle overlay = (isDark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(statusBarColor: Colors.transparent);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlay,
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }
}

class _BootstrapErrorScreen extends StatelessWidget {
  const _BootstrapErrorScreen({
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final String message = friendlyErrorMessage(
      error,
      fallback: 'We could not finish starting Sakshi Vani. Please try again.',
    );
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline_rounded, size: 48),
              const SizedBox(height: 12),
              const Text(
                'Initialization failed',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
