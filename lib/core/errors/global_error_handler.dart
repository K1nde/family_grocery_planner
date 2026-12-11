import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';

/// Callback used by production crash reporters (e.g. Crashlytics / Sentry).
typedef GlobalErrorReporter = void Function(
  Object error,
  StackTrace? stackTrace, {
  required bool fatal,
  String? reason,
});

/// Installs top-level Flutter framework and platform/async error handlers so
/// unhandled errors are logged via [AppLogger] and forwarded to [onReportError].
void installGlobalErrorHandlers({
  FlutterExceptionHandler? onFlutterError,
  FlutterExceptionHandler? onReportFlutterError,
  GlobalErrorReporter? onReportError,
  @visibleForTesting bool? isReleaseMode,
}) {
  final releaseMode = isReleaseMode ?? kReleaseMode;

  FlutterError.onError = (FlutterErrorDetails details) {
    AppLogger.error(
      'Unhandled Flutter framework error',
      tag: 'FlutterError',
      error: details.exception,
      stackTrace: details.stack,
    );
    if (onReportFlutterError != null) {
      try {
        onReportFlutterError(details);
      } catch (_) {}
    } else if (onReportError != null) {
      try {
        onReportError(
          details.exception,
          details.stack,
          fatal: true,
          reason: details.context?.toDescription(),
        );
      } catch (_) {}
    }
    if (onFlutterError != null) {
      onFlutterError(details);
    } else if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    AppLogger.error(
      'Unhandled platform error',
      tag: 'PlatformError',
      error: error,
      stackTrace: stack,
    );
    if (onReportError != null) {
      try {
        onReportError(
          error,
          stack,
          fatal: true,
          reason: 'PlatformDispatcher.onError',
        );
      } catch (_) {}
    }
    // In release builds without a crash reporter, let the error propagate to
    // the OS crash handler instead of silently swallowing it.
    return onReportError != null || !releaseMode;
  };
}
