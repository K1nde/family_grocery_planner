import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/core/utils/string_utils.dart';
import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/data/family_activity_repository.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/features/items/providers/item_suggestions_provider.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/utils/product_icon_resolver.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/l10n/app_localizations_ru.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/family_event.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/dialogs/confirm_dialog.dart';
import 'package:family_grocery_planner/ui/components/feedback/in_app_notification_overlay.dart';
import 'package:family_grocery_planner/ui/screens/auth/auth_screen.dart';
import 'package:family_grocery_planner/ui/screens/auth/verify_email_code_screen.dart';
import 'package:family_grocery_planner/ui/screens/family_setup/family_setup_screen.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_scanner_section.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_suggestions_section.dart';
import 'package:family_grocery_planner/ui/screens/settings/tag_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_lists_overview_screen.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_edit_budget_dialog.dart';
import 'package:family_grocery_planner/ui/theme/app_text_styles.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

class _IdleAuthController extends AuthController {
  @override
  AsyncValue<void> build() => const AsyncData(null);
}

class _FixedStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const <String>['Walmart'];
}

class _FixedTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const <ItemTag>[];
}

class _StubStoreRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}

class _StubSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatus build() => SyncStatus.synced;
}

Widget _wrapTestApp(
  Widget child, {
  ThemeData? theme,
  MediaQueryData? mediaQuery,
  Locale locale = const Locale('en'),
  List<dynamic> overrides = const [],
}) {
  Widget app = MaterialApp(
    theme: theme ?? AppTheme.light,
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
    overrides: [
      authControllerProvider.overrideWith(_IdleAuthController.new),
      ...overrides,
    ],
    child: app,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Block 4 Audit Fixes', () {
    test(
      'Fix #20: primaryText, resolveTagColors, and AppTextStyles avoid light-color leaks in Dark Mode',
      () {
        expect(
          _contrastRatio(
            AppThemeColors.light.primaryText,
            AppThemeColors.light.primaryContainer,
          ),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(
            AppThemeColors.dark.primaryText,
            AppThemeColors.dark.surface,
          ),
          greaterThanOrEqualTo(4.5),
        );

        for (final colorVal in ItemTag.presetColorValues) {
          final base = Color(colorVal);
          final darkPair =
              AppThemeColors.dark.resolveTagColors(base, isSelected: true);
          expect(
            _contrastRatio(darkPair.foreground, darkPair.background),
            greaterThanOrEqualTo(3.5),
            reason: 'Dark tag foreground contrast for 0x${colorVal.toRadixString(16)}',
          );
          expect(
            _contrastRatio(
              darkPair.foreground,
              AppThemeColors.dark.background,
            ),
            greaterThanOrEqualTo(4.0),
          );
        }

        expect(AppTextStyles.authSubtitle.color, isNull);
        expect(AppTextStyles.authTabInactive.color, isNull);
        expect(AppTextStyles.authFieldHint.color, isNull);
        expect(AppTextStyles.authButtonLabel.color, isNull);
        expect(AppTextStyles.authLink.color, isNull);
        expect(AppTextStyles.authLinkLabel.color, isNull);
        expect(AppTextStyles.authDivider.color, isNull);
        expect(AppTextStyles.authFooter.color, isNull);
        expect(AppTextStyles.authError.color, isNull);
        expect(AppTextStyles.bodySecondary.color, isNull);
        expect(AppTextStyles.labelMedium.color, isNull);
        expect(AppTextStyles.labelSmall.color, isNull);
      },
    );

    testWidgets(
      'Fix #20: ShoppingListScreen bottom nav uses black shadow in Dark Mode',
      (tester) async {
        const fakeUser = UserProfile(
          uid: 'u1',
          email: 'u1@example.com',
          familyId: 'fam_1',
        );
        final fakeFamily = Family(
          id: 'fam_1',
          name: 'Home',
          ownerId: 'u1',
          inviteCode: 'FAM123',
          memberIds: const ['u1'],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );

        await tester.pumpWidget(
          _wrapTestApp(
            const ShoppingListScreen(),
            theme: AppTheme.dark,
            overrides: [
              authStateProvider.overrideWithValue(const AsyncData(fakeUser)),
              currentUserIdProvider.overrideWithValue('u1'),
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              currentFamilyProvider.overrideWithValue(AsyncData(fakeFamily)),
              shoppingListsStreamProvider('fam_1')
                  .overrideWithValue(const AsyncData(<ShoppingList>[])),
              familyAllItemsStreamProvider('fam_1')
                  .overrideWithValue(const AsyncData(<ShoppingItem>[])),
              customStoresProvider.overrideWith(_FixedStoresNotifier.new),
              customTagsProvider.overrideWith(_FixedTagsNotifier.new),
              storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
              syncStatusProvider.overrideWith(_StubSyncStatusNotifier.new),
            ],
          ),
        );
        await tester.pump();

        final shadows = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .map((d) => d.decoration)
            .whereType<BoxDecoration>()
            .expand((d) => d.boxShadow ?? const <BoxShadow>[])
            .toList();
        expect(shadows, isNotEmpty);
        for (final s in shadows) {
          expect(s.color.r, 0.0);
          expect(s.color.g, 0.0);
          expect(s.color.b, 0.0);
        }
      },
    );

    testWidgets(
      'Fix #21: AuthScreen & FamilySetupScreen do not double viewInsets and dialogs/empty overview do not use NeverScrollableScrollPhysics',
      (tester) async {
        const kbMetrics = MediaQueryData(
          size: Size(390, 844),
          viewInsets: EdgeInsets.only(bottom: 300),
        );

        await tester.pumpWidget(
          _wrapTestApp(const AuthScreen(), mediaQuery: kbMetrics),
        );
        await tester.pump();
        final authScroll =
            tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
        expect(
          (authScroll.padding! as EdgeInsets).bottom,
          lessThan(100),
        );

        await tester.pumpWidget(
          _wrapTestApp(const FamilySetupScreen(), mediaQuery: kbMetrics),
        );
        await tester.pump();
        final setupScroll =
            tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
        expect(
          (setupScroll.padding! as EdgeInsets).bottom,
          lessThan(100),
        );

        await tester.pumpWidget(
          _wrapTestApp(
            NotionEditBudgetDialog(
              initialBudget: 500,
              onSave: (_) {},
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(NeverScrollableScrollPhysics), findsNothing);
        final budgetScroll =
            tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
        expect(budgetScroll.physics, isNot(isA<NeverScrollableScrollPhysics>()));

        await tester.pumpWidget(
          _wrapTestApp(
            const VerifyEmailCodeScreen(
              initialEmail: 'u1@example.com',
            ),
          ),
        );
        await tester.pump();
        final otpScroll =
            tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
        expect(otpScroll.physics, isNot(isA<NeverScrollableScrollPhysics>()));

        const fakeUser = UserProfile(
          uid: 'u1',
          email: 'u1@example.com',
          familyId: 'fam_1',
        );
        final fakeFamily = Family(
          id: 'fam_1',
          name: 'Home',
          ownerId: 'u1',
          inviteCode: 'FAM123',
          memberIds: const ['u1'],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
        await tester.pumpWidget(
          _wrapTestApp(
            const Scaffold(body: ShoppingListsOverviewScreen()),
            overrides: [
              authStateProvider.overrideWithValue(const AsyncData(fakeUser)),
              currentUserIdProvider.overrideWithValue('u1'),
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              currentFamilyProvider.overrideWithValue(AsyncData(fakeFamily)),
              shoppingListsStreamProvider('fam_1')
                  .overrideWithValue(const AsyncData(<ShoppingList>[])),
              familyAllItemsStreamProvider('fam_1')
                  .overrideWithValue(const AsyncData(<ShoppingItem>[])),
              syncStatusProvider.overrideWith(_StubSyncStatusNotifier.new),
            ],
          ),
        );
        await tester.pump();
        final overviewScroll =
            tester.widget<CustomScrollView>(find.byType(CustomScrollView));
        expect(overviewScroll.physics, isNot(isA<NeverScrollableScrollPhysics>()));
      },
    );

    test(
      'Fix #22: Russian CLDR plural forms render {count} for 21/31 and formatCurrency respects ru locale',
      () {
        final ru = AppLocalizationsRu();
        for (final count in const [21, 31]) {
          expect(ru.storeItemsCount(count), '$count товар');
          expect(ru.itemsFoundCount(count), 'Найден $count товар');
          expect(ru.addAllItemsButton(count), 'Добавить $count товар');
          expect(
            ru.itemsWithoutPriceCount(count),
            startsWith('$count товар без цены'),
          );
          expect(
            ru.clearPurchasedDialogMessage(count),
            startsWith('$count купленный товар'),
          );
        }

        expect(
          formatCurrencySmart(
            1500.5,
            currency: AppCurrency.rub,
            locale: 'ru',
          ),
          '1 500,50 ₽',
        );
        expect(
          formatCurrencySmart(
            150000,
            currency: AppCurrency.rub,
            locale: 'ru',
          ),
          '150 тыс. ₽',
        );
        // Default locale preserves legacy formatting
        expect(
          formatCurrencySmart(1500.5, currency: AppCurrency.rub),
          '1,500.50 ₽',
        );
        expect(
          formatCurrencySmart(150000, currency: AppCurrency.rub),
          '150k ₽',
        );
      },
    );

    testWidgets(
      'Fix #32: liveRegion semantics exist on async banners and 320dp @ 2.0x textScale renders cleanly without overflow',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          // 1. Live regions on InAppNotificationOverlay
          final eventsController =
              StreamController<List<FamilyEvent>>.broadcast();
          addTearDown(eventsController.close);
          final existingEvent = FamilyEvent(
            id: 'e1',
            familyId: 'fam_1',
            type: FamilyEventType.itemAdded,
            authorId: 'u2',
            authorName: 'Sam',
            authorAvatarIndex: 0,
            itemId: 'i1',
            itemTitle: 'Milk',
            details: '1',
            createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
          );
          final newEvent = FamilyEvent(
            id: 'e2',
            familyId: 'fam_1',
            type: FamilyEventType.itemAdded,
            authorId: 'u2',
            authorName: 'Sam',
            authorAvatarIndex: 0,
            itemId: 'i2',
            itemTitle: 'Bread',
            details: '1',
            createdAt: DateTime.now().add(const Duration(seconds: 1)),
          );

          await tester.pumpWidget(
            _wrapTestApp(
              const InAppNotificationOverlay(
                child: Scaffold(body: SizedBox.expand()),
              ),
              overrides: [
                familySyncEnabledProvider.overrideWithValue(true),
                authStateProvider.overrideWith(
                  (ref) => Stream.value(
                    const UserProfile(
                      uid: 'u1',
                      email: 'u1@example.com',
                      displayName: 'Alex',
                      familyId: 'fam_1',
                    ),
                  ),
                ),
                familyActivitiesStreamProvider.overrideWith(
                  (ref, familyId) => eventsController.stream,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
          eventsController.add([existingEvent]);
          await tester.pumpAndSettle();
          eventsController.add([existingEvent, newEvent]);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 400));

          final bannerLiveSemantics = tester.widgetList<Semantics>(
            find.descendant(
              of: find.byType(InAppNotificationOverlay),
              matching: find.byWidgetPredicate(
                (w) => w is Semantics && w.properties.liveRegion == true,
              ),
            ),
          );
          expect(bannerLiveSemantics, isNotEmpty);

          // 2. Live region on ItemFormScannerSection error card + badge Wrap at 320dp/2.0x
          final controller = ItemFormController(vsync: const TestVSync());
          addTearDown(controller.dispose);
          controller.setMode(ItemInputMode.scan);
          controller.scanErrorMessage = 'Product not found';
          controller.lastScannedProduct = const BarcodeProductInfo(
            barcode: '123456',
            name: 'Organic Oat Milk Barista Blend',
            suggestedStore: StoreType.other,
            estimatedPrice: 4.99,
            source: 'Custom',
          );

          await tester.pumpWidget(
            _wrapTestApp(
              Scaffold(
                body: SingleChildScrollView(
                  child: ItemFormScannerSection(controller: controller),
                ),
              ),
              mediaQuery: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          final scannerLiveNodes = tester.widgetList<Semantics>(
            find.descendant(
              of: find.byType(ItemFormScannerSection),
              matching: find.byWidgetPredicate(
                (w) => w is Semantics && w.properties.liveRegion == true,
              ),
            ),
          );
          expect(scannerLiveNodes.length, greaterThanOrEqualTo(2));

          // 3. No overflow at 320dp @ 2.0x for ItemFormSuggestionsSection & TagFormScreen
          final suggestions = [
            ItemSuggestion(
              name: 'Свежие органические помидоры черри',
              categoryInfo: ProductIconResolver.resolve('Tomatoes'),
            ),
            ItemSuggestion(
              name: 'Молоко цельное фермерское 3.2%',
              categoryInfo: ProductIconResolver.resolve('Milk'),
            ),
            ItemSuggestion(
              name: 'Хлеб цельнозерновой на закваске',
              categoryInfo: ProductIconResolver.resolve('Bread'),
            ),
          ];
          await tester.pumpWidget(
            _wrapTestApp(
              Scaffold(
                body: ItemFormSuggestionsSection(
                  suggestions: suggestions,
                  onSelect: (_) {},
                ),
              ),
              locale: const Locale('ru'),
              mediaQuery: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrapTestApp(
              const TagFormScreen(),
              locale: const Locale('ru'),
              mediaQuery: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          // 4. ConfirmDialog at 320dp @ 2.0x uses Wrap and does not overflow
          await tester.pumpWidget(
            _wrapTestApp(
              Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => unawaited(
                      showAppConfirmDialog(
                        ctx,
                        title: 'Подтверждение длинного действия',
                        message:
                            'Очень длинное сообщение с подробным описанием.',
                        confirmLabel: 'Удалить безвозвратно',
                        cancelLabel: 'Оставить как есть',
                      ),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
              locale: const Locale('ru'),
              mediaQuery: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.takeException(), isNull);
          expect(find.text('Удалить безвозвратно'), findsOneWidget);
        } finally {
          handle.dispose();
        }
      },
    );
  });
}
