import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Opens the OS application settings page so users can grant revoked
/// camera, microphone, or photo library permissions.
abstract final class AppSettingsLauncher {
  static const MethodChannel _channel = MethodChannel('com.sambag.app/settings');

  @visibleForTesting
  static Future<bool> Function()? testOpenHandler;

  static Future<bool> openAppSettings() async {
    final handler = testOpenHandler;
    if (handler != null) {
      return handler();
    }
    try {
      final opened = await _channel.invokeMethod<bool>('openAppSettings');
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
