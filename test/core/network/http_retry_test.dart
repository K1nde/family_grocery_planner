import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:family_grocery_planner/core/network/http_retry.dart';

void main() {
  group('http_retry', () {
    test('getWithRetry retries 503 with exponential backoff and returns 200', () async {
      var calls = 0;
      final delays = <Duration>[];
      final client = MockClient((_) async {
        calls++;
        if (calls < 3) {
          return http.Response('Service Unavailable', 503);
        }
        return http.Response('{"ok": true}', 200);
      });

      final response = await getWithRetry(
        client,
        Uri.parse('https://example.com/product'),
        maxAttempts: 3,
        initialDelay: const Duration(milliseconds: 100),
        backoffMultiplier: 2.0,
        maxDelay: const Duration(seconds: 2),
        jitterFactor: () => 1.0,
        sleep: (d) async => delays.add(d),
      );

      expect(response.statusCode, 200);
      expect(calls, 3);
      expect(delays, const <Duration>[
        Duration(milliseconds: 100),
        Duration(milliseconds: 200),
      ]);
    });

    test('getWithRetry honors Retry-After header on 429', () async {
      var calls = 0;
      final delays = <Duration>[];
      final client = MockClient((_) async {
        calls++;
        if (calls == 1) {
          return http.Response(
            'Rate Limited',
            429,
            headers: const {'retry-after': '1'},
          );
        }
        return http.Response('OK', 200);
      });

      final response = await getWithRetry(
        client,
        Uri.parse('https://example.com/product'),
        maxAttempts: 3,
        maxDelay: const Duration(seconds: 2),
        sleep: (d) async => delays.add(d),
      );

      expect(response.statusCode, 200);
      expect(calls, 2);
      expect(delays, const <Duration>[Duration(seconds: 1)]);
    });

    test('getWithRetry retries TimeoutException and SocketException', () async {
      var timeoutCalls = 0;
      final timeoutClient = MockClient((_) async {
        timeoutCalls++;
        if (timeoutCalls == 1) {
          throw TimeoutException('timed out');
        }
        return http.Response('OK', 200);
      });

      final res1 = await getWithRetry(
        timeoutClient,
        Uri.parse('https://example.com/t'),
        sleep: (_) async {},
      );
      expect(res1.statusCode, 200);
      expect(timeoutCalls, 2);

      var socketCalls = 0;
      final socketClient = MockClient((_) async {
        socketCalls++;
        if (socketCalls < 3) {
          throw const SocketException('offline');
        }
        return http.Response('OK', 200);
      });

      final res2 = await getWithRetry(
        socketClient,
        Uri.parse('https://example.com/s'),
        sleep: (_) async {},
      );
      expect(res2.statusCode, 200);
      expect(socketCalls, 3);
    });

    test('getWithRetry does not retry 404 or 400 and stops at maxAttempts', () async {
      for (final status in const <int>[400, 404]) {
        var calls = 0;
        final client = MockClient((_) async {
          calls++;
          return http.Response('client error', status);
        });
        final response = await getWithRetry(
          client,
          Uri.parse('https://example.com/err'),
          sleep: (_) async {},
        );
        expect(response.statusCode, status);
        expect(calls, 1);
      }

      var alwaysFailCalls = 0;
      final always503 = MockClient((_) async {
        alwaysFailCalls++;
        return http.Response('down', 503);
      });
      final finalRes = await getWithRetry(
        always503,
        Uri.parse('https://example.com/down'),
        maxAttempts: 3,
        sleep: (_) async {},
      );
      expect(finalRes.statusCode, 503);
      expect(alwaysFailCalls, 3);

      var alwaysThrowCalls = 0;
      final throwingClient = MockClient((_) async {
        alwaysThrowCalls++;
        throw const SocketException('unreachable');
      });
      await expectLater(
        () => getWithRetry(
          throwingClient,
          Uri.parse('https://example.com/unreachable'),
          maxAttempts: 2,
          sleep: (_) async {},
        ),
        throwsA(isA<SocketException>()),
      );
      expect(alwaysThrowCalls, 2);
    });

    test('runWithRetry retries only when shouldRetry returns true', () async {
      var transientCalls = 0;
      final result = await runWithRetry<String>(
        () async {
          transientCalls++;
          if (transientCalls == 1) {
            throw TimeoutException('transient');
          }
          return 'ok';
        },
        shouldRetry: isRetryableNetworkError,
        maxAttempts: 2,
        sleep: (_) async {},
      );
      expect(result, 'ok');
      expect(transientCalls, 2);

      var fatalCalls = 0;
      await expectLater(
        () => runWithRetry<String>(
          () async {
            fatalCalls++;
            throw ArgumentError('bad input');
          },
          shouldRetry: isRetryableNetworkError,
          maxAttempts: 3,
          sleep: (_) async {},
        ),
        throwsArgumentError,
      );
      expect(fatalCalls, 1);
    });
  });
}
