import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/components/buttons/springy_button.dart';
import 'package:family_grocery_planner/ui/screens/auth/verify_email_code_screen.dart';
import 'package:family_grocery_planner/ui/screens/item_form/item_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/store_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/tag_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/archived_lists_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';

class _ConfigurableStoresNotifier extends CustomStoresNotifier {
  _ConfigurableStoresNotifier({
    this.initialStores = const ['Пятёрочка'],
    this.throwOnRename = false,
  });

  final List<String> initialStores;
  final bool throwOnRename;
  final List<String> deletedStores = <String>[];
  int renameCalls = 0;

  @override
  List<String> build() => initialStores;

  @override
  Future<void> renameStore({
    required String oldName,
    required String newName,
    String? newIconName,
    String? newCustomImagePath,
    bool clearCustomImage = false,
  }) async {
    renameCalls++;
    if (throwOnRename) {
      throw Exception('save failed');
    }
    state = [
      for (final s in state) s == oldName ? newName : s,
    ];
  }

  @override
  Future<void> deleteStore(String name) async {
    deletedStores.add(name);
    state = state.where((s) => s != name).toList();
  }
}

class _ConfigurableTagsNotifier extends CustomTagsNotifier {
  _ConfigurableTagsNotifier({
    this.initialTags = const [
      ItemTag(id: 'tag_1', name: 'Молочка', colorValue: 0xFF337EA9),
    ],
    this.throwOnUpdate = false,
  });

  final List<ItemTag> initialTags;
  final bool throwOnUpdate;
  final List<String> deletedTagIds = <String>[];
  int updateCalls = 0;

  @override
  List<ItemTag> build() => initialTags;

  @override
  Future<void> updateTag(ItemTag updatedTag) async {
    updateCalls++;
    if (throwOnUpdate) {
      throw Exception('update failed');
    }
    state = [
      for (final t in state) t.id == updatedTag.id ? updatedTag : t,
    ];
  }

  @override
  Future<void> deleteTag(String tagId) async {
    deletedTagIds.add(tagId);
    state = state.where((t) => t.id != tagId).toList();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapApp(Widget child, {List<dynamic> overrides = const []}) {
    return ProviderScope(
      key: UniqueKey(),
      overrides: overrides.cast(),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        home: child,
      ),
    );
  }

  group('Step 18 UX, a11y, forms & localization regressions', () {
    testWidgets(
      'SmartActionDock action buttons expose Tooltip and >=44x44 touch targets',
      (tester) async {
        final controller = TextEditingController(text: 'Молоко');
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          wrapApp(
            overrides: [
              customStoresProvider.overrideWith(_ConfigurableStoresNotifier.new),
              customTagsProvider.overrideWith(_ConfigurableTagsNotifier.new),
            ],
            Scaffold(
              body: Stack(
                children: [
                  const SizedBox.expand(),
                  SmartActionDock(
                    controller: controller,
                    focusNode: focusNode,
                    hasInlineText: true,
                    isInlineAddFocused: true,
                    quickQuantity: 1,
                    quickStoreName: null,
                    quickTag: null,
                    onQuantityChanged: (_) {},
                    onStoreChanged: (_) {},
                    onTagChanged: (_) {},
                    onQuickAdd: (_) {},
                    onOpenFullForm: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Tooltip), findsAtLeastNWidgets(3));

        final addIconBox = tester.getSize(
          find.ancestor(
            of: find.byIcon(Icons.add_rounded),
            matching: find.byType(SizedBox),
          ).first,
        );
        expect(addIconBox.width, greaterThanOrEqualTo(44));
        expect(addIconBox.height, greaterThanOrEqualTo(44));

        final submitSize = tester.getSize(
          find.ancestor(
            of: find.byIcon(Icons.arrow_upward_rounded),
            matching: find.byType(SpringyButton),
          ),
        );
        expect(submitSize.width, greaterThanOrEqualTo(44));
        expect(submitSize.height, greaterThanOrEqualTo(44));

        final openFullFormSize = tester.getSize(
          find.ancestor(
            of: find.byIcon(Icons.open_in_full_rounded),
            matching: find.byType(SpringyButton),
          ),
        );
        expect(openFullFormSize.width, greaterThanOrEqualTo(44));
        expect(openFullFormSize.height, greaterThanOrEqualTo(44));
      },
    );

    testWidgets(
      'StoreFormScreen accepts >8 chars up to 24, resets _isSaving on error, and deletes on confirm',
      (tester) async {
        final failingStores = _ConfigurableStoresNotifier(
          initialStores: const ['Пятёрочка'],
          throwOnRename: true,
        );
        final workingStores = _ConfigurableStoresNotifier(
          initialStores: const ['Пятёрочка'],
        );

        await tester.pumpWidget(
          wrapApp(
            overrides: [
              customStoresProvider.overrideWith(() => failingStores),
            ],
            StoreFormScreen(
              initialStore: AppStore.custom('Пятёрочка'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Поддерживается > 8 символов ('Пятёрочка' = 9 символов) и maxLength == 24
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.maxLength, 24);
        expect(field.controller?.text, 'Пятёрочка');

        // Ошибка сохранения не оставляет кнопку заблокированной (_isSaving сбрасывается в finally)
        final saveButton = find.byType(SpringyButton).last;
        await tester.tap(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pumpAndSettle();
        expect(failingStores.renameCalls, 2);

        // В режиме редактирования есть кнопка Delete с диалогом подтверждения
        await tester.pumpWidget(
          wrapApp(
            overrides: [
              customStoresProvider.overrideWith(() => workingStores),
            ],
            StoreFormScreen(
              initialStore: AppStore.custom('Пятёрочка'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final deleteIcon = find.byIcon(Icons.delete_outline_rounded);
        expect(deleteIcon, findsOneWidget);
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Удалить').last);
        await tester.pumpAndSettle();
        expect(workingStores.deletedStores, ['Пятёрочка']);
      },
    );

    testWidgets(
      'TagFormScreen resets _isSaving on error and deletes tag on confirm',
      (tester) async {
        final failingTags = _ConfigurableTagsNotifier(throwOnUpdate: true);
        final workingTags = _ConfigurableTagsNotifier();
        const tag = ItemTag(id: 'tag_1', name: 'Молочка', colorValue: 0xFF337EA9);

        await tester.pumpWidget(
          wrapApp(
            overrides: [
              customTagsProvider.overrideWith(() => failingTags),
            ],
            const TagFormScreen(initialTag: tag),
          ),
        );
        await tester.pumpAndSettle();

        final saveButton = find.byType(SpringyButton).last;
        await tester.tap(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pumpAndSettle();
        expect(failingTags.updateCalls, 2);

        await tester.pumpWidget(
          wrapApp(
            overrides: [
              customTagsProvider.overrideWith(() => workingTags),
            ],
            const TagFormScreen(initialTag: tag),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.delete_outline_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Удалить').last);
        await tester.pumpAndSettle();
        expect(workingTags.deletedTagIds, ['tag_1']);
      },
    );

    testWidgets(
      'ItemFormScreen editing mode exposes Delete action and invokes onDelete on confirm',
      (tester) async {
        var deleteCalled = false;
        final item = ShoppingItem(
          id: 'item_1',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Сыр Пармезан',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'Алекс',
          updatedAt: DateTime(2026, 6, 15),
        );

        await tester.pumpWidget(
          wrapApp(
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              customStoresProvider.overrideWith(_ConfigurableStoresNotifier.new),
              customTagsProvider.overrideWith(_ConfigurableTagsNotifier.new),
            ],
            ItemFormScreen(
              item: item,
              onDelete: () => deleteCalled = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final deleteIcon = find.byIcon(Icons.delete_outline_rounded);
        expect(deleteIcon, findsOneWidget);

        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Удалить').last);
        await tester.pumpAndSettle();

        expect(deleteCalled, isTrue);
      },
    );

    testWidgets(
      'VerifyEmailCodeScreen uses AutofillHints.oneTimeCode, >=44px close target, and shows inline error on <6 digits',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            const VerifyEmailCodeScreen(initialEmail: 'alex@example.com'),
          ),
        );
        await tester.pump();

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.autofillHints, contains(AutofillHints.oneTimeCode));

        final closeBtnSize = tester.getSize(
          find.ancestor(
            of: find.byIcon(Icons.arrow_back_ios_new_rounded),
            matching: find.byType(IconButton),
          ),
        );
        expect(closeBtnSize.width, greaterThanOrEqualTo(44));
        expect(closeBtnSize.height, greaterThanOrEqualTo(44));

        // Нажатие Verify при <6 цифрах показывает inline-ошибку вместо молчаливого возврата
        await tester.tap(find.text('Подтвердить и продолжить'));
        await tester.pump();

        expect(find.text('Введите 6-значный код'), findsNWidgets(2));
      },
    );

    testWidgets(
      'ArchivedListsScreen renders ErrorState with Retry button on stream error',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              shoppingListsStreamProvider.overrideWith(
                (ref, familyId) => Stream.error(Exception('network down')),
              ),
            ],
            const ArchivedListsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Что-то пошло не так'), findsOneWidget);
        expect(find.text('Повторить'), findsOneWidget);
      },
    );

    test('EN/RU localization plural forms render grammatically', () async {
      final l10nEn =
          await AppLocalizations.delegate.load(const Locale('en'));
      final l10nRu =
          await AppLocalizations.delegate.load(const Locale('ru'));

      expect(l10nEn.statsFamilyContributionItems(1), '1 item');
      expect(l10nEn.statsFamilyContributionItems(2), '2 items');
      expect(l10nRu.itemsAddedCount(1), 'Добавлен 1 товар');
      expect(l10nRu.itemsAddedCount(2), 'Добавлено 2 товара');
      expect(l10nRu.itemsAddedCount(5), 'Добавлено 5 товаров');
    });
  });
}
