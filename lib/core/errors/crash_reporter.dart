import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';
import 'global_error_handler.dart';

/// Returns `true` when running on a platform supported by `firebase_crashlytics`.
bool isCrashlyticsSupportedPlatform() {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

bool _defaultIsCrashlyticsAvailable() =>
    isCrashlyticsSupportedPlatform() && Firebase.apps.isNotEmpty;

/// Configures Crashlytics collection (enabled in non-debug builds by default).
Future<void> configureCrashlytics({
  bool? enabled,
  bool Function()? isAvailable,
  Future<void> Function(bool)? setCollectionEnabled,
}) async {
  final available = isAvailable ?? _defaultIsCrashlyticsAvailable;
  if (!available()) return;

  final targetEnabled = enabled ?? !kDebugMode;
  final setter =
      setCollectionEnabled ??
      FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled;
  try {
    await setter(targetEnabled);
  } catch (e, stack) {
    AppLogger.warning(
      'Failed to configure FirebaseCrashlytics collection',
      tag: 'Crashlytics',
      error: e,
      stackTrace: stack,
    );
  }
}

/// Creates a [FlutterExceptionHandler] forwarding fatal Flutter errors to Crashlytics.
FlutterExceptionHandler createCrashlyticsFlutterErrorReporter({
  bool Function()? isAvailable,
  Future<void> Function(FlutterErrorDetails)? recordFlutterFatalError,
}) {
  final available = isAvailable ?? _defaultIsCrashlyticsAvailable;
  return (FlutterErrorDetails details) {
    if (!available()) return;
    final recorder =
        recordFlutterFatalError ??
        FirebaseCrashlytics.instance.recordFlutterFatalError;
    unawaited(
      recorder(details).catchError((Object e, StackTrace stack) {
        AppLogger.warning(
          'Failed to report Flutter error to Crashlytics',
          tag: 'Crashlytics',
          error: e,
          stackTrace: stack,
        );
      }),
    );
  };
}

/// Creates a [GlobalErrorReporter] forwarding platform/async errors to Crashlytics.
GlobalErrorReporter createCrashlyticsErrorReporter({
  bool Function()? isAvailable,
  Future<void> Function(
    Object error,
    StackTrace? stackTrace, {
    required bool fatal,
    String? reason,
  })?
  recordError,
}) {
  final available = isAvailable ?? _defaultIsCrashlyticsAvailable;
  return (
    Object error,
    StackTrace? stackTrace, {
    required bool fatal,
    String? reason,
  }) {
    if (!available()) return;
    final Future<void> Function(
      Object error,
      StackTrace? stackTrace, {
      required bool fatal,
      String? reason,
    })
    recorder =
        recordError ??
        (
          Object err,
          StackTrace? stack, {
          required bool fatal,
          String? reason,
        }) => FirebaseCrashlytics.instance.recordError(
          err,
          stack,
          fatal: fatal,
          reason: reason,
        );
    unawaited(
      recorder(error, stackTrace, fatal: fatal, reason: reason).catchError((
        Object e,
        StackTrace stack,
      ) {
        AppLogger.warning(
          'Failed to report platform error to Crashlytics',
          tag: 'Crashlytics',
          error: e,
          stackTrace: stack,
        );
      }),
    );
  };
}
