import 'dart:async';
import 'dart:io';

import 'package:animated_list_plus/animated_list_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/core/localization/locale_provider.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/core/providers/shared_preferences_provider.dart';
import 'package:family_grocery_planner/core/theme/theme_mode_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/pending_invite_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/welcome_seen_provider.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/items/utils/product_icon_resolver.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_settings_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/illustrations/mascot_illustration.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_family_card.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_profile_card.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/notion_filter_popover.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _EmptyStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const <String>[];
}

class _EmptyRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}

class _EmptyTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const <ItemTag>[];
}

class _StubSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatus build() => SyncStatus.synced;
}

class _MockSpeechToText extends Mock implements SpeechToText {}

class _CountBuildsWidget extends StatelessWidget {
  const _CountBuildsWidget({
    required this.onBuild,
    required this.label,
  });

  final VoidCallback onBuild;
  final String label;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(label),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProductIconResolver.clearCache();
  });

  group('Fix #33: Swipeable* ValueNotifier + lazy AnimationController', () {
    testWidgets(
      'SwipeableSettingsTile allocates AnimationController lazily and never rebuilds child during drag frames',
      (tester) async {
        var childBuilds = 0;
        var deletedCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: SwipeableSettingsTile(
                isFirst: true,
                isLast: true,
                onDelete: () => deletedCount++,
                child: _CountBuildsWidget(
                  label: 'Settings Row',
                  onBuild: () => childBuilds++,
                ),
              ),
            ),
          ),
        );

        final dynamic state = tester.state(find.byType(SwipeableSettingsTile));
        expect(state.hasAllocatedAnimationController, isFalse);
        expect(childBuilds, 1);

        // Перетаскивание влево не должно перестраивать дочерний виджет и
        // ещё не должно создавать AnimationController.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(SwipeableSettingsTile)),
        );
        await gesture.moveBy(const Offset(-40, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(-60, 0));
        await tester.pump();

        expect(childBuilds, 1);
        expect(state.hasAllocatedAnimationController, isFalse);

        // Отпускание запускает ленивую инициализацию AnimationController.
        await gesture.up();
        await tester.pump();
        expect(state.hasAllocatedAnimationController, isTrue);

        await tester.pumpAndSettle();
        expect(deletedCount, 1);
        expect(childBuilds, 1);
      },
    );

    testWidgets(
      'SwipeableShoppingItemTile & SwipeableShoppingListCard allocate controllers lazily on swipe only',
      (tester) async {
        final now = DateTime(2026, 5, 1);
        final item = ShoppingItem(
          id: 'item_1',
          listId: 'list_1',
          familyId: 'fam_1',
          name: 'Milk',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'Alex',
          updatedAt: now,
        );
        final list = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Weekly',
          createdBy: 'u1',
          createdAt: now,
          updatedAt: now,
        );

        var toggledItem = 0;
        var toggledList = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              customStoresProvider.overrideWith(_EmptyStoresNotifier.new),
              storeRenamesProvider.overrideWith(_EmptyRenamesNotifier.new),
              customTagsProvider.overrideWith(_EmptyTagsNotifier.new),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: Scaffold(
                body: Column(
                  children: [
                    SwipeableShoppingItemTile(
                      item: item,
                      isFirst: true,
                      isLast: true,
                      metadataAlreadySynced: true,
                      onToggle: () => toggledItem++,
                      onDelete: () {},
                      onTap: () {},
                    ),
                    const SizedBox(height: 12),
                    SwipeableShoppingListCard(
                      list: list,
                      totalItems: 1,
                      authorAvatarIndices: const [0],
                      isDone: false,
                      onToggle: () => toggledList++,
                      onDelete: () {},
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final dynamic itemState = tester.state(
          find.byType(SwipeableShoppingItemTile),
        );
        final dynamic cardState = tester.state(
          find.byType(SwipeableShoppingListCard),
        );
        expect(itemState.hasAllocatedAnimationController, isFalse);
        expect(cardState.hasAllocatedAnimationController, isFalse);

        await tester.drag(
          find.byType(SwipeableShoppingItemTile),
          const Offset(110, 0),
        );
        await tester.pumpAndSettle();
        expect(itemState.hasAllocatedAnimationController, isTrue);
        expect(cardState.hasAllocatedAnimationController, isFalse);
        expect(toggledItem, 1);

        await tester.drag(
          find.byType(SwipeableShoppingListCard),
          const Offset(110, 0),
        );
        await tester.pumpAndSettle();
        expect(cardState.hasAllocatedAnimationController, isTrue);
        expect(toggledList, 1);
      },
    );
  });

  group('Fix #34: Narrowed watches & cached filter/statistics lookups', () {
    testWidgets(
      'ShoppingListDetailRouteScreen ignores edits to unrelated lists and summary counter updates',
      (tester) async {
        final now = DateTime(2026, 5, 1);
        final list1 = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Groceries',
          createdBy: 'u1',
          totalItems: 2,
          createdAt: now,
          updatedAt: now,
        );
        final list2 = ShoppingList(
          id: 'list_2',
          familyId: 'fam_1',
          name: 'Party',
          createdBy: 'u1',
          createdAt: now,
          updatedAt: now,
        );

        final listsController = StreamController<List<ShoppingList>>.broadcast();
        addTearDown(listsController.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              shoppingListsStreamProvider('fam_1').overrideWith(
                (ref) => listsController.stream,
              ),
              itemsByListStreamProvider(
                (familyId: 'fam_1', listId: 'list_1'),
              ).overrideWithValue(const AsyncData(<ShoppingItem>[])),
              customStoresProvider.overrideWith(_EmptyStoresNotifier.new),
              storeRenamesProvider.overrideWith(_EmptyRenamesNotifier.new),
              customTagsProvider.overrideWith(_EmptyTagsNotifier.new),
              familyMembersStreamProvider.overrideWithValue(
                const AsyncData(<Map<String, dynamic>>[]),
              ),
              syncStatusProvider.overrideWith(_StubSyncStatusNotifier.new),
              authStateProvider.overrideWith(
                (ref) => Stream.value(
                  const UserProfile(
                    uid: 'u1',
                    email: 'u1@example.com',
                    familyId: 'fam_1',
                  ),
                ),
              ),
            ],
            child: const MaterialApp(
              themeMode: ThemeMode.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('en'),
              home: ShoppingListDetailRouteScreen(listId: 'list_1'),
            ),
          ),
        );

        listsController.add([list1, list2]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final screenBefore = tester.widget<SingleShoppingListScreen>(
          find.byType(SingleShoppingListScreen),
        );

        // Обновление другого списка и счётчика totalItems не передаёт новый ShoppingList.
        listsController.add([
          list1.copyWith(totalItems: 5),
          list2.copyWith(name: 'Party Updated'),
        ]);
        await tester.pump();

        final screenAfterUnrelated = tester.widget<SingleShoppingListScreen>(
          find.byType(SingleShoppingListScreen),
        );
        expect(identical(screenAfterUnrelated.shoppingList, screenBefore.shoppingList), isTrue);

        // Переименование текущего списка обновляет SingleShoppingListScreen.
        listsController.add([
          list1.copyWith(name: 'Groceries Renamed'),
          list2,
        ]);
        await tester.pump();

        final screenAfterRename = tester.widget<SingleShoppingListScreen>(
          find.byType(SingleShoppingListScreen),
        );
        expect(screenAfterRename.shoppingList.name, 'Groceries Renamed');
      },
    );

    testWidgets(
      'SettingsScreen does not rebuild Profile or Family cards when notification prefs change or family members update',
      (tester) async {
        final now = DateTime(2026, 5, 1);
        final family = Family(
          id: 'fam_1',
          name: 'Test Family',
          ownerId: 'u1',
          inviteCode: 'ABC123',
          memberIds: const ['u1'],
          createdAt: now,
          updatedAt: now,
        );
        const profile = UserProfile(
          uid: 'u1',
          email: 'u1@example.com',
          displayName: 'Alex',
          familyId: 'fam_1',
          avatarIndex: 2,
        );
        final membersController =
            StreamController<List<Map<String, dynamic>>>.broadcast();
        addTearDown(membersController.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => Stream.value(profile)),
              currentFamilyProvider.overrideWithValue(AsyncData(family)),
              familyMembersStreamProvider.overrideWith(
                (ref) => membersController.stream,
              ),
              customStoresProvider.overrideWith(_EmptyStoresNotifier.new),
              customTagsProvider.overrideWith(_EmptyTagsNotifier.new),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: const SettingsScreen(isTab: false),
            ),
          ),
        );
        membersController.add(const []);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final profileCardBefore = tester.widget<SettingsProfileCard>(
          find.byType(SettingsProfileCard),
        );
        final familyCardBefore = tester.widget<SettingsFamilyCard>(
          find.byType(SettingsFamilyCard),
        );

        // Переключение настройки уведомлений не должно перестраивать ни Profile, ни Family карточку.
        profileCardBefore.controller.setNotifyItemAdded(false);
        await tester.pump();

        expect(
          identical(
            profileCardBefore,
            tester.widget<SettingsProfileCard>(find.byType(SettingsProfileCard)),
          ),
          isTrue,
        );
        expect(
          identical(
            familyCardBefore,
            tester.widget<SettingsFamilyCard>(find.byType(SettingsFamilyCard)),
          ),
          isTrue,
        );

        // Обновление списка участников перестраивает только SettingsFamilyCard, не трогая SettingsProfileCard.
        membersController.add(const [
          {
            'uid': 'u2',
            'email': 'u2@example.com',
            'displayName': 'Sam',
            'avatarIndex': 1,
          },
        ]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final familyCardAfter = tester.widget<SettingsFamilyCard>(
          find.byType(SettingsFamilyCard),
        );
        expect(
          identical(
            profileCardBefore,
            tester.widget<SettingsProfileCard>(find.byType(SettingsProfileCard)),
          ),
          isTrue,
        );
        expect(identical(familyCardBefore, familyCardAfter), isFalse);
        expect(
          familyCardAfter.membersList.any((m) => m['uid'] == 'u2'),
          isTrue,
        );
      },
    );

    test('computeStatisticsSummary aggregates store breakdowns accurately with local storeCache', () {
      final now = DateTime(2026, 5, 10, 12);
      final items = List.generate(
        20,
        (i) => ShoppingItem(
          id: 'item_$i',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Product $i',
          quantity: 1,
          storeKey: i.isEven ? 'walmart_old' : 'kroger',
          estimatedPrice: 10.0,
          isDone: true,
          addedBy: 'Alex',
          updatedAt: now,
        ),
      );

      final summary = computeStatisticsSummary(
        allItems: const <ShoppingItem>[],
        transactions: items,
        period: StatsPeriod.allTime,
        selectedListId: null,
        allStores: const <AppStore>[
          AppStore(id: 'walmart', name: 'Walmart', iconName: 'store'),
          AppStore(id: 'kroger', name: 'Kroger', iconName: 'store'),
        ],
        storeRenames: const {'walmart_old': 'Walmart'},
        allTags: const <ItemTag>[],
        now: now,
      );

      expect(summary.totalSpent, 200.0);
      expect(summary.storeBreakdowns, hasLength(2));
      expect(
        summary.storeBreakdowns.firstWhere((e) => e.id == 'walmart').amount,
        100.0,
      );
      expect(
        summary.storeBreakdowns.firstWhere((e) => e.id == 'kroger').count,
        10,
      );
    });

    testWidgets(
      'NotionFilterPopover precomputes options and toggles store filters cleanly',
      (tester) async {
        final now = DateTime(2026, 5, 1);
        final items = [
          ShoppingItem(
            id: 'i1',
            listId: 'l1',
            familyId: 'fam_1',
            name: 'Bread',
            quantity: 1,
            storeKey: 'Walmart',
            addedBy: 'Alex',
            updatedAt: now,
          ),
          ShoppingItem(
            id: 'i2',
            listId: 'l1',
            familyId: 'fam_1',
            name: 'Cheese',
            quantity: 1,
            storeKey: 'Kroger',
            addedBy: 'Sam',
            updatedAt: now,
          ),
        ];

        Set<String>? selectedStores;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              allStoresProvider.overrideWithValue(const [
                AppStore(id: 'walmart', name: 'Walmart', iconName: 'store'),
                AppStore(id: 'kroger', name: 'Kroger', iconName: 'store'),
              ]),
              storeRenamesProvider.overrideWith(_EmptyRenamesNotifier.new),
              customTagsProvider.overrideWith(_EmptyTagsNotifier.new),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: Scaffold(
                body: NotionFilterPopover(
                  items: items,
                  allStores: const [
                    AppStore(id: 'walmart', name: 'Walmart', iconName: 'store'),
                    AppStore(id: 'kroger', name: 'Kroger', iconName: 'store'),
                  ],
                  selectedStores: null,
                  selectedTags: null,
                  selectedAuthors: null,
                  maxHeight: 400,
                  onStoresChanged: (s) => selectedStores = s,
                  onTagsChanged: (_) {},
                  onAuthorsChanged: (_) {},
                  onResetAll: () {},
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Walmart'));
        await tester.pump();
        expect(selectedStores, {'walmart'});
      },
    );
  });

  group('Fix #35: Synchronous preloaded SharedPreferences & WebP/font assets cleanup', () {
    test('preloaded sharedPreferencesProvider resolves startup settings synchronously', () async {
      SharedPreferences.setMockInitialValues({
        themeModePrefKey: 'dark',
        'app_selected_locale': 'ru',
        currencyPrefKey: 'EUR',
        kWelcomeSeenPrefKey: true,
        'pending_invite_code': 'fam999',
      });
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          familyCurrencyFamilyProvider.overrideWithValue(null),
          familyCurrencyRepositoryProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.dark);
      expect(container.read(localeProvider), const Locale('ru'));
      expect(container.read(currencyProvider), AppCurrency.eur);
      expect(container.read(welcomeSeenProvider), isTrue);
      expect(container.read(pendingInviteCodeProvider), 'FAM999');
    });

    test('all 26 mascot assets are .webp on disk and removed unused fonts/.DS_Store are gone', () {
      expect(MascotAssets.all, hasLength(13));
      for (final light in MascotAssets.all) {
        expect(light, endsWith('.webp'));
        expect(File(light).existsSync(), isTrue, reason: 'Missing $light');
        final dark = MascotAssets.darkAssetFor(light);
        expect(dark, endsWith('_dark.webp'));
        expect(File(dark!).existsSync(), isTrue, reason: 'Missing $dark');
      }
      expect(File('assets/fonts/Inter-ExtraBold.ttf').existsSync(), isFalse);
      expect(File('assets/.DS_Store').existsSync(), isFalse);
      expect(File('lib/assets/.DS_Store').existsSync(), isFalse);
    });
  });

  group('Fix #44: SyncStatus pause, CelebrationMascot RepaintBoundary, LRU, voice throttle, large list sliver', () {
    test('SyncStatusNotifier cancels recovery timer in background and resumes in foreground', () async {
      final container = ProviderContainer(
        overrides: [
          syncStatusTestTimerEnabledProvider.overrideWithValue(true),
          syncReachabilityProbeProvider.overrideWithValue(() async => false),
          firestoreSyncMetaStreamProvider.overrideWith(
            (ref) => Stream.value(const FirestoreSyncMeta()),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.read(syncStatusProvider);
      final notifier = container.read(syncStatusProvider.notifier);

      notifier.debugHandleMetaChanged(const FirestoreSyncMeta(isFromCache: true));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(container.read(syncStatusProvider), SyncStatus.offline);
      expect(notifier.isRecoveryTimerActive, isTrue);

      notifier.handleAppLifecycleState(AppLifecycleState.paused);
      expect(notifier.isAppInForeground, isFalse);
      expect(notifier.isRecoveryTimerActive, isFalse);

      notifier.handleAppLifecycleState(AppLifecycleState.resumed);
      expect(notifier.isAppInForeground, isTrue);
      expect(notifier.isRecoveryTimerActive, isTrue);
    });

    testWidgets('CelebrationMascot wraps animation in RepaintBoundary', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Center(
              child: CelebrationMascot(
                assetPath: MascotAssets.allDone,
                height: 120,
                width: 120,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.descendant(
          of: find.byType(CelebrationMascot),
          matching: find.byType(RepaintBoundary),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    test('ProductIconResolver enforces LRU eviction at maxCacheSize', () {
      expect(ProductIconResolver.maxCacheSize, 500);
      for (var i = 0; i < 500; i++) {
        ProductIconResolver.resolve('custom_item_$i');
      }
      expect(ProductIconResolver.debugCacheLength, 500);

      // Обращение к custom_item_0 делает его самым свежим в LRU.
      ProductIconResolver.resolve('custom_item_0');

      // Добавление 501-го уникального товара вытесняет custom_item_1 (самый старый), но сохраняет custom_item_0.
      ProductIconResolver.resolve('custom_item_500');
      expect(ProductIconResolver.debugCacheLength, 500);
      expect(ProductIconResolver.debugContainsCachedKey('custom_item_0'), isTrue);
      expect(ProductIconResolver.debugContainsCachedKey('custom_item_1'), isFalse);
      expect(ProductIconResolver.debugContainsCachedKey('custom_item_500'), isTrue);
    });

    test('ItemFormController throttles rapid partial voice parses and flushes final partial', () async {
      final mockSpeech = _MockSpeechToText();
      when(() => mockSpeech.isListening).thenReturn(false);

      final controller = ItemFormController(speechToText: mockSpeech);
      addTearDown(controller.dispose);

      // Первый partial парсится сразу.
      controller.handleVoiceInput(
        'milk',
        triggerAi: false,
        throttleParse: true,
      );
      expect(controller.nameController.text.toLowerCase(), contains('milk'));

      // Следующий partial в пределах 120ms откладывается.
      controller.handleVoiceInput(
        'milk and bread',
        triggerAi: false,
        throttleParse: true,
      );
      expect(controller.parsedVoiceItems, isEmpty);

      // По истечении окна троттлинга актуальный partial парсится.
      await Future<void>.delayed(const Duration(milliseconds: 160));
      expect(controller.parsedVoiceItems, hasLength(2));
    });

    testWidgets(
      'SingleShoppingListScreen disables SliverImplicitlyAnimatedList when searching or >100 items',
      (tester) async {
        final now = DateTime(2026, 5, 1);
        final list = ShoppingList(
          id: 'l1',
          familyId: 'fam_1',
          name: 'Big List',
          createdBy: 'u1',
          createdAt: now,
          updatedAt: now,
        );
        final largeItems = List.generate(
          105,
          (i) => ShoppingItem(
            id: 'item_$i',
            listId: 'l1',
            familyId: 'fam_1',
            name: 'Item $i',
            quantity: 1,
            storeKey: '',
            addedBy: 'Alex',
            updatedAt: now,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              itemsByListStreamProvider(
                (familyId: 'fam_1', listId: 'l1'),
              ).overrideWithValue(AsyncData(largeItems)),
              customStoresProvider.overrideWith(_EmptyStoresNotifier.new),
              storeRenamesProvider.overrideWith(_EmptyRenamesNotifier.new),
              customTagsProvider.overrideWith(_EmptyTagsNotifier.new),
              familyMembersStreamProvider.overrideWithValue(
                const AsyncData(<Map<String, dynamic>>[]),
              ),
              syncStatusProvider.overrideWith(_StubSyncStatusNotifier.new),
              authStateProvider.overrideWithValue(
                const AsyncData(
                  UserProfile(
                    uid: 'u1',
                    email: 'u1@example.com',
                    familyId: 'fam_1',
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: SingleShoppingListScreen(shoppingList: list),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(SliverImplicitlyAnimatedList<ShoppingItem>), findsNothing);
        expect(find.byType(SliverList), findsWidgets);
      },
    );
  });
}
