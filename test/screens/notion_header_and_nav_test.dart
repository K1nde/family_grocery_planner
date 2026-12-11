import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/localization/locale_provider.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/item_suggestions_provider.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/items/utils/onboarding_starter_items.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/l10n/app_localizations_ru.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/app_top_bar.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/components/icons/rounded_list_icon.dart';
import 'package:family_grocery_planner/ui/components/popovers/notion_anchored_popover.dart';
import 'package:family_grocery_planner/ui/screens/settings/stores_settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/tags_settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/language_picker_sheet.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/notion_edit_list_dialog.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_sliver_app_bar.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';

class _TestCustomStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const ['Walmart'];
}

class _TestCustomTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [
        ItemTag(id: 'tag_1', name: 'Молочка', colorValue: 0xFF2196F3),
      ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('NotionSliverHeader & NotionSliverScrollUnderDivider', () {
    testWidgets(
      'left-aligns unpinned title, respects showBackButton, and scrolls completely away without a sticky strip',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomScrollView(
                slivers: [
                  const NotionSliverHeader(title: 'Списки покупок'),
                  SliverList.builder(
                    itemCount: 30,
                    itemBuilder: (context, index) => ListTile(
                      title: Text('Row $index'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sliverAppBar =
            tester.widget<SliverAppBar>(find.byType(SliverAppBar));
        expect(sliverAppBar.pinned, isFalse);
        expect(sliverAppBar.floating, isFalse);
        expect(sliverAppBar.snap, isFalse);
        expect(sliverAppBar.toolbarHeight, 54.0);
        expect(sliverAppBar.centerTitle, isFalse);
        expect(find.text('Списки покупок'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);
        expect(tester.getSize(find.byType(AppBar)).height, 54.0);

        await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
        await tester.pumpAndSettle();

        expect(find.text('Списки покупок'), findsNothing);
        expect(find.byType(AppBar), findsNothing);
      },
    );

    testWidgets('shows back button and invokes onBack when enabled',
        (tester) async {
      var backPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                NotionSliverHeader(
                  title: 'Профиль',
                  showBackButton: true,
                  onBack: () => backPressed = true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final backButton = find.byIcon(Icons.arrow_back_ios_new_rounded);
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(backPressed, isTrue);
    });
  });

  group('ShoppingListSliverAppBar reverse-scroll floating header', () {
    testWidgets('uses pinned=false, floating=true, snap=true and reappears on reverse scroll',
        (tester) async {
      final list = ShoppingList(
        id: 'list_1',
        familyId: 'fam_1',
        name: 'Продукты на неделю',
        createdBy: 'user_1',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: CustomScrollView(
                slivers: [
                  ShoppingListSliverAppBar(
                    shoppingList: list,
                    onNavigateBack: () {},
                  ),
                  SliverList.builder(
                    itemCount: 30,
                    itemBuilder: (context, index) => ListTile(
                      title: Text('Item $index'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sliverAppBar =
          tester.widget<SliverAppBar>(find.byType(SliverAppBar));
      expect(sliverAppBar.pinned, isFalse);
      expect(sliverAppBar.floating, isTrue);
      expect(sliverAppBar.snap, isTrue);
      expect(find.text('Продукты на неделю'), findsOneWidget);

      // Scroll down to hide the header
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(find.text('Продукты на неделю'), findsNothing);

      // Reverse scroll pulls the header right back into view
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 80));
      await tester.pumpAndSettle();
      expect(find.text('Продукты на неделю'), findsOneWidget);
    });

    testWidgets(
      'enforces ShoppingList.maxNameLength in ShoppingListSliverAppBar inline rename and NotionEditListDialog',
      (tester) async {
        expect(ShoppingList.maxNameLength, 24);
        const oversizedName = 'Абвгдежзийклмнопрстуфхцчшщъыьэюя123';
        expect(oversizedName.length, 35);

        final list = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Продукты',
          createdBy: 'user_1',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              home: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    ShoppingListSliverAppBar(
                      shoppingList: list,
                      onNavigateBack: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Продукты'));
        await tester.pumpAndSettle();

        final inlineFieldFinder = find.byType(TextField);
        expect(inlineFieldFinder, findsOneWidget);
        final inlineField = tester.widget<TextField>(inlineFieldFinder);
        expect(inlineField.maxLength, ShoppingList.maxNameLength);

        await tester.enterText(inlineFieldFinder, oversizedName);
        await tester.pump();
        expect(
          inlineField.controller!.text.length,
          ShoppingList.maxNameLength,
        );
        expect(
          inlineField.controller!.text,
          oversizedName.substring(0, ShoppingList.maxNameLength),
        );

        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: NotionEditListDialog(
              initialName: '',
              initialIcon: 'cart',
              isCreate: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final dialogFieldFinder = find.byType(TextField);
        expect(dialogFieldFinder, findsOneWidget);
        final dialogField = tester.widget<TextField>(dialogFieldFinder);
        expect(dialogField.maxLength, ShoppingList.maxNameLength);

        await tester.enterText(dialogFieldFinder, oversizedName);
        await tester.pump();
        expect(
          dialogField.controller!.text.length,
          ShoppingList.maxNameLength,
        );
        expect(
          dialogField.controller!.text,
          oversizedName.substring(0, ShoppingList.maxNameLength),
        );
      },
    );
  });

  group('ShoppingListScreen floating pill bottom bar', () {
    Widget buildTestShoppingListScreen({
      TextScaler textScaler = TextScaler.noScaling,
    }) {
      return ProviderScope(
        overrides: [
          currentFamilyIdProvider.overrideWithValue('fam_1'),
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const UserProfile(
                uid: 'user_1',
                email: 'sam@sambag.app',
                displayName: 'Сэм',
                familyId: 'fam_1',
              ),
            ),
          ),
          currentFamilyProvider.overrideWith(
            (ref) => Stream.value(
              const Family(
                id: 'fam_1',
                name: 'Семья',
                ownerId: 'user_1',
                inviteCode: 'ABC123',
                memberIds: ['user_1'],
              ),
            ),
          ),
          familyMembersStreamProvider.overrideWith(
            (ref) => Stream.value(const <Map<String, dynamic>>[]),
          ),
          shoppingListsStreamProvider.overrideWith(
            (ref, familyId) => Stream.value(const <ShoppingList>[]),
          ),
          familyAllItemsStreamProvider.overrideWith(
            (ref, familyId) => Stream.value(const <ShoppingItem>[]),
          ),
          familyPendingItemsStreamProvider.overrideWith(
            (ref, familyId) => Stream.value(const <ShoppingItem>[]),
          ),
          familyRecentItemsStreamProvider.overrideWith(
            (ref, familyId) => Stream.value(const <ShoppingItem>[]),
          ),
          firestoreSyncMetaStreamProvider.overrideWith(
            (ref) => Stream.value(const FirestoreSyncMeta()),
          ),
          customStoresProvider.overrideWith(_TestCustomStoresNotifier.new),
          customTagsProvider.overrideWith(_TestCustomTagsNotifier.new),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
          home: const ShoppingListScreen(),
        ),
      );
    }

    testWidgets(
      'renders translucent nav dock without BackdropFilter blur or overflow on compact 360x640 at 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestShoppingListScreen(textScaler: const TextScaler.linear(1.3)),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(
          find.ancestor(
            of: find.byType(AnimatedPositionedDirectional),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Container &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration! as BoxDecoration).gradient
                      is LinearGradient,
            ),
          ),
          findsOneWidget,
        );

        final navCapsuleFinder = find.byType(AnimatedPositionedDirectional);
        expect(navCapsuleFinder, findsOneWidget);
        expect(
          tester.widget<AnimatedPositionedDirectional>(navCapsuleFinder).start,
          0.0,
        );

        final element = tester.element(find.byType(ShoppingListScreen));
        final l10n = AppLocalizations.of(element);

        expect(
          find.descendant(
            of: find.byType(NotionSliverHeader),
            matching: find.text(l10n.shoppingListsTitle),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.tabList), findsOneWidget);
        expect(find.text(l10n.tabStats), findsOneWidget);
        expect(find.text(l10n.tabProfile), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'switches across Lists, Statistics, and Profile tabs and animates active capsule position',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestShoppingListScreen());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final navCapsuleFinder = find.byType(AnimatedPositionedDirectional);
        expect(navCapsuleFinder, findsOneWidget);
        expect(
          tester.widget<AnimatedPositionedDirectional>(navCapsuleFinder).start,
          0.0,
        );

        final element = tester.element(find.byType(ShoppingListScreen));
        final l10n = AppLocalizations.of(element);

        expect(
          find.descendant(
            of: find.byType(NotionSliverHeader),
            matching: find.text(l10n.shoppingListsTitle),
          ),
          findsOneWidget,
        );
        expect(
          tester.widget<RoundedListIcon>(find.byType(RoundedListIcon)).filled,
          isTrue,
        );

        // Switch to Tab 1 (Statistics)
        await tester.tap(find.text(l10n.tabStats).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final statsStart =
            tester.widget<AnimatedPositionedDirectional>(navCapsuleFinder).start;
        expect(statsStart, greaterThan(0.0));
        expect(
          find.descendant(
            of: find.byType(NotionSliverHeader),
            matching: find.text(l10n.tabStats),
          ),
          findsOneWidget,
        );
        expect(
          tester.widget<RoundedListIcon>(find.byType(RoundedListIcon)).filled,
          isFalse,
        );

        // Switch to Tab 2 (Profile / Settings)
        await tester.tap(find.text(l10n.tabProfile).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final profileStart =
            tester.widget<AnimatedPositionedDirectional>(navCapsuleFinder).start;
        expect(profileStart, greaterThan(statsStart!));
        expect(
          find.descendant(
            of: find.byType(NotionSliverHeader),
            matching: find.text(l10n.tabProfile),
          ),
          findsOneWidget,
        );
        expect(
          tester.widget<RoundedListIcon>(find.byType(RoundedListIcon)).filled,
          isFalse,
        );

        // Return to Tab 0 (Lists)
        await tester.tap(find.text(l10n.tabList).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.widget<AnimatedPositionedDirectional>(navCapsuleFinder).start,
          0.0,
        );
        expect(
          tester.widget<RoundedListIcon>(find.byType(RoundedListIcon)).filled,
          isTrue,
        );
      },
    );

    testWidgets(
      'excludes background tabs from semantics when SingleShoppingListScreen is open',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          final l10n = AppLocalizationsRu();
          final activeList = ShoppingList(
            id: 'list_1',
            familyId: 'fam_1',
            name: 'На неделю',
            createdBy: 'user_1',
            createdAt: DateTime(2026, 1, 1),
            updatedAt: DateTime(2026, 1, 1),
          );

          final testRouter = GoRouter(
            initialLocation: '/shopping-list',
            routes: [
              GoRoute(
                path: '/shopping-list',
                builder: (context, state) => const ShoppingListScreen(),
                routes: [
                  GoRoute(
                    path: ':listId',
                    pageBuilder: (context, state) {
                      final listId = state.pathParameters['listId'] ?? '';
                      final extra = state.extra is ShoppingList
                          ? state.extra! as ShoppingList
                          : null;
                      return MaterialPage<void>(
                        key: state.pageKey,
                        child: ShoppingListDetailRouteScreen(
                          listId: listId,
                          initialList: extra,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          );
          addTearDown(testRouter.dispose);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                currentFamilyIdProvider.overrideWithValue('fam_1'),
                authStateProvider.overrideWith(
                  (ref) => Stream.value(
                    const UserProfile(
                      uid: 'user_1',
                      email: 'sam@sambag.app',
                      displayName: 'Сэм',
                      familyId: 'fam_1',
                    ),
                  ),
                ),
                currentFamilyProvider.overrideWith(
                  (ref) => Stream.value(
                    const Family(
                      id: 'fam_1',
                      name: 'Семья',
                      ownerId: 'user_1',
                      inviteCode: 'ABC123',
                      memberIds: ['user_1'],
                    ),
                  ),
                ),
                familyMembersStreamProvider.overrideWith(
                  (ref) => Stream.value(const <Map<String, dynamic>>[]),
                ),
                shoppingListsStreamProvider.overrideWith(
                  (ref, familyId) => Stream.value([activeList]),
                ),
                familyAllItemsStreamProvider.overrideWith(
                  (ref, familyId) => Stream.value(const <ShoppingItem>[]),
                ),
                familyPendingItemsStreamProvider.overrideWith(
                  (ref, familyId) => Stream.value(const <ShoppingItem>[]),
                ),
                familyRecentItemsStreamProvider.overrideWith(
                  (ref, familyId) => Stream.value(const <ShoppingItem>[]),
                ),
                itemsByListStreamProvider.overrideWith(
                  (ref, arg) => Stream.value(const <ShoppingItem>[]),
                ),
                firestoreSyncMetaStreamProvider.overrideWith(
                  (ref) => Stream.value(const FirestoreSyncMeta()),
                ),
                customStoresProvider.overrideWith(_TestCustomStoresNotifier.new),
                customTagsProvider.overrideWith(_TestCustomTagsNotifier.new),
              ],
              child: MaterialApp.router(
                routerConfig: testRouter,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('ru'),
              ),
            ),
          );
          await tester.pumpAndSettle();

          testRouter.go('/shopping-list/list_1', extra: activeList);
          await tester.pumpAndSettle();

          expect(find.byType(SingleShoppingListScreen), findsOneWidget);
          expect(find.bySemanticsLabel(l10n.tabStats), findsNothing);
          expect(find.bySemanticsLabel(l10n.tabProfile), findsNothing);
        } finally {
          handle.dispose();
        }
      },
    );
  });

  group('OnboardingStarterItems', () {
    test('shouldSeedFirstList gates seeding to family creator first list',
        () async {
      expect(
        await OnboardingStarterItems.shouldSeedFirstList(
          userId: 'user_1',
          familyId: 'fam_1',
          hasExistingLists: false,
          isFamilyCreator: true,
        ),
        isTrue,
      );
      expect(
        await OnboardingStarterItems.shouldSeedFirstList(
          userId: 'user_1',
          familyId: 'fam_1',
          hasExistingLists: true,
          isFamilyCreator: true,
        ),
        isFalse,
      );
      expect(
        await OnboardingStarterItems.shouldSeedFirstList(
          userId: 'user_1',
          familyId: 'fam_1',
          hasExistingLists: false,
          isFamilyCreator: false,
        ),
        isFalse,
      );

      await OnboardingStarterItems.markFirstListSeeded(
        userId: 'user_1',
        familyId: 'fam_1',
      );

      expect(
        await OnboardingStarterItems.shouldSeedFirstList(
          userId: 'user_1',
          familyId: 'fam_2',
          hasExistingLists: false,
          isFamilyCreator: true,
        ),
        isFalse,
      );
      expect(
        await OnboardingStarterItems.shouldSeedFirstList(
          userId: 'user_2',
          familyId: 'fam_1',
          hasExistingLists: false,
          isFamilyCreator: true,
        ),
        isFalse,
      );
    });

    testWidgets(
      'builds 4 localized tutorial cards in order and renders cleanly without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final l10n = AppLocalizationsRu();
        final baseTime = DateTime(2026, 11, 19, 12, 0, 0);
        final items = OnboardingStarterItems.buildStarterItems(
          l10n: l10n,
          familyId: 'fam_1',
          listId: 'list_1',
          addedBy: 'Сэм',
          authorAvatarIndex: 0,
          baseTime: baseTime,
        );

        expect(items.length, 4);
        expect(items.map((i) => i.id).toList(), [
          'onboarding_swipe_right',
          'onboarding_swipe_left',
          'onboarding_tap_details',
          'onboarding_add_items',
        ]);
        expect(items[0].name, l10n.onboardingItemSwipeRightTitle);
        expect(items[1].name, l10n.onboardingItemSwipeLeftTitle);
        expect(items[2].name, l10n.onboardingItemTapDetailsTitle);
        expect(items[3].name, l10n.onboardingItemAddBarTitle);
        for (var i = 0; i < items.length; i++) {
          expect(items[i].updatedAt, baseTime.subtract(Duration(seconds: i)));
          expect(items[i].isDone, isFalse);
          expect(items[i].tagName!.length, lessThanOrEqualTo(8));
        }

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              customStoresProvider.overrideWith(_TestCustomStoresNotifier.new),
              customTagsProvider.overrideWith(_TestCustomTagsNotifier.new),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.3),
                ),
                child: child!,
              ),
              home: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (var i = 0; i < items.length; i++)
                      ShoppingItemTile(
                        name: items[i].name,
                        note: items[i].note,
                        store: StoreType.other,
                        quantity: items[i].quantity,
                        status: ShoppingItemStatus.planned,
                        tagName: items[i].tagName,
                        tagColor: items[i].tagColor,
                        addedBy: items[i].addedBy,
                        isFirst: i == 0,
                        isLast: i == items.length - 1,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(ShoppingItemTile), findsNWidgets(4));
        expect(find.text(l10n.onboardingItemSwipeRightTitle), findsOneWidget);
        expect(find.text(l10n.onboardingItemSwipeLeftTitle), findsOneWidget);
        expect(find.text(l10n.onboardingItemTapDetailsTitle), findsOneWidget);
        expect(find.text(l10n.onboardingItemAddBarTitle), findsOneWidget);
      },
    );

    test(
      'excludes onboarding tutorial cards from familyItemSuggestionsProvider',
      () async {
        SharedPreferences.setMockInitialValues({
          'app_selected_locale': 'ru',
        });

        final l10n = AppLocalizationsRu();
        final starterItems = OnboardingStarterItems.buildStarterItems(
          l10n: l10n,
          familyId: 'fam_1',
          listId: 'list_1',
          addedBy: 'Сэм',
        );
        final realItem = ShoppingItem(
          id: 'real_item_1',
          listId: 'list_1',
          familyId: 'fam_1',
          name: 'Авокадо',
          quantity: 2,
          storeKey: 'walmart',
          isDone: false,
          addedBy: 'Сэм',
          updatedAt: DateTime(2026, 11, 19, 12, 5),
        );

        final containerOnlyOnboarding = ProviderContainer(
          overrides: [
            familyRecentItemsStreamProvider('fam_1').overrideWithValue(
              AsyncData(starterItems),
            ),
          ],
        );
        addTearDown(containerOnlyOnboarding.dispose);

        await containerOnlyOnboarding
            .read(localeProvider.notifier)
            .setLocale(const Locale('ru'));
        final onlyOnboardingSub = containerOnlyOnboarding.listen(
          familyItemSuggestionsProvider('fam_1'),
          (_, _) {},
          fireImmediately: true,
        );
        final suggestionsOnlyOnboarding = onlyOnboardingSub.read();
        final onlyOnboardingNames =
            suggestionsOnlyOnboarding.map((s) => s.name).toSet();

        for (final item in starterItems) {
          expect(onlyOnboardingNames, isNot(contains(item.name)));
        }
        expect(onlyOnboardingNames, contains(l10n.stapleMilk));

        final containerWithReal = ProviderContainer(
          overrides: [
            familyRecentItemsStreamProvider('fam_1').overrideWithValue(
              AsyncData([...starterItems, realItem]),
            ),
          ],
        );
        addTearDown(containerWithReal.dispose);

        await containerWithReal
            .read(localeProvider.notifier)
            .setLocale(const Locale('ru'));
        final withRealSub = containerWithReal.listen(
          familyItemSuggestionsProvider('fam_1'),
          (_, _) {},
          fireImmediately: true,
        );
        final suggestionsWithReal = withRealSub.read();
        final withRealNames = suggestionsWithReal.map((s) => s.name).toSet();

        expect(withRealNames, contains('Авокадо'));
        for (final item in starterItems) {
          expect(withRealNames, isNot(contains(item.name)));
        }

        final summary = computeStatisticsSummary(
          allItems: [
            ...starterItems.map(
              (item) => item.copyWith(isDone: true, estimatedPrice: 99.0),
            ),
            realItem,
          ],
          allStores: const [],
          storeRenames: const {},
          allTags: const [],
          selectedListId: null,
          period: StatsPeriod.allTime,
          now: DateTime(2026, 11, 19, 12, 10),
        );
        expect(summary.purchasedItems, isEmpty);
        expect(summary.pendingItems, [realItem]);
        expect(summary.totalSpent, 0.0);
      },
    );
  });

  group('NotionTopEdgeFade, NotionHeaderBottomFade & Overlay Popovers', () {
    testWidgets(
      'NotionTopEdgeFade sizes from top safe area and preserves SystemUiOverlayStyle.dark',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(top: 47),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: MaterialApp(
                builder: (context, child) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      child ?? const SizedBox.shrink(),
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: NotionTopEdgeFade(),
                      ),
                    ],
                  );
                },
                home: const Scaffold(body: SizedBox.shrink()),
              ),
            ),
          ),
        );

        expect(find.byType(NotionTopEdgeFade), findsOneWidget);
        final fadeRect = tester.getRect(find.byType(NotionTopEdgeFade));
        expect(fadeRect.top, 0.0);
        expect(fadeRect.height, 65.0);

        final annotatedRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.descendant(
            of: find.byType(NotionTopEdgeFade),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ),
        );
        expect(annotatedRegion.value, SystemUiOverlayStyle.dark);
      },
    );

    testWidgets(
      'StoresSettingsScreen and TagsSettingsScreen keep NotionTopEdgeFade and render NotionHeaderBottomFade',
      (WidgetTester tester) async {
        for (final screen in const <Widget>[
          StoresSettingsScreen(),
          TagsSettingsScreen(),
        ]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                customStoresProvider.overrideWith(_TestCustomStoresNotifier.new),
                customTagsProvider.overrideWith(_TestCustomTagsNotifier.new),
              ],
              child: MaterialApp(
                locale: const Locale('ru'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      child ?? const SizedBox.shrink(),
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: NotionTopEdgeFade(),
                      ),
                    ],
                  );
                },
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(NotionTopEdgeFade), findsOneWidget);
          expect(find.byType(NotionHeaderBottomFade), findsOneWidget);
          final bottomFadeSize =
              tester.getSize(find.byType(NotionHeaderBottomFade));
          expect(bottomFadeSize.height, 14.0);
        }
      },
    );

    testWidgets(
      'showNotionDropdownPopover and showLanguagePickerSheet use OverlayEntry without pushing a Navigator route and keep NotionTopEdgeFade active',
      (WidgetTester tester) async {
        final observer = _TestRoutePushObserver();
        final dropdownAnchorKey = GlobalKey();
        final languageAnchorKey = GlobalKey();
        String? callbackSelected;
        String? futureResult;
        late ProviderContainer container;

        await tester.pumpWidget(
          ProviderScope(
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context, listen: false);
                return MaterialApp(
                  locale: const Locale('ru'),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  navigatorObservers: [observer],
                  builder: (context, child) {
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        child ?? const SizedBox.shrink(),
                        const Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: NotionTopEdgeFade(),
                        ),
                      ],
                    );
                  },
                  home: Scaffold(
                    body: Builder(
                      builder: (innerContext) => Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              key: dropdownAnchorKey,
                              onTap: () async {
                                futureResult =
                                    await showNotionDropdownPopover<String>(
                                  context: innerContext,
                                  anchorKey: dropdownAnchorKey,
                                  items: const [
                                    NotionDropdownMenuItem(
                                      value: 'month',
                                      title: 'За месяц',
                                      isSelected: true,
                                    ),
                                    NotionDropdownMenuItem(
                                      value: 'year',
                                      title: 'За год',
                                    ),
                                  ],
                                  onSelected: (value) {
                                    callbackSelected = value;
                                  },
                                );
                              },
                              child: const Text('OpenFilter'),
                            ),
                            const SizedBox(height: 16),
                            GestureDetector(
                              key: languageAnchorKey,
                              onTap: () => showLanguagePickerSheet(
                                innerContext,
                                ref,
                                anchorKey: languageAnchorKey,
                              ),
                              child: const Text('OpenLanguage'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        observer.reset();

        // 1. Open anchored statistics/filter dropdown via OverlayEntry.
        await tester.tap(find.text('OpenFilter'));
        await tester.pumpAndSettle();

        expect(observer.pushedCount, 0);
        expect(find.byType(NotionTopEdgeFade), findsOneWidget);
        expect(find.text('За год'), findsOneWidget);

        await tester.tap(find.text('За год'));
        await tester.pumpAndSettle();

        expect(callbackSelected, 'year');
        expect(futureResult, 'year');
        expect(find.text('За год'), findsNothing);

        // 2. Open anchored language picker via OverlayEntry.
        observer.reset();
        await tester.tap(find.text('OpenLanguage'));
        await tester.pumpAndSettle();

        final englishOptionTitle = AppLocalizationsRu().english;
        expect(observer.pushedCount, 0);
        expect(find.byType(NotionTopEdgeFade), findsOneWidget);
        expect(find.text(englishOptionTitle), findsOneWidget);

        await tester.tap(find.text(englishOptionTitle));
        await tester.pumpAndSettle();

        expect(container.read(localeProvider)?.languageCode, 'en');
        expect(find.text(englishOptionTitle), findsNothing);
      },
    );
  });
}

class _TestRoutePushObserver extends NavigatorObserver {
  int pushedCount = 0;

  void reset() {
    pushedCount = 0;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedCount++;
    super.didPush(route, previousRoute);
  }
}
