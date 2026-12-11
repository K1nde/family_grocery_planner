import 'package:flutter/foundation.dart';

/// Severity levels supported by [AppLogger].
enum AppLogLevel {
  debug('DEBUG'),
  info('INFO'),
  warning('WARN'),
  error('ERROR');

  const AppLogLevel(this.label);

  final String label;
}

/// Callback used to emit formatted log lines.
typedef LogSink = void Function(String line);

/// Centralized, level-filtered logger that stays silent outside debug builds
/// (`kDebugMode == false` by default).
abstract final class AppLogger {
  static bool _enabled = kDebugMode;
  static AppLogLevel _minLevel = AppLogLevel.debug;
  static LogSink _sink = _defaultSink;

  static void _defaultSink(String line) {
    debugPrint(line);
  }

  /// Overrides logger configuration in unit tests.
  @visibleForTesting
  static void configureForTesting({
    bool? enabled,
    AppLogLevel? minLevel,
    LogSink? sink,
  }) {
    if (enabled != null) {
      _enabled = enabled;
    }
    if (minLevel != null) {
      _minLevel = minLevel;
    }
    if (sink != null) {
      _sink = sink;
    }
  }

  /// Restores default debug-only logger behavior after a test.
  @visibleForTesting
  static void resetForTesting() {
    _enabled = kDebugMode;
    _minLevel = AppLogLevel.debug;
    _sink = _defaultSink;
  }

  static void debug(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      AppLogLevel.debug,
      message,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void info(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      AppLogLevel.info,
      message,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void warning(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      AppLogLevel.warning,
      message,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void error(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      AppLogLevel.error,
      message,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void log(
    AppLogLevel level,
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!_enabled || level.index < _minLevel.index) {
      return;
    }
    final prefix = tag != null && tag.isNotEmpty
        ? '[${level.label}][$tag]'
        : '[${level.label}]';
    final buffer = StringBuffer('$prefix $message');
    if (error != null) {
      buffer.write(': $error');
    }
    if (stackTrace != null) {
      buffer.write('\n$stackTrace');
    }
    _sink(buffer.toString());
  }
}
