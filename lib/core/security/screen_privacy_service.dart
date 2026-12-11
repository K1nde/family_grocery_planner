import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../logging/app_logger.dart';

/// Manages platform-level screen privacy protections (such as Android
/// `FLAG_SECURE` and iOS app-switcher blur overlay) using reference counting
/// so overlapping protected screens or dialogs do not clear protection early.
abstract final class ScreenPrivacyService {
  static const MethodChannel channel = MethodChannel('com.sambag.app/privacy');

  static int _activeLocks = 0;

  /// Whether at least one privacy-protected route or dialog is currently active.
  static bool get isProtected => _activeLocks > 0;

  /// Increments the active privacy lock count and enables platform protection
  /// when transitioning from 0 to 1.
  static Future<void> acquire() async {
    _activeLocks += 1;
    if (_activeLocks == 1) {
      await _setNativeSecure(true);
    }
  }

  /// Decrements the active privacy lock count and disables platform protection
  /// when the last protected route or dialog disposes.
  static Future<void> release() async {
    if (_activeLocks <= 0) {
      _activeLocks = 0;
      return;
    }
    _activeLocks -= 1;
    if (_activeLocks == 0) {
      await _setNativeSecure(false);
    }
  }

  @visibleForTesting
  static Future<void> resetForTesting() async {
    final hadLock = _activeLocks > 0;
    _activeLocks = 0;
    if (hadLock) {
      await _setNativeSecure(false);
    }
  }

  static Future<void> _setNativeSecure(bool secure) async {
    if (kIsWeb) {
      return;
    }
    final platform = defaultTargetPlatform;
    if (platform != TargetPlatform.android && platform != TargetPlatform.iOS) {
      return;
    }
    try {
      await channel.invokeMethod<void>('setSecure', {'secure': secure});
    } on MissingPluginException {
      // Ignored in tests or targets without native handler registration.
    } catch (e) {
      AppLogger.warning(
        'Failed to update screen privacy flag',
        tag: 'ScreenPrivacy',
        error: e,
      );
    }
  }
}
