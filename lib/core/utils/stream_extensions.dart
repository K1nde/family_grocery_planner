import 'dart:async';

import '../logging/app_logger.dart';

extension StreamErrorFallbackExt<T> on Stream<T> {
  /// Перехватывает ошибки потока, логирует их и эмитит [fallback]
  /// вместо проглатывания (в отличие от `Stream.handleError`, который
  /// игнорирует возвращаемое значение и оставляет StreamProvider в AsyncLoading).
  Stream<T> onErrorReturnValue(
    T fallback, {
    String? logTag,
    String? logMessage,
  }) {
    return transform(
      StreamTransformer<T, T>.fromHandlers(
        handleData: (data, sink) => sink.add(data),
        handleError: (error, stackTrace, sink) {
          if (logMessage != null) {
            AppLogger.warning(
              logMessage,
              tag: logTag ?? 'Stream',
              error: error,
              stackTrace: stackTrace,
            );
          }
          sink.add(fallback);
        },
      ),
    );
  }
}
