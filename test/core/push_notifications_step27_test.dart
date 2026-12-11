import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/localization/app_localizations_ext.dart';
import 'package:family_grocery_planner/core/notifications/push_notification_service.dart';
import 'package:family_grocery_planner/core/utils/app_settings_launcher.dart';
import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/auth/data/auth_service.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/notification_settings_sheet.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockUser extends Mock implements User {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AppSettingsLauncher.testOpenHandler = null;
  });

  group('PushNotificationService', () {
    test('tokenDocId is deterministic 32-char lowercase hex and distinct', () {
      final a1 = PushNotificationService.tokenDocId('token_alpha_123');
      final a2 = PushNotificationService.tokenDocId('  token_alpha_123  ');
      final b = PushNotificationService.tokenDocId('token_beta_456');

      expect(a1, equals(a2));
      expect(a1, isNot(equals(b)));
      expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(a1), isTrue);
      expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(b), isTrue);
    });

    test(
      'initializeForUser registers token, reacts to onTokenRefresh, and unregisterCurrentToken deletes it',
      () async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('users').doc('uid_1').set({
          'uid': 'uid_1',
          'email': 'u1@example.com',
        });

        final refreshController = StreamController<String>();
        addTearDown(refreshController.close);

        final service = PushNotificationService(
          firestore: firestore,
          checkPermissionOverride: () async => PushPermissionState.authorized,
          getTokenOverride: () async => 'fcm_token_initial',
          onTokenRefreshStream: refreshController.stream,
          getInitialMessageOverride: () async => null,
          platformNameOverride: () => 'ios',
        );
        addTearDown(service.dispose);

        await service.initializeForUser(
          userId: 'uid_1',
          localeCode: 'ru',
        );

        final initialDocId =
            PushNotificationService.tokenDocId('fcm_token_initial');
        final initialSnap = await firestore
            .collection('users')
            .doc('uid_1')
            .collection('fcm_tokens')
            .doc(initialDocId)
            .get();
        expect(initialSnap.exists, isTrue);
        expect(initialSnap.data()?['token'], 'fcm_token_initial');
        expect(initialSnap.data()?['platform'], 'ios');
        expect(initialSnap.data()?['locale'], 'ru');
        expect(initialSnap.data()?['updatedAt'], isNotNull);

        // Simulate FCM token rotation.
        refreshController.add('fcm_token_rotated');
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final rotatedDocId =
            PushNotificationService.tokenDocId('fcm_token_rotated');
        final rotatedSnap = await firestore
            .collection('users')
            .doc('uid_1')
            .collection('fcm_tokens')
            .doc(rotatedDocId)
            .get();
        expect(rotatedSnap.exists, isTrue);
        expect(rotatedSnap.data()?['token'], 'fcm_token_rotated');

        // Unregister deletes currently registered token cleanly.
        await service.unregisterCurrentToken(userId: 'uid_1');
        final afterDeleteSnap = await firestore
            .collection('users')
            .doc('uid_1')
            .collection('fcm_tokens')
            .doc(rotatedDocId)
            .get();
        expect(afterDeleteSnap.exists, isFalse);

        // Safe no-op when userId is null or empty.
        await service.unregisterCurrentToken(userId: null);
        await service.unregisterCurrentToken(userId: '');
      },
    );

    test(
      'syncNotificationPreferences and updateUserLocale write expected fields to users/{uid} and active token',
      () async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('users').doc('uid_2').set({
          'uid': 'uid_2',
          'email': 'u2@example.com',
        });

        final service = PushNotificationService(
          firestore: firestore,
          checkPermissionOverride: () async => PushPermissionState.authorized,
          getTokenOverride: () async => 'fcm_tok_2',
          getInitialMessageOverride: () async => null,
          platformNameOverride: () => 'android',
        );
        addTearDown(service.dispose);

        await service.initializeForUser(userId: 'uid_2', localeCode: 'en');
        await service.syncNotificationPreferences(
          userId: 'uid_2',
          prefs: const {
            'itemAdded': true,
            'itemDeleted': false,
            'itemEdited': true,
            'itemStatusChanged': false,
            'userJoined': true,
          },
        );
        await service.updateUserLocale(userId: 'uid_2', localeCode: 'ru_RU');

        final userSnap = await firestore.collection('users').doc('uid_2').get();
        expect(userSnap.data()?['preferredLocale'], 'ru');
        expect(
          userSnap.data()?['notificationPrefs'],
          equals({
            'itemAdded': true,
            'itemDeleted': false,
            'itemEdited': true,
            'itemStatusChanged': false,
            'userJoined': true,
          }),
        );

        final tokSnap = await firestore
            .collection('users')
            .doc('uid_2')
            .collection('fcm_tokens')
            .doc(PushNotificationService.tokenDocId('fcm_tok_2'))
            .get();
        expect(tokSnap.data()?['locale'], 'ru');
      },
    );
  });

  group('AuthController.signOut push cleanup ordering', () {
    test('unregisters current FCM token BEFORE calling authService.signOut', () async {
      final events = <String>[];
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('users').doc('uid_signout').set({
        'uid': 'uid_signout',
        'email': 'out@example.com',
      });
      final docId = PushNotificationService.tokenDocId('tok_out');
      await firestore
          .collection('users')
          .doc('uid_signout')
          .collection('fcm_tokens')
          .doc(docId)
          .set({
        'token': 'tok_out',
        'platform': 'ios',
        'locale': 'en',
        'updatedAt': DateTime.now(),
      });

      final trackingService = _OrderTrackingPushService(
        events: events,
        firestore: firestore,
        getTokenOverride: () async => 'tok_out',
      );
      final mockAuth = _MockAuthService();
      when(() => mockAuth.signOut()).thenAnswer((_) async {
        events.add('auth_sign_out');
      });

      final mockUser = _MockUser();
      when(() => mockUser.uid).thenReturn('uid_signout');

      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuth),
          authStateChangesProvider.overrideWithValue(AsyncData(mockUser)),
          pushNotificationServiceProvider.overrideWithValue(trackingService),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).signOut();

      expect(events, equals(['unregister_token:uid_signout', 'auth_sign_out']));
      final tokenAfterSignOut = await firestore
          .collection('users')
          .doc('uid_signout')
          .collection('fcm_tokens')
          .doc(docId)
          .get();
      expect(tokenAfterSignOut.exists, isFalse);
    });
  });

  group('SettingsController & NotificationSettingsScreen', () {
    test('hydrates notificationPrefs from UserProfile and syncs toggles back to Firestore', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('users').doc('uid_prefs').set({
        'uid': 'uid_prefs',
        'email': 'prefs@example.com',
      });

      final service = PushNotificationService(
        firestore: firestore,
        checkPermissionOverride: () async => PushPermissionState.authorized,
        getInitialMessageOverride: () async => null,
      );
      addTearDown(service.dispose);

      final controller = SettingsController(
        firestore: firestore,
        pushNotificationService: service,
      );
      addTearDown(controller.dispose);

      const profile = UserProfile(
        uid: 'uid_prefs',
        email: 'prefs@example.com',
        notificationPrefs: {
          'itemAdded': false,
          'itemDeleted': true,
          'itemEdited': false,
          'itemStatusChanged': true,
          'userJoined': false,
        },
        preferredLocale: 'ru',
      );

      controller.syncNotificationPrefsFromProfile(profile, localeCode: 'ru');
      expect(controller.notifyItemAdded, isFalse);
      expect(controller.notifyItemDeleted, isTrue);
      expect(controller.notifyItemEdited, isFalse);
      expect(controller.notifyItemStatusChanged, isTrue);
      expect(controller.notifyUserJoinedFamily, isFalse);

      controller.setNotifyItemAdded(true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final userSnap = await firestore.collection('users').doc('uid_prefs').get();
      expect(userSnap.data()?['notificationPrefs'], equals({
        'itemAdded': true,
        'itemDeleted': true,
        'itemEdited': false,
        'itemStatusChanged': true,
        'userJoined': false,
      }));
    });

    testWidgets(
      'NotificationSettingsScreen displays notDetermined and denied banners cleanly at 320px and 2.0x text scale',
      (tester) async {
        var permissionState = PushPermissionState.notDetermined;
        var openedAppSettings = false;
        AppSettingsLauncher.testOpenHandler = () async {
          openedAppSettings = true;
          return true;
        };

        final service = PushNotificationService(
          checkPermissionOverride: () async => permissionState,
          requestPermissionOverride: () async {
            permissionState = PushPermissionState.authorized;
            return permissionState;
          },
          getInitialMessageOverride: () async => null,
        );
        addTearDown(service.dispose);

        final controller = SettingsController(pushNotificationService: service);
        addTearDown(controller.dispose);

        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: NotificationSettingsScreen(controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Push notifications are off'), findsOneWidget);
        expect(find.text('Enable'), findsOneWidget);

        // Tapping Enable authorizes permission and hides the banner.
        await tester.ensureVisible(find.text('Enable'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Enable'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Push notifications are off'), findsNothing);

        // Switching permission state to denied shows Open Settings action.
        permissionState = PushPermissionState.denied;
        await controller.refreshPushPermissionStatus();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Open Settings'), findsOneWidget);

        await tester.ensureVisible(find.text('Open Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open Settings'));
        await tester.pump();
        expect(openedAppSettings, isTrue);
      },
    );
  });
}

class _OrderTrackingPushService extends PushNotificationService {
  _OrderTrackingPushService({
    required this.events,
    super.firestore,
    super.getTokenOverride,
  });

  final List<String> events;

  @override
  Future<void> unregisterCurrentToken({String? userId}) async {
    events.add('unregister_token:$userId');
    await super.unregisterCurrentToken(userId: userId);
  }
}
