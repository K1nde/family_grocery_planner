import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/core/notifications/push_notification_service.dart';
import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/services/open_food_facts_service.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/auth/verify_email_code_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/tag_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/providers/shopping_list_providers.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/group_header_delegate.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _EmptyStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const <String>[];
}

class _EmptyRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}

class _StubTagsNotifier extends CustomTagsNotifier {
  final List<ItemTag> initial;
  _StubTagsNotifier([this.initial = const <ItemTag>[]]);

  @override
  List<ItemTag> build() => initial;

  @override
  Future<bool> addTag(String name, int colorValue) async {
    state = [
      ...state,
      ItemTag(id: 'new_${name.length}', name: name, colorValue: colorValue),
    ];
    return true;
  }
}

class _StubSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatus build() => SyncStatus.synced;
}

class _IdleAuthController extends AuthController {
  @override
  AsyncValue<void> build() => const AsyncData(null);
}

Widget _wrapTestApp(
  Widget child, {
  Locale locale = const Locale('en'),
  MediaQueryData? mediaQuery,
  List<dynamic> overrides = const [],
}) {
  Widget app = MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    home: child,
  );
  if (mediaQuery != null) {
    app = MediaQuery(data: mediaQuery, child: app);
  }
  return ProviderScope(
    key: UniqueKey(),
    overrides: [...overrides],
    child: app,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Block 6 Audit Fixes', () {
    test(
      'Fix #19: OpenFoodFacts sends ?fields=, external barcode variants cap at 2, and resource-exhausted is not retried',
      () async {
        Uri? capturedUrl;
        final offClient = MockClient((request) async {
          capturedUrl = request.url;
          return http.Response(
            jsonEncode({
              'status': 1,
              'product': {'product_name': 'Sparkling Water'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        final offService = OpenFoodFactsService(
          client: offClient,
          sleep: (_) async {},
        );
        final res = await offService.lookup('012345678905', expandVariants: false);
        expect(res, isNotNull);
        expect(capturedUrl?.queryParameters['fields'], OpenFoodFactsService.fieldsQuery);

        // External variant cap
        final variants12 = BarcodeCatalogService.selectExternalBarcodeVariants(
          '123456789012',
          ['123456789012', '0123456789012', '1234567890123', '999'],
        );
        expect(variants12.length, 2);
        expect(variants12, ['123456789012', '0123456789012']);

        final variantsNoToggle = BarcodeCatalogService.selectExternalBarcodeVariants(
          '4600123456789',
          ['4600123456789', '004600123456789', '4600123456789'],
        );
        expect(variantsNoToggle, ['4600123456789']);

        // resource-exhausted must NOT be retried; unavailable MUST be retried
        var resourceExhaustedCalls = 0;
        final rateLimited = await lookupBarcodeViaCloud(
          provider: 'walmart',
          barcode: '123456789012',
          fallbackStore: StoreType.walmart,
          defaultSource: 'Walmart',
          shouldTryCloud: true,
          sleep: (_) async {},
          cloudCaller: (_, _) async {
            resourceExhaustedCalls++;
            throw FirebaseFunctionsException(
              code: 'resource-exhausted',
              message: 'rate limit',
            );
          },
        );
        expect(rateLimited, isNull);
        expect(resourceExhaustedCalls, 1);

        var unavailableCalls = 0;
        final transient = await lookupBarcodeViaCloud(
          provider: 'walmart',
          barcode: '123456789012',
          fallbackStore: StoreType.walmart,
          defaultSource: 'Walmart',
          shouldTryCloud: true,
          sleep: (_) async {},
          cloudCaller: (_, _) async {
            unavailableCalls++;
            throw FirebaseFunctionsException(
              code: 'unavailable',
              message: 'temporary',
            );
          },
        );
        expect(transient, isNull);
        expect(unavailableCalls, 2);
      },
    );

    testWidgets(
      'Fix #31: SmartActionDock exposes voice & scanner icons at 320dp/2.0x and Push defers prompt until family exists',
      (tester) async {
        var voiceTapped = 0;
        var scanTapped = 0;
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          _wrapTestApp(
            Scaffold(
              body: Stack(
                children: [
                  const SizedBox.expand(),
                  SmartActionDock(
                    controller: controller,
                    focusNode: focusNode,
                    hasInlineText: false,
                    isInlineAddFocused: false,
                    quickQuantity: 1,
                    quickStoreName: null,
                    quickTag: null,
                    onQuantityChanged: (_) {},
                    onStoreChanged: (_) {},
                    onTagChanged: (_) {},
                    onQuickAdd: (_) {},
                    onOpenFullForm: () {},
                    onOpenVoice: () => voiceTapped++,
                    onOpenScanner: () => scanTapped++,
                  ),
                ],
              ),
            ),
            mediaQuery: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(2.0),
            ),
            overrides: [
              customStoresProvider.overrideWith(_EmptyStoresNotifier.new),
              customTagsProvider.overrideWith(_StubTagsNotifier.new),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
        expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);

        await tester.tap(find.byIcon(Icons.mic_none_rounded));
        await tester.pump();
        expect(voiceTapped, 1);

        await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
        await tester.pump();
        expect(scanTapped, 1);

        // Push prompt deferred when allowPermissionPrompt is false
        var promptCount = 0;
        final pushService = PushNotificationService(
          firestore: FakeFirebaseFirestore(),
          checkPermissionOverride: () async => PushPermissionState.notDetermined,
          requestPermissionOverride: () async {
            promptCount++;
            return PushPermissionState.authorized;
          },
          getTokenOverride: () async => 'tok_1',
          getInitialMessageOverride: () async => null,
        );
        addTearDown(pushService.dispose);

        await pushService.initializeForUser(
          userId: 'u_push',
          localeCode: 'en',
          allowPermissionPrompt: false,
        );
        expect(promptCount, 0);

        await pushService.initializeForUser(
          userId: 'u_push',
          localeCode: 'en',
          allowPermissionPrompt: true,
        );
        expect(promptCount, 1);
      },
    );

    testWidgets(
      'Fix #40: Clear Purchased dialog, Reset Filters CTA, Archive Banner, and persisted GroupingMode work cleanly',
      (tester) async {
        final now = DateTime(2026, 6, 3);
        final archivedList = ShoppingList(
          id: 'list_arch',
          familyId: 'fam_1',
          name: 'Weekend',
          createdBy: 'u1',
          isDone: true,
          isArchived: true,
          createdAt: now,
          updatedAt: now,
        );
        final items = [
          ShoppingItem(
            id: 'a1',
            listId: 'list_arch',
            familyId: 'fam_1',
            name: 'Milk',
            storeKey: 'walmart',
            isDone: false,
            estimatedPrice: 3.0,
            addedBy: 'Sam',
            updatedAt: now,
          ),
          ShoppingItem(
            id: 'p1',
            listId: 'list_arch',
            familyId: 'fam_1',
            name: 'Coffee',
            storeKey: 'walmart',
            isDone: true,
            estimatedPrice: 5.0,
            addedBy: 'Sam',
            updatedAt: now,
          ),
        ];

        final container = ProviderContainer(
          overrides: [
            familySyncEnabledProvider.overrideWithValue(false),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            currentFamilyProvider.overrideWith((ref) => Stream.value(null)),
            familyMembersStreamProvider
                .overrideWith((ref) => Stream.value(const [])),
            shoppingListsStreamProvider
                .overrideWith((ref, _) => Stream.value([archivedList])),
            itemsByListStreamProvider
                .overrideWith((ref, _) => Stream.value(items)),
            familyRecentItemsStreamProvider
                .overrideWith((ref, _) => Stream.value(items)),
            customStoresProvider.overrideWith(_EmptyStoresNotifier.new),
            storeRenamesProvider.overrideWith(_EmptyRenamesNotifier.new),
            customTagsProvider.overrideWith(_StubTagsNotifier.new),
            syncStatusProvider.overrideWith(_StubSyncStatusNotifier.new),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: SingleShoppingListScreen(shoppingList: archivedList),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Archive banner & Clear button visible
        expect(find.text('This list is archived'), findsOneWidget);
        expect(find.text('Restore'), findsOneWidget);
        expect(find.text('Clear'), findsOneWidget);

        // Open Clear Purchased confirmation dialog
        await tester.ensureVisible(find.text('Clear'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();
        expect(find.text('Clear purchased items?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        // Apply filter with no matching store -> Reset filters CTA appears & resets
        const key = (familyId: 'fam_1', listId: 'list_arch');
        container
            .read(shoppingListViewFilterProvider(key).notifier)
            .setSelectedStores(const {'costco'});
        await tester.pumpAndSettle();
        expect(find.text('Reset filters'), findsOneWidget);

        await tester.tap(find.text('Reset filters'));
        await tester.pumpAndSettle();
        expect(find.text('Coffee'), findsOneWidget);

        // GroupingMode persists across autoDispose of shoppingListViewFilterProvider
        container
            .read(shoppingListViewFilterProvider(key).notifier)
            .setGrouping(GroupingMode.store);
        expect(
          container.read(shoppingListGroupingPrefsProvider)[key],
          GroupingMode.store,
        );
        container.invalidate(shoppingListViewFilterProvider(key));
        expect(
          container.read(shoppingListViewFilterProvider(key)).grouping,
          GroupingMode.store,
        );
      },
    );

    testWidgets(
      'Fix #41: SettingsScreen ErrorState, TagFormScreen 20-char limit, and VerifyEmailCodeScreen barrierDismissible=false',
      (tester) async {
        // 1. SettingsScreen renders ErrorState + Retry when authStateProvider errors
        await tester.pumpWidget(
          _wrapTestApp(
            const SettingsScreen(isTab: false),
            overrides: [
              authStateProvider.overrideWith(
                (ref) => Stream<UserProfile?>.error(Exception('settings down')),
              ),
              currentFamilyProvider
                  .overrideWith((ref) => Stream<Family?>.value(null)),
              familyMembersStreamProvider
                  .overrideWith((ref) => Stream.value(const [])),
              customStoresProvider.overrideWith(_EmptyStoresNotifier.new),
              customTagsProvider.overrideWith(_StubTagsNotifier.new),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Something went wrong'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        // 2. TagFormScreen accepts 10-char tag name (e.g. "Vegetables")
        final tagsNotifier = _StubTagsNotifier();
        await tester.pumpWidget(
          _wrapTestApp(
            const TagFormScreen(),
            overrides: [
              customTagsProvider.overrideWith(() => tagsNotifier),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, 'Vegetables');
        await tester.pump();
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Maximum 20 characters'), findsNothing);

        // 3. VerifyEmailCodeScreen is non-barrier-dismissible
        await tester.pumpWidget(
          _wrapTestApp(
            Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => VerifyEmailCodeScreen.show(
                    ctx,
                    initialEmail: 'alex@example.com',
                  ),
                  child: const Text('OpenOTP'),
                ),
              ),
            ),
            overrides: [
              authControllerProvider.overrideWith(_IdleAuthController.new),
            ],
          ),
        );
        await tester.tap(find.text('OpenOTP'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(VerifyEmailCodeScreen), findsOneWidget);

        // Tapping outside barrier must NOT dismiss VerifyEmailCodeScreen
        await tester.tapAt(const Offset(5, 5));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(VerifyEmailCodeScreen), findsOneWidget);
      },
    );
  });
}
