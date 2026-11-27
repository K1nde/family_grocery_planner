// ignore_for_file: deprecated_member_use

import 'package:family_grocery_planner/core/firebase/app_check_initializer.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockFirebaseAppCheck extends Mock implements FirebaseAppCheck {}

void main() {
  setUpAll(() {
    registerFallbackValue(AndroidProvider.playIntegrity);
    registerFallbackValue(AppleProvider.deviceCheck);
    registerFallbackValue(const AndroidPlayIntegrityProvider());
    registerFallbackValue(const AppleDeviceCheckProvider());
    registerFallbackValue(const WindowsDebugProvider());
    registerFallbackValue(ReCaptchaV3Provider('fallback'));
  });

  group('resolveAppCheckTarget', () {
    test('selects debug providers on Android/iOS/macOS/Web in debug mode', () {
      expect(
        resolveAppCheckTarget(
          isWeb: false,
          platform: TargetPlatform.android,
          isDebugMode: true,
        ),
        AppCheckTargetKind.androidDebug,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: false,
          platform: TargetPlatform.iOS,
          isDebugMode: true,
        ),
        AppCheckTargetKind.appleDebug,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: false,
          platform: TargetPlatform.macOS,
          isDebugMode: true,
        ),
        AppCheckTargetKind.appleDebug,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: true,
          platform: TargetPlatform.linux,
          isDebugMode: true,
        ),
        AppCheckTargetKind.webDebug,
      );
    });

    test(
        'selects Play Integrity and App Attest fallback in release, '
        'reCAPTCHA v3 on web with site key, and unsupported otherwise', () {
      expect(
        resolveAppCheckTarget(
          isWeb: false,
          platform: TargetPlatform.android,
          isDebugMode: false,
        ),
        AppCheckTargetKind.androidPlayIntegrity,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: false,
          platform: TargetPlatform.iOS,
          isDebugMode: false,
        ),
        AppCheckTargetKind.appleAppAttestWithDeviceCheckFallback,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: false,
          platform: TargetPlatform.macOS,
          isDebugMode: false,
        ),
        AppCheckTargetKind.appleAppAttestWithDeviceCheckFallback,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: true,
          platform: TargetPlatform.android,
          isDebugMode: false,
          webRecaptchaSiteKey: 'site-key-123',
        ),
        AppCheckTargetKind.webRecaptchaV3,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: true,
          platform: TargetPlatform.android,
          isDebugMode: false,
          webRecaptchaSiteKey: '   ',
        ),
        AppCheckTargetKind.unsupported,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: false,
          platform: TargetPlatform.windows,
          isDebugMode: false,
        ),
        AppCheckTargetKind.unsupported,
      );
      expect(
        resolveAppCheckTarget(
          isWeb: false,
          platform: TargetPlatform.linux,
          isDebugMode: true,
        ),
        AppCheckTargetKind.unsupported,
      );
    });
  });

  group('initializeAppCheck', () {
    late MockFirebaseAppCheck mockAppCheck;

    void stubSuccess() {
      when(
        () => mockAppCheck.activate(
          webProvider: any(named: 'webProvider'),
          providerWeb: any(named: 'providerWeb'),
          androidProvider: any(named: 'androidProvider'),
          appleProvider: any(named: 'appleProvider'),
          providerAndroid: any(named: 'providerAndroid'),
          providerApple: any(named: 'providerApple'),
          providerWindows: any(named: 'providerWindows'),
        ),
      ).thenAnswer((_) async {});
      when(() => mockAppCheck.setTokenAutoRefreshEnabled(any()))
          .thenAnswer((_) async {});
    }

    setUp(() {
      mockAppCheck = MockFirebaseAppCheck();
    });

    test('activates Play Integrity on Android release and enables auto-refresh',
        () async {
      stubSuccess();

      final ok = await initializeAppCheck(
        appCheck: mockAppCheck,
        isWeb: false,
        platform: TargetPlatform.android,
        isDebugMode: false,
      );

      expect(ok, isTrue);
      verify(
        () => mockAppCheck.activate(
          webProvider: any(named: 'webProvider'),
          providerWeb: any(named: 'providerWeb'),
          androidProvider: any(named: 'androidProvider'),
          appleProvider: any(named: 'appleProvider'),
          providerAndroid:
              any(named: 'providerAndroid', that: isA<AndroidPlayIntegrityProvider>()),
          providerApple: any(named: 'providerApple'),
          providerWindows: any(named: 'providerWindows'),
        ),
      ).called(1);
      verify(() => mockAppCheck.setTokenAutoRefreshEnabled(true)).called(1);
    });

    test('activates App Attest with DeviceCheck fallback on iOS release',
        () async {
      stubSuccess();

      final ok = await initializeAppCheck(
        appCheck: mockAppCheck,
        isWeb: false,
        platform: TargetPlatform.iOS,
        isDebugMode: false,
      );

      expect(ok, isTrue);
      verify(
        () => mockAppCheck.activate(
          webProvider: any(named: 'webProvider'),
          providerWeb: any(named: 'providerWeb'),
          androidProvider: any(named: 'androidProvider'),
          appleProvider: any(named: 'appleProvider'),
          providerAndroid: any(named: 'providerAndroid'),
          providerApple: any(
            named: 'providerApple',
            that: isA<AppleAppAttestWithDeviceCheckFallbackProvider>(),
          ),
          providerWindows: any(named: 'providerWindows'),
        ),
      ).called(1);
      verify(() => mockAppCheck.setTokenAutoRefreshEnabled(true)).called(1);
    });

    test('activates debug providers with optional debug token in debug mode',
        () async {
      stubSuccess();

      final okAndroid = await initializeAppCheck(
        appCheck: mockAppCheck,
        isWeb: false,
        platform: TargetPlatform.android,
        isDebugMode: true,
        debugToken: 'debug-uuid-android',
      );
      expect(okAndroid, isTrue);
      verify(
        () => mockAppCheck.activate(
          webProvider: any(named: 'webProvider'),
          providerWeb: any(named: 'providerWeb'),
          androidProvider: any(named: 'androidProvider'),
          appleProvider: any(named: 'appleProvider'),
          providerAndroid: any(
            named: 'providerAndroid',
            that: isA<AndroidDebugProvider>().having(
              (p) => p.debugToken,
              'debugToken',
              'debug-uuid-android',
            ),
          ),
          providerApple: any(named: 'providerApple'),
          providerWindows: any(named: 'providerWindows'),
        ),
      ).called(1);

      final okApple = await initializeAppCheck(
        appCheck: mockAppCheck,
        isWeb: false,
        platform: TargetPlatform.iOS,
        isDebugMode: true,
        debugToken: '  debug-uuid-apple  ',
      );
      expect(okApple, isTrue);
      verify(
        () => mockAppCheck.activate(
          webProvider: any(named: 'webProvider'),
          providerWeb: any(named: 'providerWeb'),
          androidProvider: any(named: 'androidProvider'),
          appleProvider: any(named: 'appleProvider'),
          providerAndroid: any(named: 'providerAndroid'),
          providerApple: any(
            named: 'providerApple',
            that: isA<AppleDebugProvider>().having(
              (p) => p.debugToken,
              'debugToken',
              'debug-uuid-apple',
            ),
          ),
          providerWindows: any(named: 'providerWindows'),
        ),
      ).called(1);
    });

    test('skips activation and returns false on unsupported platforms', () async {
      final ok = await initializeAppCheck(
        appCheck: mockAppCheck,
        isWeb: false,
        platform: TargetPlatform.windows,
        isDebugMode: false,
      );

      expect(ok, isFalse);
      verifyZeroInteractions(mockAppCheck);
    });

    test('catches activation failure without crashing startup', () async {
      when(
        () => mockAppCheck.activate(
          webProvider: any(named: 'webProvider'),
          providerWeb: any(named: 'providerWeb'),
          androidProvider: any(named: 'androidProvider'),
          appleProvider: any(named: 'appleProvider'),
          providerAndroid: any(named: 'providerAndroid'),
          providerApple: any(named: 'providerApple'),
          providerWindows: any(named: 'providerWindows'),
        ),
      ).thenThrow(Exception('attestation unavailable'));

      final ok = await initializeAppCheck(
        appCheck: mockAppCheck,
        isWeb: false,
        platform: TargetPlatform.android,
        isDebugMode: false,
      );

      expect(ok, isFalse);
    });
  });
}
