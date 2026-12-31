import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/bootstrap/crashlytics_bootstrap.dart';

/// Converts an exception into a safe, user-friendly message without leaking
/// internal stack traces, file paths, or raw SDK errors into the UI.
String friendlyErrorMessage(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  debugPrint('[UI Error] $error');
  final String text = error.toString().toLowerCase();
  if (text.contains('socketexception') ||
      text.contains('failed host lookup') ||
      text.contains('network') ||
      text.contains('timeout') ||
      text.contains('timed out')) {
    return 'No internet connection or request timed out. Please try again.';
  }
  if (text.contains('permission') || text.contains('denied')) {
    return 'Permission was denied. Check app permissions in Settings and try again.';
  }
  return fallback;
}

/// Replaces Flutter's red error screen with a calm, recoverable card so a broken
/// widget never blanks the rest of the app or exposes internals to users.
class SakshiErrorBoundaryWidget extends StatelessWidget {
  const SakshiErrorBoundaryWidget({
    super.key,
    required this.details,
  });

  final FlutterErrorDetails details;

  static void install() {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      try {
        CrashlyticsBootstrap.recordNonFatal(
          details.exception,
          details.stack ?? StackTrace.empty,
          reason: 'widget_error_boundary',
        );
      } catch (_) {
        // Firebase may be disabled in local/test runs.
      }
      return SakshiErrorBoundaryWidget(details: details);
    };
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.error_outline_rounded,
                  size: 36,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 10),
                Text(
                  'This section could not load.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  kDebugMode
                      ? details.exceptionAsString()
                      : 'Please go back or reopen the screen to try again.',
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
