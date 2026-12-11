import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/core/localization/locale_provider.dart';
import 'package:family_grocery_planner/core/providers/shared_preferences_provider.dart';
import 'package:family_grocery_planner/core/theme/theme_mode_provider.dart';
import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/services/item_image_storage_service.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/services/stores_service.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/currency_picker_sheet.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';

class _MockFamilyRepository extends Mock implements FamilyRepository {}

class _MockBarcodeCatalogService extends Mock
    implements BarcodeCatalogService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(StoreType.walmart);
  });

  group('Fix #36: Storage helpers & store image removal', () {
    test('buildStoreIconPath validates ids and rejects traversal', () {
      expect(
        ItemImageStorageService.buildStoreIconPath(
          'fam_1',
          timestampMs: 12345,
          suffix: 'abc123',
        ),
        'families/fam_1/store_icons/12345_abc123.jpg',
      );
      expect(
        ItemImageStorageService.buildStoreIconPath(
          '../bad',
          timestampMs: 12345,
          suffix: 'abc',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.buildStoreIconPath(
          'fam_1',
          timestampMs: 12345,
          suffix: '!!!',
        ),
        isNull,
      );
    });

    test('extractStoreIconStoragePath & extractProfileAvatarStoragePath parse Storage URLs safely', () {
      const storeUrl =
          'https://firebasestorage.googleapis.com/v0/b/test-bucket/o/'
          'families%2Ffam_1%2Fstore_icons%2Ficon_1.jpg?alt=media&token=xyz';
      const avatarUrl =
          'https://firebasestorage.googleapis.com/v0/b/test-bucket/o/'
          'users%2Fuser_7%2Fprofile_avatars%2Fav_1.jpg?alt=media';
      const itemThumbUrl =
          'https://firebasestorage.googleapis.com/v0/b/test-bucket/o/'
          'families%2Ffam_1%2Fitem_thumbnails%2Fitem_1.jpg?alt=media';

      expect(
        ItemImageStorageService.extractStoreIconStoragePath(
          storeUrl,
          expectedFamilyId: 'fam_1',
        ),
        'families/fam_1/store_icons/icon_1.jpg',
      );
      expect(
        ItemImageStorageService.extractStoreIconStoragePath(
          storeUrl,
          expectedFamilyId: 'fam_other',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.extractStoreIconStoragePath(
          itemThumbUrl,
          expectedFamilyId: 'fam_1',
        ),
        isNull,
      );

      expect(
        ItemImageStorageService.extractProfileAvatarStoragePath(
          avatarUrl,
          expectedUserId: 'user_7',
        ),
        'users/user_7/profile_avatars/av_1.jpg',
      );
      expect(
        ItemImageStorageService.extractProfileAvatarStoragePath(
          'https://example.com/avatar.jpg',
          expectedUserId: 'user_7',
        ),
        isNull,
      );
    });

    test('StoresService.renameCustomStore clears customImagePath when clearCustomImage is true', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final service = StoresService(prefs: prefs);

      final initial = await service.addCustomStore(
        'FreshMart',
        customImagePath: 'https://firebasestorage.googleapis.com/v0/b/b/o/families%2Ff%2Fstore_icons%2Fa.jpg',
      );
      expect(initial.length, 1);

      final updated = await service.renameCustomStore(
        oldName: 'FreshMart',
        newName: 'FreshMart',
        newIconName: 'storefront',
        clearCustomImage: true,
        currentCustomStores: initial,
      );
      final parsed = StoresService.deserializeStore(updated.single);
      expect(parsed.name, 'FreshMart');
      expect(parsed.iconName, 'storefront');
      expect(parsed.customImagePath, isNull);
    });
  });

  group('Fix #37: Multi-currency warning, stats breakdown & USD barcode guard', () {
    testWidgets('switching currency with active budget > 0 prompts warning and handles reset/keep/cancel', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final mockRepo = _MockFamilyRepository();
      when(() => mockRepo.updateCurrency(any(), any()))
          .thenAnswer((_) async {});
      when(() => mockRepo.updateMonthlyBudget(any(), any()))
          .thenAnswer((_) async {});

      const family = Family(
        id: 'fam_1',
        name: 'Home',
        ownerId: 'u1',
        inviteCode: 'CODE12',
        monthlyBudget: 500,
        currency: 'USD',
      );

      late WidgetRef capturedRef;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            familyCurrencyFamilyProvider.overrideWithValue(family),
            familyCurrencyRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: Consumer(
                builder: (ctx, ref, _) {
                  capturedRef = ref;
                  return ElevatedButton(
                    onPressed: () => showCurrencyPickerSheet(ctx, ref),
                    child: const Text('Open Picker'),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Open picker -> pick Russian Ruble -> Cancel keeps USD
      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Russian Ruble'));
      await tester.pumpAndSettle();

      expect(find.text('Change family currency?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(capturedRef.read(currencyProvider), AppCurrency.usd);
      verifyNever(() => mockRepo.updateMonthlyBudget(any(), any()));

      // 2) Open picker -> pick Euro -> Keep number & switch
      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Euro'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keep number & switch'));
      await tester.pumpAndSettle();

      expect(capturedRef.read(currencyProvider), AppCurrency.eur);
      verify(() => mockRepo.updateCurrency('fam_1', 'EUR')).called(1);
      verifyNever(() => mockRepo.updateMonthlyBudget('fam_1', null));

      // 3) Open picker -> pick Russian Ruble -> Reset budget & switch
      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Russian Ruble'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reset budget & switch'));
      await tester.pumpAndSettle();

      expect(capturedRef.read(currencyProvider), AppCurrency.rub);
      verify(() => mockRepo.updateCurrency('fam_1', 'RUB')).called(1);
      verify(() => mockRepo.updateMonthlyBudget('fam_1', null)).called(1);
    });

    test('computeStatisticsSummary tracks spentByCurrency, plannedByCurrency, and hasMixedCurrencies', () {
      final now = DateTime(2026, 6, 15, 12, 0);
      final singleSummary = computeStatisticsSummary(
        allItems: [
          ShoppingItem(
            id: '1',
            listId: 'l1',
            familyId: 'f1',
            name: 'Milk',
            storeKey: 'walmart',
            estimatedPrice: 4.5,
            currency: 'usd',
            isDone: true,
            addedBy: 'u1',
            updatedAt: now,
          ),
        ],
        allStores: const <AppStore>[],
        storeRenames: const <String, String>{},
        allTags: const <ItemTag>[],
        selectedListId: null,
        period: StatsPeriod.allTime,
        now: now,
      );
      expect(singleSummary.hasMixedCurrencies, isFalse);
      expect(singleSummary.spentByCurrency, {'USD': 4.5});

      final mixedSummary = computeStatisticsSummary(
        allItems: [
          ShoppingItem(
            id: '1',
            listId: 'l1',
            familyId: 'f1',
            name: 'Coffee',
            storeKey: 'walmart',
            estimatedPrice: 12.0,
            currency: 'USD',
            isDone: true,
            addedBy: 'u1',
            updatedAt: now,
          ),
          ShoppingItem(
            id: '2',
            listId: 'l1',
            familyId: 'f1',
            name: 'Tea',
            storeKey: 'magnit',
            estimatedPrice: 350.0,
            currency: 'RUB',
            isDone: true,
            addedBy: 'u1',
            updatedAt: now,
          ),
          ShoppingItem(
            id: '3',
            listId: 'l1',
            familyId: 'f1',
            name: 'Chocolate',
            storeKey: 'auchan',
            estimatedPrice: 5.0,
            currency: 'EUR',
            isDone: false,
            addedBy: 'u1',
            updatedAt: now,
          ),
        ],
        allStores: const <AppStore>[],
        storeRenames: const <String, String>{},
        allTags: const <ItemTag>[],
        selectedListId: null,
        period: StatsPeriod.allTime,
        now: now,
      );
      expect(mixedSummary.hasMixedCurrencies, isTrue);
      expect(mixedSummary.spentByCurrency, {'USD': 12.0, 'RUB': 350.0});
      expect(mixedSummary.plannedByCurrency, {'EUR': 5.0});
    });

    test('ItemFormController skips USD barcode catalog price for non-USD families', () async {
      final mockBarcodeService = _MockBarcodeCatalogService();
      when(
        () => mockBarcodeService.lookupOnline(
          any(),
          preferredStore: any(named: 'preferredStore'),
          firestore: any(named: 'firestore'),
          familyId: any(named: 'familyId'),
        ),
      ).thenAnswer(
        (_) async => const BarcodeProductInfo(
          barcode: '012345678905',
          name: 'Organic Milk',
          estimatedPrice: 4.99,
          suggestedStore: StoreType.walmart,
        ),
      );

      final rubController = ItemFormController(
        activeCurrencyCode: 'RUB',
        barcodeService: mockBarcodeService,
      );
      await rubController.onBarcodeScanned(
        '012345678905',
        notFoundMessage: 'Not found',
      );
      expect(rubController.nameController.text, 'Organic Milk');
      expect(rubController.priceController.text, isEmpty);
      rubController.dispose();

      final usdController = ItemFormController(
        activeCurrencyCode: 'USD',
        barcodeService: mockBarcodeService,
      );
      await usdController.onBarcodeScanned(
        '012345678905',
        notFoundMessage: 'Not found',
      );
      expect(usdController.nameController.text, 'Organic Milk');
      expect(usdController.priceController.text, '4.99');
      usdController.dispose();
    });
  });

  group('Fix #45: Provider races & Family.fromMap hardening', () {
    test('LocaleNotifier does not overwrite newer setLocale with stale async load', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'app_selected_locale': 'en',
      });
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(localeProvider), isNull);
      await container.read(localeProvider.notifier).setLocale(const Locale('ru'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(localeProvider), const Locale('ru'));
    });

    test('ThemeModeNotifier does not overwrite newer setThemeMode with stale async load', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'app_theme_mode': 'light',
      });
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);
      await container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(themeModeProvider), ThemeMode.dark);
    });

    test('Family.fromMap tolerates malformed Firestore payload fields', () {
      final parsed = Family.fromMap('fam_bad', <String, dynamic>{
        'name': 12345,
        'ownerId': null,
        'memberIds': 'not-a-list',
        'customStores': [' Fresh ', null, 42, ''],
        'customTags': {'bad': true},
        'monthlyBudget': 'NaN',
        'currency': 999,
        'inviteCode': false,
        'shoppingListId': null,
        'createdAt': '2026-01-02T03:04:05.000Z',
        'updatedAt': 1700000000000,
      });

      expect(parsed.id, 'fam_bad');
      expect(parsed.name, 'My Family');
      expect(parsed.ownerId, '');
      expect(parsed.memberIds, isEmpty);
      expect(parsed.customStores, ['Fresh', '42']);
      expect(parsed.customTags, isEmpty);
      expect(parsed.monthlyBudget, isNull);
      expect(parsed.currency, isNull);
      expect(parsed.inviteCode, '');
      expect(parsed.shoppingListId, 'fam_bad');
      expect(parsed.createdAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
      expect(
        parsed.updatedAt?.millisecondsSinceEpoch,
        1700000000000,
      );
    });
  });
}
