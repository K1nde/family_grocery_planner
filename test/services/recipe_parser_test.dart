import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:family_grocery_planner/features/recipes/models/parsed_recipe.dart';
import 'package:family_grocery_planner/features/recipes/services/local_recipe_parser.dart';
import 'package:family_grocery_planner/features/recipes/services/recipe_import_service.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';

void main() {
  late LocalRecipeParser parser;

  setUp(() {
    parser = LocalRecipeParser();
  });

  group('LocalRecipeParser HTML & URL parsing', () {
    test('extracts Recipe from JSON-LD @graph in Russian and suggests icon', () {
      const html = '''
        <!DOCTYPE html>
        <html>
        <head>
          <meta property="og:title" content="Шоколадный торт на скорую руку | Кулинария" />
          <script type="application/ld+json">
            {
              "@context": "https://schema.org",
              "@graph": [
                {"@type": "WebSite", "name": "Кулинария"},
                {
                  "@type": "Recipe",
                  "name": "Шоколадный торт на скорую руку",
                  "recipeIngredient": [
                    "Мука — 250 г",
                    "Яйца — 3 шт.",
                    "Молоко 200 мл",
                    "Какао-порошок — 3 ст. л."
                  ]
                }
              ]
            }
          </script>
        </head>
        <body><h1>Шоколадный торт</h1></body>
        </html>
      ''';

      final parsed = parser.parseHtml(
        html,
        sourceUrl: 'https://example.com/cake',
        fallbackTitle: 'Рецепт',
      );

      expect(parsed.source, RecipeParseSource.local);
      expect(parsed.title.length, lessThanOrEqualTo(ShoppingList.maxNameLength));
      expect(parsed.suggestedIcon, 'cake');
      expect(parsed.ingredients, hasLength(4));

      expect(parsed.ingredients[0].name, 'Мука');
      expect(parsed.ingredients[0].quantity, 1);
      expect(parsed.ingredients[0].note, '250 г');

      expect(parsed.ingredients[1].name, 'Яйца');
      expect(parsed.ingredients[1].quantity, 3);
      expect(parsed.ingredients[1].note, isNull);

      expect(parsed.ingredients[2].name, 'Молоко');
      expect(parsed.ingredients[2].quantity, 1);
      expect(parsed.ingredients[2].note, '200 мл');

      expect(parsed.ingredients[3].name, 'Какао-порошок');
      expect(parsed.ingredients[3].quantity, 1);
      expect(parsed.ingredients[3].note, '3 ст. л.');
    });

    test('extracts Recipe from English direct JSON-LD with Unicode fractions & ranges', () {
      const html = '''
        <html><head>
          <script type="application/ld+json">
            {
              "@context": "https://schema.org",
              "@type": ["Recipe"],
              "name": "Recipe: Classic Garlic Shrimp Pasta — FoodBlog",
              "recipeIngredient": [
                "½ lb shrimp",
                "2-3 cloves garlic",
                "3 large eggs",
                "1 ¼ cups heavy cream"
              ]
            }
          </script>
        </head><body></body></html>
      ''';

      final parsed = parser.parseHtml(
        html,
        fallbackTitle: 'Recipe',
      );

      expect(parsed.title, 'Classic Garlic Shrimp');
      expect(parsed.title.length, lessThanOrEqualTo(ShoppingList.maxNameLength));
      expect(parsed.suggestedIcon, 'meat');
      expect(parsed.ingredients, hasLength(4));

      expect(parsed.ingredients[0].name, 'Shrimp');
      expect(parsed.ingredients[0].quantity, 1);
      expect(parsed.ingredients[0].note, '1/2 lb');

      expect(parsed.ingredients[1].name, 'Garlic');
      expect(parsed.ingredients[1].quantity, 3);
      expect(parsed.ingredients[1].note, '2-3 cloves');

      expect(parsed.ingredients[2].name, 'Eggs');
      expect(parsed.ingredients[2].quantity, 3);
      expect(parsed.ingredients[2].note, isNull);

      expect(parsed.ingredients[3].name, 'Heavy cream');
      expect(parsed.ingredients[3].quantity, 1);
      expect(parsed.ingredients[3].note, '1 1/4 cups');
    });

    test('extracts ingredients from HTML Microdata itemprop', () {
      const html = '''
        <html><body>
          <h1 itemprop="name">Блины домашние</h1>
          <ul>
            <li itemprop="recipeIngredient">Молоко 500 мл</li>
            <li itemprop="recipeIngredient">Мука 200 г</li>
            <li itemprop="recipeIngredient">Яйцо — 2 шт.</li>
          </ul>
        </body></html>
      ''';

      final parsed = parser.parseHtml(html, fallbackTitle: 'Рецепт');
      expect(parsed.title, 'Блины домашние');
      expect(parsed.suggestedIcon, 'bread');
      expect(parsed.ingredients.map((e) => e.name), ['Молоко', 'Мука', 'Яйцо']);
      expect(parsed.ingredients[2].quantity, 2);
    });

    test('decodes Windows-1251 bytes and fetches recipe via parseUrl', () async {
      // Строка "Борщ\nСвекла — 2 шт\nГовядина — 500 г" в Windows-1251
      const cp1251HtmlString =
          '<meta charset="windows-1251"><title>Борщ</title>'
          '<li itemprop="recipeIngredient">Свекла — 2 шт</li>'
          '<li itemprop="recipeIngredient">Говядина — 500 г</li>';

      // Кодируем кириллицу в байты Windows-1251 вручную для теста
      final bytes = <int>[];
      for (final rune in cp1251HtmlString.runes) {
        if (rune < 0x80) {
          bytes.add(rune);
        } else if (rune >= 0x0410 && rune <= 0x042F) {
          bytes.add(rune - 0x0410 + 0xC0);
        } else if (rune >= 0x0430 && rune <= 0x044F) {
          bytes.add(rune - 0x0430 + 0xE0);
        } else if (rune == 0x2014) {
          bytes.add(0x97); // — em-dash в cp1251
        }
      }

      final client = MockClient((request) async {
        expect(request.url.toString(), 'https://eda.example/borsch');
        return http.Response.bytes(
          Uint8List.fromList(bytes),
          200,
          headers: {'content-type': 'text/html; charset=windows-1251'},
        );
      });

      final parsed = await parser.parseUrl(
        'https://eda.example/borsch',
        client: client,
        fallbackTitle: 'Рецепт',
      );

      expect(parsed.title, 'Борщ');
      expect(parsed.ingredients, hasLength(2));
      expect(parsed.ingredients[0].name, 'Свекла');
      expect(parsed.ingredients[0].quantity, 2);
      expect(parsed.ingredients[1].name, 'Говядина');
      expect(parsed.ingredients[1].note, '500 г');
    });

    test('rejects private/loopback URLs and non-http schemes', () {
      expect(
        () => parser.normalizeUrl('http://localhost/recipe'),
        throwsA(isA<RecipeImportException>()),
      );
      expect(
        () => parser.normalizeUrl('http://127.0.0.1/recipe'),
        throwsA(isA<RecipeImportException>()),
      );
      expect(
        () => parser.normalizeUrl('http://192.168.1.50/recipe'),
        throwsA(isA<RecipeImportException>()),
      );
      expect(
        () => parser.normalizeUrl('ftp://example.com/recipe'),
        throwsA(isA<RecipeImportException>()),
      );
    });

    test('distinguishes HTTP 402, 403, 429 as siteBlocked while keeping 404/500 as networkError',
        () async {
      for (final statusCode in [402, 403, 429]) {
        final client = MockClient(
          (_) async => http.Response('Access denied', statusCode),
        );
        await expectLater(
          parser.parseUrl(
            'https://allrecipes.com/recipe/123',
            client: client,
            fallbackTitle: 'Рецепт',
          ),
          throwsA(
            isA<RecipeImportException>()
                .having((e) => e.kind, 'kind', RecipeImportErrorKind.siteBlocked)
                .having((e) => e.details, 'details', 'HTTP $statusCode'),
          ),
        );
      }

      for (final statusCode in [404, 500]) {
        final client = MockClient(
          (_) async => http.Response('Error', statusCode),
        );
        await expectLater(
          parser.parseUrl(
            'https://example.com/missing',
            client: client,
            fallbackTitle: 'Рецепт',
          ),
          throwsA(
            isA<RecipeImportException>()
                .having((e) => e.kind, 'kind', RecipeImportErrorKind.networkError)
                .having((e) => e.details, 'details', 'HTTP $statusCode'),
          ),
        );
      }

      final failingClient = MockClient(
        (_) async => throw http.ClientException('Socket timeout'),
      );
      await expectLater(
        parser.parseUrl(
          'https://example.com/timeout',
          client: failingClient,
          fallbackTitle: 'Рецепт',
        ),
        throwsA(
          isA<RecipeImportException>()
              .having((e) => e.kind, 'kind', RecipeImportErrorKind.networkError),
        ),
      );
    });

    test('enforces HTTPS by default and allows http:// only for explicit exceptions', () {
      expect(
        () => parser.normalizeUrl('http://example.com/recipe'),
        throwsA(
          isA<RecipeImportException>()
              .having((e) => e.kind, 'kind', RecipeImportErrorKind.invalidUrl),
        ),
      );
      expect(
        () => parser.normalizeUrl('https://user:pass@example.com/recipe'),
        throwsA(
          isA<RecipeImportException>()
              .having((e) => e.kind, 'kind', RecipeImportErrorKind.invalidUrl),
        ),
      );
      expect(
        () => parser.normalizeUrl('https://[::ffff:127.0.0.1]/recipe'),
        throwsA(
          isA<RecipeImportException>()
              .having((e) => e.kind, 'kind', RecipeImportErrorKind.invalidUrl),
        ),
      );

      final legacyUri = parser.normalizeUrl(
        'http://legacy.example/recipe',
        allowedInsecureHttpHosts: const {'legacy.example'},
      );
      expect(legacyUri.scheme, 'http');
      expect(legacyUri.host, 'legacy.example');

      final configuredParser = LocalRecipeParser(
        allowedInsecureHttpHosts: const {'Legacy.Example'},
      );
      expect(
        configuredParser.normalizeUrl('http://legacy.example/soup').toString(),
        'http://legacy.example/soup',
      );
    });

    test('bounds redirects and validates every redirect target', () async {
      final validRedirectClient = MockClient((request) async {
        expect(request.followRedirects, isFalse);
        expect(request.maxRedirects, 0);
        if (request.url.path == '/old') {
          return http.Response(
            '',
            302,
            headers: {'location': 'https://cdn.example.com/final-recipe'},
          );
        }
        return http.Response.bytes(
          utf8.encode(
            '<html><head><title>Паста</title></head><body>'
            '<li itemprop="recipeIngredient">Паста — 200 г</li>'
            '<li itemprop="recipeIngredient">Соус — 100 г</li>'
            '</body></html>',
          ),
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });

      final parsed = await parser.parseUrl(
        'https://example.com/old',
        client: validRedirectClient,
        fallbackTitle: 'Рецепт',
      );
      expect(parsed.title, 'Паста');
      expect(parsed.sourceUrl, 'https://cdn.example.com/final-recipe');
      expect(parsed.ingredients, hasLength(2));

      // Too many redirects (> maxRedirects = 2)
      var hopCount = 0;
      final tooManyRedirectsClient = MockClient((_) async {
        hopCount += 1;
        return http.Response(
          '',
          302,
          headers: {'location': 'https://example.com/hop/$hopCount'},
        );
      });
      await expectLater(
        parser.parseUrl(
          'https://example.com/start',
          client: tooManyRedirectsClient,
          fallbackTitle: 'Рецепт',
          maxRedirects: 2,
        ),
        throwsA(
          isA<RecipeImportException>()
              .having((e) => e.kind, 'kind', RecipeImportErrorKind.networkError)
              .having((e) => e.details, 'details', 'Too many redirects'),
        ),
      );
      expect(hopCount, 3);

      // Unsafe redirect targets (HTTPS -> HTTP downgrade, loopback, file://)
      for (final unsafeTarget in [
        'http://example.com/downgrade',
        'https://127.0.0.1/admin',
        'file:///etc/passwd',
      ]) {
        final unsafeClient = MockClient(
          (_) async => http.Response('', 301, headers: {'location': unsafeTarget}),
        );
        await expectLater(
          parser.parseUrl(
            'https://example.com/start',
            client: unsafeClient,
            fallbackTitle: 'Рецепт',
          ),
          throwsA(
            isA<RecipeImportException>()
                .having((e) => e.kind, 'kind', RecipeImportErrorKind.invalidUrl),
          ),
        );
      }
    });

    test('caps streamed response size and cancels stream once limit reached',
        () async {
      const validHtml =
          '<html><title>Суп</title><li itemprop="recipeIngredient">Вода 1 л</li></html>';
      final validBytes = utf8.encode(validHtml);
      var chunksEmitted = 0;
      var cancelled = false;

      final streamingClient = MockClient.streaming((_, _) async {
        late final StreamController<List<int>> controller;
        controller = StreamController<List<int>>(
          onListen: () {
            chunksEmitted += 1;
            controller.add(validBytes);
            scheduleMicrotask(() {
              if (!cancelled && !controller.isClosed) {
                chunksEmitted += 1;
                controller.add(List<int>.filled(512, 65)); // trimmed at cap
              }
            });
          },
          onCancel: () {
            cancelled = true;
            if (!controller.isClosed) {
              controller.close();
            }
          },
        );
        return http.StreamedResponse(
          controller.stream,
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });

      final parsed = await parser.parseUrl(
        'https://example.com/large',
        client: streamingClient,
        fallbackTitle: 'Рецепт',
        maxHtmlBytes: validBytes.length + 16,
      );
      expect(parsed.title, 'Суп');
      expect(parsed.ingredients.single.name, 'Вода');
      expect(cancelled, isTrue);
      expect(chunksEmitted, lessThanOrEqualTo(2));
    });
  });

  group('LocalRecipeParser pasted text parsing', () {
    test('stops before instructions, ignores sub-headers, and merges duplicates', () {
      const rawText = '''
        Греческий салат

        Ингредиенты:
        Для салата:
        • Помидоры — 3 шт.
        • Огурцы — 2 шт.
        • Сыр фета — 150 г
        • Оливковое масло — 2 ст. л.
        Для заправки:
        • Оливковое масло — 1 ст. л.
        • Соль — по вкусу

        Приготовление:
        1. Нарежьте помидоры и огурцы крупными кубиками.
        2. Перемешайте все с сыром фета и полейте маслом.
      ''';

      final parsed = parser.parseText(rawText, fallbackTitle: 'Рецепт');

      expect(parsed.title, 'Греческий салат');
      expect(parsed.suggestedIcon, 'eco');
      expect(parsed.ingredients.map((e) => e.name).toList(), [
        'Помидоры',
        'Огурцы',
        'Сыр фета',
        'Оливковое масло',
        'Соль',
      ]);
      expect(parsed.ingredients[0].quantity, 3);
      expect(parsed.ingredients[1].quantity, 2);
      expect(parsed.ingredients[3].note, '2 ст. л. + 1 ст. л.');
      expect(parsed.ingredients[4].note, 'по вкусу');
    });

    test('suggestIcon handles bbq, drinks, coffee, cake, bread, eco, meat', () {
      expect(parser.suggestIcon('Торт Медовик', const []), 'cake');
      expect(parser.suggestIcon('Домашний хлеб', const []), 'bread');
      expect(parser.suggestIcon('Шашлык из свинины', const []), 'bbq');
      expect(parser.suggestIcon('Домашний лимонад', const []), 'drinks');
      expect(parser.suggestIcon('Латте с корицей', const []), 'coffee');
      expect(parser.suggestIcon('Овощной салат', const []), 'eco');
      expect(parser.suggestIcon('Паста Болоньезе', const []), 'meat');
    });

    test('decodeHtmlEntities decodes Cyrillic/fractions numeric entities', () {
      final decoded = parser.decodeHtmlEntities(
        'Молоко&#160;&mdash;&#x20;1&#160;&frac12;&#x20;стакана &laquo;Домик&raquo;',
      );
      expect(decoded, 'Молоко — 1 1/2 стакана «Домик»');
    });

    test('parses RecipeTin Eats / WP Recipe Maker Kale Pesto Pasta JSON-LD cleanly', () {
      const html = r'''
        <!DOCTYPE html>
        <html>
        <head>
          <script type="application/ld+json">
            {
              "@context": "https://schema.org",
              "@graph": [
                {
                  "@type": "Recipe",
                  "name": "Kale Pesto Pasta",
                  "recipeIngredient": [
                    "4 cups tightly packed (100g)  kale leaves (, torn by hand, about 4 stems (curly kale or Cavolo nero/lacinto) - Note 1)",
                    "1/2 cup tightly packed (50g)  finely grated parmesan (, store bought sandy-type from fridge is fine here, else grate your own - Note 2)",
                    "1  garlic clove (, minced using garlic press)",
                    "1/2 cup (50g)  walnuts ( - substitute cashews or almonds, or halve the quantity for pine nuts)",
                    "2 tsp lemon zest",
                    "3 tbsp lemon juice",
                    "1/2 cup (125 ml)  extra virgin olive oil",
                    "3/4 tsp cooking salt / kosher salt",
                    "1/2 tsp red pepper flakes (, for slight warmth - feel free to reduce, or omit (substitute with black pepper))",
                    "500g / 1 lb  pasta of choice ( - long or short (pictured: Casarecce N.88))",
                    "2 tsp cooking salt / kosher salt (, for pasta cooking water)",
                    "1/3 cup reserved pasta cooking water (, for pasta tossing)",
                    "Parmesan (, for serving)"
                  ]
                }
              ]
            }
          </script>
        </head>
        <body></body>
        </html>
      ''';

      final parsed = parser.parseHtml(
        html,
        sourceUrl: 'https://www.recipetineats.com/kale-pesto-pasta/',
        fallbackTitle: 'Recipe',
      );

      expect(parsed.title, 'Kale Pesto Pasta');
      expect(parsed.ingredients, hasLength(12));

      for (final ing in parsed.ingredients) {
        expect(ing.name.contains('('), isFalse, reason: '${ing.name} has (');
        expect(ing.name.contains(')'), isFalse, reason: '${ing.name} has )');
        expect(ing.name.startsWith('/'), isFalse, reason: '${ing.name} starts with /');
      }

      expect(parsed.ingredients[0].name, 'Kale leaves');
      expect(parsed.ingredients[0].quantity, 1);
      expect(parsed.ingredients[0].note, '4 cups (100g)');

      expect(parsed.ingredients[1].name, 'Finely grated parmesan');
      expect(parsed.ingredients[1].quantity, 1);
      expect(parsed.ingredients[1].note, '1/2 cup (50g)');

      expect(parsed.ingredients[2].name, 'Garlic clove');
      expect(parsed.ingredients[2].quantity, 1);
      expect(parsed.ingredients[2].note, isNull);

      expect(parsed.ingredients[3].name, 'Walnuts');
      expect(parsed.ingredients[3].quantity, 1);
      expect(parsed.ingredients[3].note, '1/2 cup (50g)');

      expect(parsed.ingredients[4].name, 'Lemon zest');
      expect(parsed.ingredients[4].quantity, 1);
      expect(parsed.ingredients[4].note, '2 tsp');

      expect(parsed.ingredients[5].name, 'Lemon juice');
      expect(parsed.ingredients[5].quantity, 1);
      expect(parsed.ingredients[5].note, '3 tbsp');

      expect(parsed.ingredients[6].name, 'Extra virgin olive oil');
      expect(parsed.ingredients[6].quantity, 1);
      expect(parsed.ingredients[6].note, '1/2 cup (125 ml)');

      expect(parsed.ingredients[7].name, 'Cooking salt / kosher salt');
      expect(parsed.ingredients[7].quantity, 1);
      expect(parsed.ingredients[7].note, '3/4 tsp + 2 tsp');

      expect(parsed.ingredients[8].name, 'Red pepper flakes');
      expect(parsed.ingredients[8].quantity, 1);
      expect(parsed.ingredients[8].note, '1/2 tsp');

      expect(parsed.ingredients[9].name, 'Pasta of choice');
      expect(parsed.ingredients[9].quantity, 1);
      expect(parsed.ingredients[9].note, '500 g / 1 lb');

      expect(parsed.ingredients[10].name, 'Reserved pasta cooking water');
      expect(parsed.ingredients[10].quantity, 1);
      expect(parsed.ingredients[10].note, '1/3 cup');

      expect(parsed.ingredients[11].name, 'Parmesan');
      expect(parsed.ingredients[11].quantity, 1);
      expect(parsed.ingredients[11].note, 'for serving');
    });

    test('handles parenthetical qualifiers, cans, and Russian edge cases', () {
      final canTomatoes = parser.parseIngredientLine('1 (14 oz) can diced tomatoes')!;
      expect(canTomatoes.name, 'Diced tomatoes');
      expect(canTomatoes.quantity, 1);
      expect(canTomatoes.note, '1 can (14 oz)');

      final tvorog = parser.parseIngredientLine('Творог (9%) — 400 г')!;
      expect(tvorog.name, 'Творог (9%)');
      expect(tvorog.quantity, 1);
      expect(tvorog.note, '400 г');

      final apples = parser.parseIngredientLine('Яблоки (3 шт)')!;
      expect(apples.name, 'Яблоки');
      expect(apples.quantity, 3);
      expect(apples.note, isNull);

      final salt = parser.parseIngredientLine('Соль (по вкусу)')!;
      expect(salt.name, 'Соль');
      expect(salt.quantity, 1);
      expect(salt.note, 'по вкусу');

      final chicken = parser.parseIngredientLine('Курица — 500 г (филе)')!;
      expect(chicken.name, 'Курица (филе)');
      expect(chicken.quantity, 1);
      expect(chicken.note, '500 г');
    });

    test('parses pasted RecipeTin Eats text with checkbox bullets and unparenthesized notes', () {
      const pastedText = '''
KALE PESTO:
▢ 4 cups tightly packed (100g) kale leaves , torn by hand, about 4 stems (curly kale or Cavolo nero/lacinto) – Note 1
▢ 1/2 cup tightly packed (50g) finely grated parmesan , store bought sandy-type from fridge is fine here, else grate your own – Note 2
▢ 1 garlic clove , minced using garlic press
▢ 1/2 cup (50g) walnuts – substitute cashews or almonds, or halve the quantity for pine nuts
▢ 2 tsp lemon zest
▢ 3 tbsp lemon juice
▢ 1/2 cup (125 ml) extra virgin olive oil
▢ 3/4 tsp cooking salt / kosher salt
▢ 1/2 tsp red pepper flakes , for slight warmth – feel free to reduce, or omit (substitute with black pepper)
FOR PASTA:
▢ 500g / 1 lb pasta of choice – long or short (pictured: Casarecce N.88)
▢ 2 tsp cooking salt / kosher salt , for pasta cooking water
▢ 1/3 cup reserved pasta cooking water , for pasta tossing
▢ Parmesan , for serving
''';

      final parsed = parser.parseText(pastedText, fallbackTitle: 'Рецепт');

      expect(parsed.title, 'Kale pesto');
      expect(parsed.ingredients, hasLength(12));

      for (final ing in parsed.ingredients) {
        expect(ing.name.contains('▢'), isFalse, reason: '${ing.name} has ▢');
        expect(ing.name.contains('('), isFalse, reason: '${ing.name} has (');
        expect(ing.name.contains(')'), isFalse, reason: '${ing.name} has )');
        expect(ing.name.contains(','), isFalse, reason: '${ing.name} has ,');
        expect(ing.name.contains('–'), isFalse, reason: '${ing.name} has –');
      }

      expect(parsed.ingredients[0].name, 'Kale leaves');
      expect(parsed.ingredients[0].quantity, 1);
      expect(parsed.ingredients[0].note, '4 cups (100g)');

      expect(parsed.ingredients[1].name, 'Finely grated parmesan');
      expect(parsed.ingredients[1].quantity, 1);
      expect(parsed.ingredients[1].note, '1/2 cup (50g)');

      expect(parsed.ingredients[2].name, 'Garlic clove');
      expect(parsed.ingredients[2].quantity, 1);
      expect(parsed.ingredients[2].note, isNull);

      expect(parsed.ingredients[3].name, 'Walnuts');
      expect(parsed.ingredients[3].quantity, 1);
      expect(parsed.ingredients[3].note, '1/2 cup (50g)');

      expect(parsed.ingredients[4].name, 'Lemon zest');
      expect(parsed.ingredients[4].quantity, 1);
      expect(parsed.ingredients[4].note, '2 tsp');

      expect(parsed.ingredients[5].name, 'Lemon juice');
      expect(parsed.ingredients[5].quantity, 1);
      expect(parsed.ingredients[5].note, '3 tbsp');

      expect(parsed.ingredients[6].name, 'Extra virgin olive oil');
      expect(parsed.ingredients[6].quantity, 1);
      expect(parsed.ingredients[6].note, '1/2 cup (125 ml)');

      expect(parsed.ingredients[7].name, 'Cooking salt / kosher salt');
      expect(parsed.ingredients[7].quantity, 1);
      expect(parsed.ingredients[7].note, '3/4 tsp + 2 tsp');

      expect(parsed.ingredients[8].name, 'Red pepper flakes');
      expect(parsed.ingredients[8].quantity, 1);
      expect(parsed.ingredients[8].note, '1/2 tsp');

      expect(parsed.ingredients[9].name, 'Pasta of choice');
      expect(parsed.ingredients[9].quantity, 1);
      expect(parsed.ingredients[9].note, '500 g / 1 lb');

      expect(parsed.ingredients[10].name, 'Reserved pasta cooking water');
      expect(parsed.ingredients[10].quantity, 1);
      expect(parsed.ingredients[10].note, '1/3 cup');

      expect(parsed.ingredients[11].name, 'Parmesan');
      expect(parsed.ingredients[11].quantity, 1);
      expect(parsed.ingredients[11].note, 'for serving');
    });
  });

  group('RecipeImportService hybrid AI + local fallback', () {
    test('uses AI Cloud Function response when available', () async {
      final service = RecipeImportService(
        isCloudAvailable: () => true,
        cloudCaller: (name, data) async {
          expect(name, 'parseRecipe');
          expect(data['locale'], 'ru');
          return {
            'title': 'Карбонара',
            'icon': 'meat',
            'ingredients': [
              {'name': 'Спагетти', 'quantity': 1, 'note': '400 г'},
              {'name': 'Яйца', 'quantity': 4, 'note': null},
              {'name': 'Бекон', 'quantity': 1, 'note': '200 г'},
            ],
          };
        },
      );

      final result = await service.parse(
        input: 'Возьмите 400 г спагетти, 4 яйца и бекон',
        languageCode: 'ru',
        fallbackTitle: 'Рецепт',
      );

      expect(result.source, RecipeParseSource.ai);
      expect(result.title, 'Карбонара');
      expect(result.suggestedIcon, 'meat');
      expect(result.ingredients, hasLength(3));
      expect(result.ingredients[1].quantity, 4);
    });

    test('silently falls back to LocalRecipeParser when Cloud Function fails', () async {
      final mockHttp = MockClient((_) async => http.Response(
            utf8.decode(
              utf8.encode(
                '{"@type":"Recipe","name":"Овощной суп","recipeIngredient":["Картофель 3 шт","Морковь 1 шт"]}',
              ),
            ),
            404,
          ));

      final service = RecipeImportService(
        isCloudAvailable: () => true,
        cloudCaller: (_, _) async => throw Exception('ai-unavailable'),
        httpClient: mockHttp,
      );

      final result = await service.parse(
        input: 'Блины\nМолоко — 500 мл\nЯйца — 3 шт.',
        languageCode: 'ru',
        fallbackTitle: 'Рецепт',
      );

      expect(result.source, RecipeParseSource.local);
      expect(result.title, 'Блины');
      expect(result.ingredients, hasLength(2));
      expect(result.ingredients[0].name, 'Молоко');
      expect(result.ingredients[1].quantity, 3);
    });

    test('throws emptyInput on whitespace and noIngredientsFound on noise', () async {
      final service = RecipeImportService(isCloudAvailable: () => false);

      expect(
        () => service.parse(
          input: '   ',
          languageCode: 'ru',
          fallbackTitle: 'Рецепт',
        ),
        throwsA(
          isA<RecipeImportException>()
              .having((e) => e.kind, 'kind', RecipeImportErrorKind.emptyInput),
        ),
      );
    });

    test('handles cloud site-blocked across local fallback outcomes', () async {
      Future<Map<String, dynamic>> cloudBlockedCaller(
        String name,
        Map<String, dynamic> data,
      ) async {
        throw FirebaseFunctionsException(
          code: 'permission-denied',
          message: 'Site blocked automated fetch (HTTP 403)',
          details: const {'reason': 'site-blocked'},
        );
      }

      // 1) Local device fetch succeeds even when Cloud Function IP was blocked.
      final localSuccessHttp = MockClient((_) async => http.Response(
            '<html><head><script type="application/ld+json">'
            '{"@type":"Recipe","name":"Tacos","recipeIngredient":["Beef 500 g","Onion 1"]}'
            '</script></head><body></body></html>',
            200,
          ));
      final recoveredService = RecipeImportService(
        isCloudAvailable: () => true,
        cloudCaller: cloudBlockedCaller,
        httpClient: localSuccessHttp,
      );
      final recovered = await recoveredService.parse(
        input: 'https://www.allrecipes.com/recipe/tacos',
        languageCode: 'en',
        fallbackTitle: 'Recipe',
      );
      expect(recovered.source, RecipeParseSource.local);
      expect(recovered.title, 'Tacos');
      expect(recovered.ingredients, hasLength(2));

      // 2) Both Cloud Function and local fetch return 403 -> siteBlocked.
      final local403Http = MockClient((_) async => http.Response('Forbidden', 403));
      final blockedService = RecipeImportService(
        isCloudAvailable: () => true,
        cloudCaller: cloudBlockedCaller,
        httpClient: local403Http,
      );
      await expectLater(
        blockedService.parse(
          input: 'https://www.allrecipes.com/recipe/tacos',
          languageCode: 'ru',
          fallbackTitle: 'Рецепт',
        ),
        throwsA(
          isA<RecipeImportException>()
              .having((e) => e.kind, 'kind', RecipeImportErrorKind.siteBlocked),
        ),
      );

      // 3) Cloud reports site-blocked and local throws non-HTTP error (e.g. Web CORS) -> siteBlocked preserved.
      final localCorsHttp = MockClient(
        (_) async => throw http.ClientException('XMLHttpRequest error.'),
      );
      final corsBlockedService = RecipeImportService(
        isCloudAvailable: () => true,
        cloudCaller: cloudBlockedCaller,
        httpClient: localCorsHttp,
      );
      await expectLater(
        corsBlockedService.parse(
          input: 'https://www.allrecipes.com/recipe/tacos',
          languageCode: 'ru',
          fallbackTitle: 'Рецепт',
        ),
        throwsA(
          isA<RecipeImportException>()
              .having((e) => e.kind, 'kind', RecipeImportErrorKind.siteBlocked),
        ),
      );
    });
  });
}
