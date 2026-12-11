import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String kFallbackAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.0.0',
);

const MethodChannel _defaultSettingsChannel = MethodChannel(
  'com.sambag.app/settings',
);

/// Reads the native app version (`versionName` on Android,
/// `CFBundleShortVersionString` on iOS) with graceful fallback to
/// [kFallbackAppVersion] when unavailable (e.g. unit/widget tests or web).
Future<String> loadAppVersion({MethodChannel? channel}) async {
  final effectiveChannel = channel ?? _defaultSettingsChannel;
  try {
    final raw = await effectiveChannel.invokeMethod<String>('getAppVersion');
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
  } on MissingPluginException {
    return kFallbackAppVersion;
  } on PlatformException {
    return kFallbackAppVersion;
  } catch (_) {
    return kFallbackAppVersion;
  }
  return kFallbackAppVersion;
}

/// Provides the dynamic application version string for Settings UI.
final appVersionProvider = FutureProvider<String>((ref) => loadAppVersion());
