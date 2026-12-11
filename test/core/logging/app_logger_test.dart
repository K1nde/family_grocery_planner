import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/core/logging/app_logger.dart';

void main() {
  tearDown(AppLogger.resetForTesting);

  group('AppLogger', () {
    test('does not emit logs when disabled', () {
      final recorded = <String>[];
      AppLogger.configureForTesting(
        enabled: false,
        minLevel: AppLogLevel.debug,
        sink: recorded.add,
      );

      AppLogger.debug('debug message', tag: 'Test');
      AppLogger.info('info message', tag: 'Test');
      AppLogger.warning('warn message', tag: 'Test');
      AppLogger.error('error message', tag: 'Test', error: Exception('boom'));

      expect(recorded, isEmpty);
    });

    test('filters out logs below configured minimum level', () {
      final recorded = <String>[];
      AppLogger.configureForTesting(
        enabled: true,
        minLevel: AppLogLevel.warning,
        sink: recorded.add,
      );

      AppLogger.debug('debug message');
      AppLogger.info('info message');
      AppLogger.warning('warn message', tag: 'Sync');
      AppLogger.error('error message', tag: 'Sync');

      expect(recorded, <String>[
        '[WARN][Sync] warn message',
        '[ERROR][Sync] error message',
      ]);
    });

    test('formats tag, error, and stackTrace when enabled', () {
      final recorded = <String>[];
      AppLogger.configureForTesting(
        enabled: true,
        minLevel: AppLogLevel.debug,
        sink: recorded.add,
      );

      AppLogger.error(
        'Upload failed',
        tag: 'StoreService',
        error: StateError('bad state'),
        stackTrace: StackTrace.fromString('line1'),
      );

      expect(recorded, <String>[
        '[ERROR][StoreService] Upload failed: Bad state: bad state\nline1',
      ]);
    });
  });
}
