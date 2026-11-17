import 'package:flutter/services.dart';

/// Сервис вызова нативного системного Share Sheet (iOS UIActivityViewController /
/// Android ACTION_SEND) с безопасным фолбэком в буфер обмена.
class InviteShareService {
  InviteShareService._();

  static const MethodChannel _channel = MethodChannel('com.sambag.app/share');

  /// Открывает системный share-sheet с текстом [text].
  ///
  /// Возвращает `true`, если нативный share-sheet был показан, и `false`,
  /// если выполнен фолбэк-копирование в буфер обмена.
  static Future<bool> shareText(String text) async {
    try {
      final shared = await _channel.invokeMethod<bool>(
        'share',
        <String, dynamic>{'text': text},
      );
      if (shared == true) {
        return true;
      }
    } on MissingPluginException {
      // Фолбэк на буфер обмена в тестах и на неподдерживаемых платформах.
    } on PlatformException {
      // Фолбэк на буфер обмена при ошибке нативного диалога.
    }

    await Clipboard.setData(ClipboardData(text: text));
    return false;
  }
}
