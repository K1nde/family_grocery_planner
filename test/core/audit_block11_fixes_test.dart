import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/core/errors/crash_reporter.dart';
import 'package:family_grocery_planner/core/errors/global_error_handler.dart';
import 'package:family_grocery_planner/core/utils/app_version_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_members_helper.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_section_cards.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Audit №14 — Global error handlers & Crashlytics reporters', () {
    test('installGlobalErrorHandlers delegates Flutter errors exclusively to onReportFlutterError when provided', () {
      final prevFlutterError = FlutterError.onError;
      final prevPlatformError = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = prevFlutterError;
        PlatformDispatcher.instance.onError = prevPlatformError;
      });

      var flutterReporterCalls = 0;
      var genericReporterCalls = 0;

      installGlobalErrorHandlers(
        onFlutterError: (_) {},
        onReportFlutterError: (_) => flutterReporterCalls++,
        onReportError: (_, _, {required bool fatal, String? reason}) {
          genericReporterCalls++;
        },
      );

      FlutterError.onError!(
        FlutterErrorDetails(
          exception: StateError('widget boom'),
          stack: StackTrace.current,
        ),
      );

      expect(flutterReporterCalls, 1);
      expect(genericReporterCalls, 0);
    });

    test('installGlobalErrorHandlers falls back to onReportError when onReportFlutterError is null and forwards async errors as fatal', () {
      final prevFlutterError = FlutterError.onError;
      final prevPlatformError = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = prevFlutterError;
        PlatformDispatcher.instance.onError = prevPlatformError;
      });

      final reported = <({Object error, bool fatal, String? reason})>[];

      installGlobalErrorHandlers(
        onFlutterError: (_) {},
        onReportError: (error, stack, {required bool fatal, String? reason}) {
          reported.add((error: error, fatal: fatal, reason: reason));
        },
      );

      FlutterError.onError!(
        FlutterErrorDetails(
          exception: StateError('flutter fallback'),
          stack: StackTrace.current,
        ),
      );

      final handled = PlatformDispatcher.instance.onError!(
        ArgumentError('async boom'),
        StackTrace.current,
      );

      expect(handled, isTrue);
      expect(reported, hasLength(2));
      expect(reported[0].fatal, isTrue);
      expect(reported[0].reason, isNull);
      expect(reported[1].fatal, isTrue);
      expect(reported[1].reason, 'PlatformDispatcher.onError');
    });

    test('configureCrashlytics respects availability and swallows errors', () async {
      bool? capturedEnabled;
      await configureCrashlytics(
        enabled: true,
        isAvailable: () => false,
        setCollectionEnabled: (value) async => capturedEnabled = value,
      );
      expect(capturedEnabled, isNull);

      await configureCrashlytics(
        enabled: true,
        isAvailable: () => true,
        setCollectionEnabled: (value) async => capturedEnabled = value,
      );
      expect(capturedEnabled, isTrue);

      await configureCrashlytics(
        enabled: false,
        isAvailable: () => true,
        setCollectionEnabled: (_) async => throw StateError('plugin error'),
      );
    });

    test('createCrashlytics reporters guard availability and swallow failures', () async {
      FlutterErrorDetails? recordedDetails;
      Object? recordedAsyncError;
      bool? recordedFatal;

      final disabledFlutterReporter = createCrashlyticsFlutterErrorReporter(
        isAvailable: () => false,
        recordFlutterFatalError: (d) async => recordedDetails = d,
      );
      final details = FlutterErrorDetails(exception: StateError('ignored'));
      disabledFlutterReporter(details);
      expect(recordedDetails, isNull);

      final enabledFlutterReporter = createCrashlyticsFlutterErrorReporter(
        isAvailable: () => true,
        recordFlutterFatalError: (d) async => recordedDetails = d,
      );
      enabledFlutterReporter(details);
      expect(recordedDetails, same(details));

      final throwingFlutterReporter = createCrashlyticsFlutterErrorReporter(
        isAvailable: () => true,
        recordFlutterFatalError: (_) async => throw Exception('upload failed'),
      );
      expect(() => throwingFlutterReporter(details), returnsNormally);

      final disabledAsyncReporter = createCrashlyticsErrorReporter(
        isAvailable: () => false,
        recordError: (err, stack, {required bool fatal, String? reason}) async {
          recordedAsyncError = err;
        },
      );
      disabledAsyncReporter(StateError('x'), null, fatal: true);
      expect(recordedAsyncError, isNull);

      final enabledAsyncReporter = createCrashlyticsErrorReporter(
        isAvailable: () => true,
        recordError: (err, stack, {required bool fatal, String? reason}) async {
          recordedAsyncError = err;
          recordedFatal = fatal;
        },
      );
      final err = StateError('async');
      enabledAsyncReporter(err, StackTrace.empty, fatal: true, reason: 'r');
      expect(recordedAsyncError, same(err));
      expect(recordedFatal, isTrue);

      final throwingAsyncReporter = createCrashlyticsErrorReporter(
        isAvailable: () => true,
        recordError: (_, _, {required bool fatal, String? reason}) async =>
            throw Exception('network error'),
      );
      expect(
        () => throwingAsyncReporter(err, null, fatal: false),
        returnsNormally,
      );
    });
  });

  group('Audit №46 — Dynamic app version & modular decomposition', () {
    const channel = MethodChannel('test.sambag.app/settings_version');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
    });

    test('loadAppVersion reads version from native MethodChannel', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getAppVersion');
        return ' 2.7.3 ';
      });

      final version = await loadAppVersion(channel: channel);
      expect(version, '2.7.3');
    });

    test('loadAppVersion falls back when native returns empty or throws', () async {
      messenger.setMockMethodCallHandler(channel, (_) async => '   ');
      expect(await loadAppVersion(channel: channel), kFallbackAppVersion);

      messenger.setMockMethodCallHandler(channel, (_) async {
        throw MissingPluginException('not implemented');
      });
      expect(await loadAppVersion(channel: channel), kFallbackAppVersion);
    });

    testWidgets('SettingsSupportCard renders version provided by appVersionProvider', (tester) async {
      SharedPreferences.setMockInitialValues(const <String, Object>{});
      final controller = SettingsController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appVersionProvider.overrideWith((ref) async => '2.4.1'),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: SingleChildScrollView(
                child: SettingsSupportCard(controller: controller),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('2.4.1'), findsOneWidget);
      expect(find.textContaining('1.0.0'), findsNothing);
    });

    test('sortFamilyMembers & SettingsController.buildSortedMembersList support typed UserProfile and ordering', () async {
      SharedPreferences.setMockInitialValues(const <String, Object>{});
      final controller = SettingsController();
      addTearDown(controller.dispose);

      const family = Family(
        id: 'fam-1',
        name: 'Home',
        ownerId: 'owner-1',
        inviteCode: 'ABC123',
        memberIds: ['owner-1', 'mem-2', 'mem-3'],
      );
      const profile = UserProfile(
        uid: 'mem-2',
        email: 'mem2@example.com',
        displayName: 'Alex',
        photoUrl: 'https://example.com/p.png',
      );

      final direct = sortFamilyMembers(
        rawMembers: const [
          {
            'uid': 'mem-3',
            'email': 'm3@example.com',
            'displayName': 'Sam',
            'avatarIndex': 1,
          },
          {
            'uid': 'owner-1',
            'email': 'o@example.com',
            'displayName': 'Owner',
            'avatarIndex': 2,
          },
        ],
        family: family,
        currentUserProfile: profile,
        currentAvatarIndex: 4,
      );

      expect(direct.map((m) => m['uid']).toList(), ['owner-1', 'mem-2', 'mem-3']);
      expect(direct[1]['avatarIndex'], 4);
      expect(direct[1]['photoUrl'], 'https://example.com/p.png');

      final viaController = controller.buildSortedMembersList(
        rawMembers: const [],
        family: family,
        currentUserProfile: profile,
        currentAvatarIndex: 5,
      );
      expect(viaController.map((m) => m['uid']).toList(), ['owner-1', 'mem-2', 'mem-3']);
      expect(viaController[1]['avatarIndex'], 5);
    });

    test('split modules preserve public exports for ItemFormController and SingleShoppingListScreen', () {
      const imageState = ItemFormImageState(imageUrl: 'u', isUploading: true);
      expect(ItemInputMode.values, contains(ItemInputMode.voice));
      expect(imageState.isUploading, isTrue);

      const routeWidget = ShoppingListDetailRouteScreen(listId: 'list-1');
      expect(routeWidget.listId, 'list-1');
    });
  });
}
