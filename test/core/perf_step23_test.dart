import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/recipes/models/parsed_recipe.dart';
import 'package:family_grocery_planner/features/recipes/services/local_recipe_parser.dart';
import 'package:family_grocery_planner/features/recipes/services/recipe_import_service.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/item_form/item_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_properties_card.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_scanner_section.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_voice_section.dart';

class _TestStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const ['Walmart', 'Kroger'];
}

class _TestTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [
        ItemTag(id: 'tag_1', name: 'Dairy', colorValue: 0xFF337EA9),
      ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Step 23 ItemFormController ValueNotifier Isolation', () {
    test('keystrokes update only categoryInfoNotifier when category changes', () {
      final controller = ItemFormController();
      addTearDown(controller.dispose);

      var categoryNotifications = 0;
      var storeNotifications = 0;
      var tagNotifications = 0;
      var modeNotifications = 0;
      var voiceNotifications = 0;
      var scannerNotifications = 0;
      var imageNotifications = 0;

      controller.categoryInfoNotifier.addListener(() => categoryNotifications++);
      controller.storeSelectionNotifier.addListener(() => storeNotifications++);
      controller.selectedTagNotifier.addListener(() => tagNotifications++);
      controller.modeNotifier.addListener(() => modeNotifications++);
      controller.voiceStateNotifier.addListener(() => voiceNotifications++);
      controller.scannerStateNotifier.addListener(() => scannerNotifications++);
      controller.imageStateNotifier.addListener(() => imageNotifications++);

      // Unrecognized prefix -> stays in same fallback category -> 0 notifications.
      controller.nameController.text = 'Xz';
      expect(categoryNotifications, 0);

      // Recognized dairy keyword -> changes category -> ONLY categoryInfoNotifier fires.
      controller.nameController.text = 'Milk';
      expect(categoryNotifications, 1);
      expect(storeNotifications, 0);
      expect(tagNotifications, 0);
      expect(modeNotifications, 0);
      expect(voiceNotifications, 0);
      expect(scannerNotifications, 0);
      expect(imageNotifications, 0);

      // Typing a second string in the exact same category does NOT refire categoryInfoNotifier.
      controller.nameController.text = 'Молоко';
      expect(categoryNotifications, 1);

      // Store update fires ONLY storeSelectionNotifier.
      controller.setSelectedStoreName('Kroger');
      expect(storeNotifications, 1);
      expect(tagNotifications, 0);
      expect(modeNotifications, 0);
      expect(voiceNotifications, 0);

      // Tag update fires ONLY selectedTagNotifier.
      controller.setSelectedTag(
        const ItemTag(id: 'tag_1', name: 'Dairy', colorValue: 0xFF337EA9),
      );
      expect(tagNotifications, 1);
      expect(storeNotifications, 1);

      // Voice input updates voiceStateNotifier & voiceItemsCountNotifier without scanner/mode.
      controller.handleVoiceInput('2 молока и хлеб', triggerAi: false);
      expect(voiceNotifications, greaterThanOrEqualTo(1));
      expect(controller.voiceItemsCountNotifier.value, 2);
      expect(scannerNotifications, 0);
      expect(modeNotifications, 0);
    });

    testWidgets(
      'ItemFormScreen keeps ItemFormPropertiesCard unmounted from keystroke rebuilds and mounts sections via modeNotifier',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              familyRecentItemsStreamProvider('fam_1')
                  .overrideWith((ref) => Stream.value(const [])),
              customStoresProvider.overrideWith(_TestStoresNotifier.new),
              customTagsProvider.overrideWith(_TestTagsNotifier.new),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: ItemFormScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final propsElementBefore =
            tester.element(find.byType(ItemFormPropertiesCard));
        final propsStateBefore =
            tester.state(find.byType(ItemFormPropertiesCard));

        // Typing into the name field must keep the same Element/State cleanly without dirtying properties card.
        await tester.enterText(find.byType(TextFormField).first, 'Молоко');
        await tester.pump();

        expect(
          identical(
            tester.element(find.byType(ItemFormPropertiesCard)),
            propsElementBefore,
          ),
          isTrue,
        );
        expect(
          identical(
            tester.state(find.byType(ItemFormPropertiesCard)),
            propsStateBefore,
          ),
          isTrue,
        );
        expect(find.byType(ItemFormVoiceSection), findsNothing);
        expect(find.byType(ItemFormScannerSection), findsNothing);

        // Switching to Voice mode mounts ItemFormVoiceSection.
        await tester.tap(find.byIcon(Icons.mic_rounded).first);
        await tester.pump();
        expect(find.byType(ItemFormVoiceSection), findsOneWidget);
        expect(find.byType(ItemFormScannerSection), findsNothing);

        // Switching to Scan mode swaps cleanly to ItemFormScannerSection.
        await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded).first);
        await tester.pump();
        expect(find.byType(ItemFormScannerSection), findsOneWidget);
        expect(find.byType(ItemFormVoiceSection), findsNothing);
      },
    );
  });

  group('Step 23 LocalRecipeParser Isolate.run', () {
    test('parseHtmlAsync parses large JSON-LD document in worker isolate', () async {
      final parser = LocalRecipeParser(useIsolate: true);
      final padding = '<div>filler content</div>' * 4000;
      final largeHtml = '''
        <html>
          <head>
            <script type="application/ld+json">
              {
                "@type": "Recipe",
                "name": "Pancakes",
                "recipeIngredient": ["2 cups flour", "300 ml milk", "2 eggs"]
              }
            </script>
          </head>
          <body>$padding</body>
        </html>
      ''';

      final parsed = await parser.parseHtmlAsync(
        largeHtml,
        sourceUrl: 'https://example.com/pancakes',
        fallbackTitle: 'Recipe',
      );

      expect(parsed.title, 'Pancakes');
      expect(parsed.source, RecipeParseSource.local);
      expect(parsed.sourceUrl, 'https://example.com/pancakes');
      expect(parsed.ingredients.length, 3);
      expect(parsed.ingredients.map((e) => e.name), ['Flour', 'Milk', 'Eggs']);
    });

    test('parseTextAsync runs in isolate and propagates RecipeImportException', () async {
      final service = RecipeImportService(isCloudAvailable: () => false);
      final parsed = await service.parse(
        input: 'Борщ\nСвекла - 2 шт\nКапуста 300 г\nКартофель 4 шт',
        languageCode: 'ru',
        fallbackTitle: 'Рецепт',
      );
      expect(parsed.title, 'Борщ');
      expect(parsed.ingredients.length, 3);

      final parser = LocalRecipeParser(useIsolate: true);
      await expectLater(
        parser.parseTextAsync(
          'Ингредиенты:',
          fallbackTitle: 'Fallback',
        ),
        throwsA(
          isA<RecipeImportException>().having(
            (e) => e.kind,
            'kind',
            RecipeImportErrorKind.noIngredientsFound,
          ),
        ),
      );
    });

    test('parseUrl fetches via MockClient on main isolate and parses bytes in Isolate.run', () async {
      final mockClient = MockClient((request) async {
        const html = '''
          <html><head><title>Tom Yum</title></head><body>
            <h2>Ингредиенты:</h2>
            <ul>
              <li>Креветки - 400 г</li>
              <li>Кокосовое молоко 400 мл</li>
            </ul>
          </body></html>
        ''';
        return http.Response.bytes(
          utf8.encode(html),
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });

      final parser = LocalRecipeParser(
        httpClient: mockClient,
        useIsolate: true,
      );
      final parsed = await parser.parseUrl(
        'https://example.com/tomyum',
        fallbackTitle: 'Суп',
      );

      expect(parsed.title, 'Tom Yum');
      expect(parsed.ingredients.length, 2);
      expect(parsed.ingredients.first.name, 'Креветки');
    });
  });
}
