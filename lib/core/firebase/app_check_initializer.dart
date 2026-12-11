import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';

/// Провайдер Firebase App Check, выбранный для текущей платформы и режима сборки.
enum AppCheckTargetKind {
  androidDebug,
  androidPlayIntegrity,
  appleDebug,
  appleAppAttestWithDeviceCheckFallback,
  webDebug,
  webRecaptchaV3,
  unsupported,
}

const String _envWebRecaptchaKey = String.fromEnvironment(
  'FIREBASE_APP_CHECK_WEB_RECAPTCHA_KEY',
);
const String _envDebugToken = String.fromEnvironment(
  'FIREBASE_APP_CHECK_DEBUG_TOKEN',
);

/// Определяет целевой провайдер App Check для указанной платформы и режима сборки.
AppCheckTargetKind resolveAppCheckTarget({
  required bool isWeb,
  required TargetPlatform platform,
  required bool isDebugMode,
  String webRecaptchaSiteKey = '',
}) {
  if (isWeb) {
    if (isDebugMode) {
      return AppCheckTargetKind.webDebug;
    }
    return webRecaptchaSiteKey.trim().isNotEmpty
        ? AppCheckTargetKind.webRecaptchaV3
        : AppCheckTargetKind.unsupported;
  }

  switch (platform) {
    case TargetPlatform.android:
      return isDebugMode
          ? AppCheckTargetKind.androidDebug
          : AppCheckTargetKind.androidPlayIntegrity;
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      return isDebugMode
          ? AppCheckTargetKind.appleDebug
          : AppCheckTargetKind.appleAppAttestWithDeviceCheckFallback;
    case TargetPlatform.windows:
    case TargetPlatform.linux:
    case TargetPlatform.fuchsia:
      return AppCheckTargetKind.unsupported;
  }
}

/// Активирует Firebase App Check сразу после `Firebase.initializeApp`.
///
/// В debug-режиме использует debug-провайдеры; в release/profile —
/// App Attest с fallback на DeviceCheck (iOS/macOS) и Play Integrity (Android).
/// Ошибки активации перехватываются и логируются, чтобы не блокировать запуск.
Future<bool> initializeAppCheck({
  FirebaseAppCheck? appCheck,
  bool? isDebugMode,
  bool? isWeb,
  TargetPlatform? platform,
  String? webRecaptchaSiteKey,
  String? debugToken,
}) async {
  final effectiveWeb = isWeb ?? kIsWeb;
  final effectivePlatform = platform ?? defaultTargetPlatform;
  final effectiveDebug = isDebugMode ?? kDebugMode;
  final effectiveSiteKey = (webRecaptchaSiteKey ?? _envWebRecaptchaKey).trim();
  final rawDebugToken = (debugToken ?? _envDebugToken).trim();
  final normalizedDebugToken = rawDebugToken.isEmpty ? null : rawDebugToken;

  final target = resolveAppCheckTarget(
    isWeb: effectiveWeb,
    platform: effectivePlatform,
    isDebugMode: effectiveDebug,
    webRecaptchaSiteKey: effectiveSiteKey,
  );

  if (target == AppCheckTargetKind.unsupported) {
    AppLogger.info(
      'Firebase App Check skipped: unsupported configuration '
      '(isWeb=$effectiveWeb, platform=$effectivePlatform, debug=$effectiveDebug).',
      tag: 'AppCheck',
    );
    return false;
  }

  final instance = appCheck ?? FirebaseAppCheck.instance;

  try {
    switch (target) {
      case AppCheckTargetKind.androidDebug:
        await instance.activate(
          providerAndroid: AndroidDebugProvider(
            debugToken: normalizedDebugToken,
          ),
        );
      case AppCheckTargetKind.androidPlayIntegrity:
        await instance.activate(
          providerAndroid: const AndroidPlayIntegrityProvider(),
        );
      case AppCheckTargetKind.appleDebug:
        await instance.activate(
          providerApple: AppleDebugProvider(
            debugToken: normalizedDebugToken,
          ),
        );
      case AppCheckTargetKind.appleAppAttestWithDeviceCheckFallback:
        await instance.activate(
          providerApple:
              const AppleAppAttestWithDeviceCheckFallbackProvider(),
        );
      case AppCheckTargetKind.webDebug:
        await instance.activate(
          providerWeb: WebDebugProvider(
            debugToken: normalizedDebugToken,
          ),
        );
      case AppCheckTargetKind.webRecaptchaV3:
        await instance.activate(
          providerWeb: ReCaptchaV3Provider(effectiveSiteKey),
        );
      case AppCheckTargetKind.unsupported:
        return false;
    }

    await instance.setTokenAutoRefreshEnabled(true);
    return true;
  } catch (e, st) {
    AppLogger.warning(
      'Firebase App Check activation skipped',
      tag: 'AppCheck',
      error: e,
      stackTrace: st,
    );
    return false;
  }
}
