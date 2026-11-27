import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/features/items/utils/list_icon_resolver.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_list_card.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/store_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/tag_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/avatar_picker_sheet.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/notion_edit_list_dialog.dart';
import 'package:family_grocery_planner/ui/theme/app_avatars.dart';

class _StubCustomStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const ['Walmart', 'Target'];
}

class _StubCustomTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [];
}

Widget _wrapWithApp(Widget child) {
  return ProviderScope(
    overrides: [
      customStoresProvider.overrideWith(_StubCustomStoresNotifier.new),
      customTagsProvider.overrideWith(_StubCustomTagsNotifier.new),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ItemTag palette catalog', () {
    test('contains 14 unique Notion-aesthetic colors and preserves canonical 9',
        () {
      expect(ItemTag.presetColorValues, hasLength(14));
      expect(ItemTag.presetColorValues.toSet(), hasLength(14));

      const canonicalNine = [
        0xFF448361,
        0xFF337EA9,
        0xFF9065B0,
        0xFFC14C8A,
        0xFFD44C47,
        0xFFD9730D,
        0xFFCB912F,
        0xFF9F6B53,
        0xFF787774,
      ];
      expect(ItemTag.presetColorValues, containsAll(canonicalNine));
    });

    test('normalizeColorValue maps legacy colors and keeps all 14 presets intact',
        () {
      expect(ItemTag.normalizeColorValue(0xFF10B981), 0xFF448361);
      expect(ItemTag.normalizeColorValue(0xFF3B82F6), 0xFF337EA9);
      expect(ItemTag.normalizeColorValue(0xFF8B5CF6), 0xFF9065B0);
      expect(ItemTag.normalizeColorValue(0xFFEC4899), 0xFFC14C8A);
      expect(ItemTag.normalizeColorValue(0xFFEF4444), 0xFFD44C47);
      expect(ItemTag.normalizeColorValue(0xFFF97316), 0xFFD9730D);
      expect(ItemTag.normalizeColorValue(0xFFF59E0B), 0xFFCB912F);

      for (final color in ItemTag.presetColorValues) {
        expect(ItemTag.normalizeColorValue(color), color);
      }
    });
  });

  group('StoreIcons catalog', () {
    test('pickerKeys has 14 keys resolving to 14 unique IconData glyphs', () {
      expect(StoreIcons.pickerKeys, hasLength(14));
      expect(StoreIcons.pickerKeys.toSet(), hasLength(14));

      final resolvedIcons = <IconData>{};
      for (final key in StoreIcons.pickerKeys) {
        expect(StoreIcons.all.containsKey(key), isTrue);
        final icon = StoreIcons.getIcon(key);
        resolvedIcons.add(icon);
      }
      expect(resolvedIcons, hasLength(14));
    });

    test('retains legacy keys and resolves picker keys safely', () {
      expect(StoreIcons.getIcon('apple'), Icons.apple_rounded);
      expect(StoreIcons.getIcon('warehouse'), Icons.warehouse_rounded);
      expect(StoreIcons.getIcon('local_pharmacy'), Icons.local_pharmacy_rounded);
      expect(StoreIcons.getIcon('bakery_dining'), Icons.bakery_dining_rounded);
      expect(StoreIcons.getIcon('local_mall'), Icons.local_mall_rounded);

      expect(StoreIcons.resolvePickerKey('local_pharmacy'), 'pharmacy');
      expect(StoreIcons.resolvePickerKey('bakery_dining'), 'bakery');
      expect(StoreIcons.resolvePickerKey('local_mall'), 'mall');
      expect(StoreIcons.resolvePickerKey('shopping_bag'), 'mall');
      expect(StoreIcons.resolvePickerKey('local_grocery_store'), 'shopping_cart');
      expect(StoreIcons.resolvePickerKey('shopping_basket'), 'shopping_cart');
      expect(StoreIcons.resolvePickerKey('drink'), 'liquor');
      expect(StoreIcons.resolvePickerKey('apple'), 'eco');
      expect(StoreIcons.resolvePickerKey('store'), 'storefront');
      expect(StoreIcons.resolvePickerKey('non_existent'), 'storefront');
    });
  });

  group('AppAvatars catalog', () {
    test(
        'has 16 portrait assets on disk, 16 unique human fallback icons, and matches SettingsController',
        () {
      expect(AppAvatars.presetAssets, hasLength(16));
      expect(AppAvatars.presetAssets.toSet(), hasLength(16));
      for (final assetPath in AppAvatars.presetAssets) {
        expect(File(assetPath).existsSync(), isTrue, reason: assetPath);
      }

      expect(AppAvatars.presets, hasLength(16));
      expect(AppAvatars.presetColors, hasLength(16));
      expect(AppAvatars.presetBackgrounds, hasLength(16));
      expect(AppAvatars.presets.toSet(), hasLength(16));
      expect(
        identical(SettingsController.presetAvatars, AppAvatars.presets),
        isTrue,
      );

      expect(AppAvatars.getAvatarAsset(null), AppAvatars.presetAssets.first);
      expect(AppAvatars.getAvatarAsset(-5), AppAvatars.presetAssets.first);
      expect(AppAvatars.getAvatarAsset(999), AppAvatars.presetAssets.first);
      expect(AppAvatars.getAvatarIcon(null), AppAvatars.presets.first);
      expect(AppAvatars.getAvatarIcon(-5), AppAvatars.presets.first);
      expect(AppAvatars.getAvatarIcon(999), AppAvatars.presets.first);

      for (var i = 0; i < AppAvatars.presets.length; i++) {
        expect(AppAvatars.indexOfIcon(AppAvatars.presets[i]), i);
      }
    });
  });

  group('ListIconResolver catalog', () {
    test('has 21 unique meaningful icons without unsuitable legacy glyphs', () {
      expect(ListIconResolver.availableIcons, hasLength(21));

      final ids = ListIconResolver.availableIcons.map((e) => e.id).toSet();
      final icons = ListIconResolver.availableIcons.map((e) => e.icon).toSet();
      expect(ids, hasLength(21));
      expect(icons, hasLength(21));

      expect(icons.contains(Icons.apple_rounded), isFalse);
      expect(icons.contains(Icons.format_list_bulleted_rounded), isFalse);
    });

    test('resolves retired IDs and historical emojis cleanly', () {
      expect(ListIconResolver.resolveItem('apple').id, 'eco');
      expect(ListIconResolver.resolveItem('🍎').id, 'eco');
      expect(ListIconResolver.resolveItem('🍏').id, 'eco');
      expect(ListIconResolver.resolveItem('pizza').id, 'meat');
      expect(ListIconResolver.resolveItem('🍕').id, 'meat');
      expect(ListIconResolver.resolveItem('basket').id, 'cart');
      expect(ListIconResolver.resolveItem('bag').id, 'cart');
      expect(ListIconResolver.resolveItem('list').id, 'cart');
      expect(ListIconResolver.resolveItem('🛒').id, 'cart');
      expect(ListIconResolver.resolveItem('🎁').id, 'gift');
      expect(ListIconResolver.resolveItem('🎉').id, 'celebration');
      expect(ListIconResolver.resolveItem('unknown_xyz').id, 'cart');
    });
  });

  group('Customization UI pickers compact layout & interaction', () {
    testWidgets('TagFormScreen renders 14 swatches and selects the 14th color',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrapWithApp(const TagFormScreen()));
      await tester.pumpAndSettle();

      // Initially selected swatch has a check icon
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // All 14 swatches fit in the GridView without overflow
      final grid = tester.widget<GridView>(find.byType(GridView));
      expect(grid.semanticChildCount ?? 14, 14);

      // Tap the 14th swatch (Notion Ink: 0xFF37352F)
      final inkFinder = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                const Color(0xFF37352F),
      );
      expect(inkFinder, findsOneWidget);
      await tester.tap(inkFinder);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.style?.color == const Color(0xFF37352F),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('StoreFormScreen renders all 14 unique store icons without overflow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrapWithApp(const StoreFormScreen()));
      await tester.pumpAndSettle();

      for (final key in StoreIcons.pickerKeys) {
        expect(find.byIcon(StoreIcons.getIcon(key)), findsAtLeastNWidgets(1));
      }

      // Tapping an icon updates selection
      await tester.tap(find.byIcon(StoreIcons.getIcon('hardware')));
      await tester.pumpAndSettle();
      expect(find.byIcon(StoreIcons.getIcon('hardware')), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('showAvatarPickerSheet renders 16 avatars and updates selection',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetPadding();
      });

      final controller = SettingsController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showAvatarPickerSheet(context, controller),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final grid = tester.widget<GridView>(find.byType(GridView));
      expect(grid.padding, EdgeInsets.zero);

      final glyphFinder = find.byType(AppAvatarGlyph);
      expect(glyphFinder, findsNWidgets(16));

      final labelBottom =
          tester.getBottomLeft(find.text('Или выберите аватар:')).dy;
      final firstTileTop = tester.getTopLeft(glyphFinder.first).dy;
      expect(firstTileTop - labelBottom, lessThan(22.0));

      await tester.tap(glyphFinder.at(12));
      await tester.pumpAndSettle();

      expect(controller.selectedPresetAvatar, 12);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ShoppingItemTile and ShoppingListCard render AppAvatarGlyph cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final testList = ShoppingList(
        id: 'list_1',
        familyId: 'fam_1',
        name: 'Продукты',
        createdBy: 'u1',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        _wrapWithApp(
          Scaffold(
            body: Column(
              children: [
                ShoppingListCard(
                  list: testList,
                  totalItems: 3,
                  authorAvatarIndices: const [0, 4, 12],
                ),
                const ShoppingItemTile(
                  name: 'Молоко',
                  store: StoreType.other,
                  quantity: 1,
                  status: ShoppingItemStatus.planned,
                  addedBy: 'Аня',
                  authorAvatarIndex: 4,
                  isFirst: true,
                  isLast: true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppAvatarGlyph), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    });

    testWidgets('NotionEditListDialog & NotionIconPickerDialog render 21 icons cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrapWithApp(
          const NotionEditListDialog(
            initialName: 'Список',
            initialIcon: 'apple',
            isCreate: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final item in ListIconResolver.availableIcons) {
        expect(find.byIcon(item.icon), findsAtLeastNWidgets(1));
      }
      expect(tester.takeException(), isNull);

      String? picked;
      await tester.pumpWidget(
        _wrapWithApp(
          Scaffold(
            body: Center(
              child: NotionIconPickerDialog(
                selectedIcon: '🍕',
                onSelected: (id) => picked = id,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final item in ListIconResolver.availableIcons) {
        expect(find.byIcon(item.icon), findsOneWidget);
      }
      expect(
        tester.widget<GridView>(find.byType(GridView)).padding,
        EdgeInsets.zero,
      );
      await tester.tap(find.byIcon(Icons.luggage_outlined));
      await tester.pump();
      expect(picked, 'travel');
      expect(tester.takeException(), isNull);
    });
  });
}
