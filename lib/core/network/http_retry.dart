import 'dart:async';
import 'dart:io' as io;
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../logging/app_logger.dart';

/// Asynchronous delay callback, injectable for fast deterministic tests.
typedef RetrySleepFn = Future<void> Function(Duration delay);

final math.Random _retryRandom = math.Random();

/// Whether an HTTP status code represents a transient failure safe to retry.
bool isRetryableHttpStatus(int statusCode) {
  return statusCode == 408 ||
      statusCode == 429 ||
      (statusCode >= 500 && statusCode <= 599);
}

/// Whether a thrown error indicates a transient transport/timeout failure.
bool isRetryableNetworkError(Object error) {
  return error is TimeoutException ||
      error is io.SocketException ||
      error is http.ClientException;
}

/// Parses an integer-seconds `Retry-After` response header, clamped to [maxDelay].
Duration? parseRetryAfterHeader(
  String? rawValue, {
  Duration maxDelay = const Duration(seconds: 2),
}) {
  final trimmed = rawValue?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return null;
  }
  final seconds = int.tryParse(trimmed);
  if (seconds == null || seconds < 0) {
    return null;
  }
  final ms = (seconds * 1000).clamp(0, maxDelay.inMilliseconds);
  return Duration(milliseconds: ms);
}

/// Computes bounded exponential backoff delay for 1-based [attempt].
Duration computeBackoffDelay({
  required int attempt,
  required Duration initialDelay,
  required double backoffMultiplier,
  required Duration maxDelay,
  double? jitterFactor,
}) {
  final exponent = math.max(0, attempt - 1);
  final rawMs =
      initialDelay.inMilliseconds * math.pow(backoffMultiplier, exponent);
  final factor = jitterFactor ?? (0.85 + _retryRandom.nextDouble() * 0.30);
  final jitteredMs = (rawMs * factor).round();
  final clampedMs = jitteredMs.clamp(0, maxDelay.inMilliseconds);
  return Duration(milliseconds: clampedMs);
}

/// Executes an HTTP GET request with per-attempt timeout and exponential backoff
/// on transient errors or retryable status codes (`408`, `429`, `5xx`).
Future<http.Response> getWithRetry(
  http.Client client,
  Uri url, {
  Map<String, String>? headers,
  Duration timeout = const Duration(milliseconds: 3500),
  int maxAttempts = 3,
  Duration initialDelay = const Duration(milliseconds: 300),
  double backoffMultiplier = 2.0,
  Duration maxDelay = const Duration(seconds: 2),
  RetrySleepFn? sleep,
  double Function()? jitterFactor,
}) async {
  final attempts = math.max(1, maxAttempts);
  final sleeper = sleep ?? Future<void>.delayed;

  for (var attempt = 1; attempt <= attempts; attempt++) {
    try {
      final response = await client.get(url, headers: headers).timeout(timeout);
      if (!isRetryableHttpStatus(response.statusCode) || attempt == attempts) {
        return response;
      }

      final delay = parseRetryAfterHeader(
            response.headers['retry-after'],
            maxDelay: maxDelay,
          ) ??
          computeBackoffDelay(
            attempt: attempt,
            initialDelay: initialDelay,
            backoffMultiplier: backoffMultiplier,
            maxDelay: maxDelay,
            jitterFactor: jitterFactor?.call(),
          );
      AppLogger.debug(
        'Retrying GET ${url.host} after HTTP ${response.statusCode} '
        '(attempt $attempt/$attempts, delay ${delay.inMilliseconds}ms)',
        tag: 'HttpRetry',
      );
      await sleeper(delay);
    } catch (e) {
      if (!isRetryableNetworkError(e) || attempt == attempts) {
        rethrow;
      }
      final delay = computeBackoffDelay(
        attempt: attempt,
        initialDelay: initialDelay,
        backoffMultiplier: backoffMultiplier,
        maxDelay: maxDelay,
        jitterFactor: jitterFactor?.call(),
      );
      AppLogger.debug(
        'Retrying GET ${url.host} after transient error '
        '(attempt $attempt/$attempts, delay ${delay.inMilliseconds}ms)',
        tag: 'HttpRetry',
        error: e,
      );
      await sleeper(delay);
    }
  }

  throw StateError('Unreachable retry state for $url');
}

/// Runs an arbitrary async [action] with exponential backoff while [shouldRetry]
/// returns `true`.
Future<T> runWithRetry<T>(
  Future<T> Function() action, {
  required bool Function(Object error) shouldRetry,
  int maxAttempts = 2,
  Duration initialDelay = const Duration(milliseconds: 250),
  double backoffMultiplier = 2.0,
  Duration maxDelay = const Duration(seconds: 2),
  RetrySleepFn? sleep,
  double Function()? jitterFactor,
}) async {
  final attempts = math.max(1, maxAttempts);
  final sleeper = sleep ?? Future<void>.delayed;

  for (var attempt = 1; attempt <= attempts; attempt++) {
    try {
      return await action();
    } catch (e) {
      if (!shouldRetry(e) || attempt == attempts) {
        rethrow;
      }
      final delay = computeBackoffDelay(
        attempt: attempt,
        initialDelay: initialDelay,
        backoffMultiplier: backoffMultiplier,
        maxDelay: maxDelay,
        jitterFactor: jitterFactor?.call(),
      );
      AppLogger.debug(
        'Retrying async call (attempt $attempt/$attempts, '
        'delay ${delay.inMilliseconds}ms)',
        tag: 'Retry',
        error: e,
      );
      await sleeper(delay);
    }
  }

  throw StateError('Unreachable retry state');
}
