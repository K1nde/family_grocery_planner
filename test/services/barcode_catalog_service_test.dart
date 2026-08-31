import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/services/kroger_product_service.dart';
import 'package:family_grocery_planner/features/items/services/open_food_facts_service.dart';
import 'package:family_grocery_planner/features/items/services/rapid_api_retail_service.dart';
import 'package:family_grocery_planner/features/items/services/walmart_product_service.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';

void main() {
  group('BarcodeProductInfo Model Tests', () {
    test('roundtrip serialization toMap and fromMap', () {
      const original = BarcodeProductInfo(
        barcode: '5449000000996',
        name: 'Coca-Cola Classic 330ml',
        brand: 'Coca-Cola',
        quantity: '330 ml',
        suggestedStore: StoreType.walmart,
        estimatedPrice: 1.99,
        imageUrl: 'https://example.com/coke.jpg',
        category: 'Beverages',
        source: 'Open Food Facts',
      );

      final map = original.toMap();
      expect(map['barcode'], '5449000000996');
      expect(map['suggestedStore'], 'walmart');
      expect(map['estimatedPrice'], 1.99);

      final restored = BarcodeProductInfo.fromMap(map);
      expect(restored.barcode, original.barcode);
      expect(restored.name, original.name);
      expect(restored.brand, original.brand);
      expect(restored.quantity, original.quantity);
      expect(restored.suggestedStore, StoreType.walmart);
      expect(restored.estimatedPrice, original.estimatedPrice);
      expect(restored.imageUrl, original.imageUrl);
      expect(restored.category, original.category);
    });
  });

  group('OpenFoodFactsService Tests', () {
    test('парсит валидный JSON ответ от Open Food Facts API', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('5449000000996')) {
          final jsonBody = jsonEncode({
            'status': 1,
            'product': {
              'product_name': 'Coca-Cola',
              'brands': 'Coca-Cola',
              'quantity': '330 ml',
              'image_url': 'https://images.openfoodfacts.org/coke.jpg',
              'categories': 'Beverages, Carbonated drinks',
              'stores': 'Walmart, Target',
            },
          });
          return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
        }
        return http.Response(jsonEncode({'status': 0}), 404);
      });

      final service = OpenFoodFactsService(client: mockClient);
      final info = await service.lookup('5449000000996');

      expect(info, isNotNull);
      expect(info!.name.contains('Coca-Cola'), isTrue);
      expect(info.name.contains('330 ml'), isTrue);
      expect(info.brand, 'Coca-Cola');
      expect(info.quantity, '330 ml');
      expect(info.imageUrl, 'https://images.openfoodfacts.org/coke.jpg');
      expect(info.suggestedStore, StoreType.walmart);
      expect(info.source, 'Walmart');
    });

    test('парсит общий товар без привязки к магазинам с source Open Food Facts', () async {
      final mockClient = MockClient((request) async {
        final jsonBody = jsonEncode({
          'status': 1,
          'product': {
            'product_name': 'Milka Alpine Milk',
            'brands': 'Milka',
            'quantity': '100 g',
            'image_url': 'https://images.openfoodfacts.org/milka.jpg',
            'categories': 'Snacks, Chocolates',
            'stores': 'Local Supermarket',
          },
        });
        return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
      });

      final service = OpenFoodFactsService(client: mockClient);
      final info = await service.lookup('7622210449283');

      expect(info, isNotNull);
      expect(info!.name.contains('Milka'), isTrue);
      expect(info.source, 'Open Food Facts');
    });

    test('возвращает null если товар не найден (status = 0 или 404)', () async {
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode({'status': 0}), 404);
      });

      final service = OpenFoodFactsService(client: mockClient);
      final info = await service.lookup('9999999999999');
      expect(info, isNull);
    });

    test('ищет товар и изображение по названию через searchByName', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('search.pl')) {
          final jsonBody = jsonEncode({
            'count': 1,
            'products': [
              {
                'product_name': 'Молоко 3.2%',
                'brands': 'Домик в деревне',
                'quantity': '930 мл',
                'image_url': 'https://images.openfoodfacts.org/milk.jpg',
                'categories': 'Молочные продукты',
                'code': '4600123456789',
              }
            ],
          });
          return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
        }
        return http.Response('Not found', 404);
      });

      final service = OpenFoodFactsService(client: mockClient);
      final info = await service.searchByName('молоко');

      expect(info, isNotNull);
      expect(info!.name, 'Молоко 3.2%');
      expect(info.imageUrl, 'https://images.openfoodfacts.org/milk.jpg');
      expect(info.brand, 'Домик в деревне');
      expect(info.source, 'Open Food Facts');
    });
  });

  group('KrogerProductService Tests', () {
    test('получает OAuth токен и парсит информацию о товаре с ценой', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('oauth2/token')) {
          return http.Response(
            jsonEncode({'access_token': 'mock_kroger_token', 'expires_in': 1800}),
            200,
          );
        }
        if (request.url.path.contains('products')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'description': 'Simple Truth Organic Whole Milk',
                  'brand': 'Simple Truth',
                  'categories': ['Dairy', 'Milk'],
                  'items': [
                    {
                      'size': '1 gal',
                      'price': {'regular': 4.99, 'promo': 3.99},
                    }
                  ],
                  'images': [
                    {
                      'sizes': [
                        {'size': 'large', 'url': 'https://kroger.com/milk_large.jpg'}
                      ]
                    }
                  ]
                }
              ]
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = KrogerProductService(
        client: mockClient,
        clientId: 'test_client_id',
        clientSecret: 'test_client_secret',
      );

      final info = await service.lookup('011110417004');
      expect(info, isNotNull);
      expect(info!.name, 'Simple Truth Organic Whole Milk');
      expect(info.brand, 'Simple Truth');
      expect(info.quantity, '1 gal');
      expect(info.estimatedPrice, 3.99); // promo price
      expect(info.suggestedStore, StoreType.kroger);
      expect(info.imageUrl, 'https://kroger.com/milk_large.jpg');
      expect(info.source, 'Kroger API');
    });

    test('возвращает null если ключи не заданы', () async {
      final service = KrogerProductService();
      final info = await service.lookup('011110417004');
      expect(info, isNull);
    });
  });

  group('WalmartProductService Tests', () {
    test('парсит ответ Walmart API при наличии ключа', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('items')) {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'name': 'Great Value Whole Vitamin D Milk, Gallon',
                  'salePrice': 3.86,
                  'brandName': 'Great Value',
                  'largeImage': 'https://walmart.com/milk.jpg',
                  'categoryNode': 'Food/Dairy',
                }
              ]
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = WalmartProductService(
        client: mockClient,
        apiKey: 'mock_wm_consumer_id',
      );

      final info = await service.lookup('078742351864');
      expect(info, isNotNull);
      expect(info!.name, 'Great Value Whole Vitamin D Milk, Gallon');
      expect(info.brand, 'Great Value');
      expect(info.estimatedPrice, 3.86);
      expect(info.suggestedStore, StoreType.walmart);
      expect(info.imageUrl, 'https://walmart.com/milk.jpg');
      expect(info.source, 'Walmart API');
    });

    test('парсит открытый UPC ответ с официальными фото Walmart и ценой (078742370033)', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('lookup')) {
          return http.Response(
            jsonEncode({
              'code': 'OK',
              'items': [
                {
                  'title': 'GREAT VALUE, CREAMY PEANUT BUTTER',
                  'brand': 'Great Value',
                  'size': '40 oz',
                  'category': 'Food Items > Dips & Spreads',
                  'lowest_recorded_price': 2.26,
                  'images': [
                    'https://i5.walmartimages.com/asr/56a8bcae-2b5b-4bc3-9fe1-93539f18f632_3.jpeg',
                  ],
                  'offers': [
                    {
                      'merchant': 'Wal-Mart.com',
                      'domain': 'walmart.com',
                      'price': 2.26,
                    }
                  ]
                }
              ]
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = WalmartProductService(client: mockClient);
      final info = await service.lookup('078742370033');

      expect(info, isNotNull);
      expect(info!.name, 'GREAT VALUE, CREAMY PEANUT BUTTER');
      expect(info.brand, 'Great Value');
      expect(info.quantity, '40 oz');
      expect(info.estimatedPrice, 2.26);
      expect(info.suggestedStore, StoreType.walmart);
      expect(info.imageUrl, 'https://i5.walmartimages.com/asr/56a8bcae-2b5b-4bc3-9fe1-93539f18f632_3.jpeg');
      expect(info.source, 'Walmart');
    });
  });

  group('BarcodeCatalogService Multi-Tier Lookup Tests', () {
    test('находит товар из встроенного демо-каталога', () async {
      final service = BarcodeCatalogService();
      final info = await service.lookupOnline('4600123456789');

      expect(info, isNotNull);
      expect(info!.name.contains('Молоко'), isTrue);
      expect(info.estimatedPrice, 89.0);
    });

    test('кеширует товар в оперативной памяти после первого поиска', () async {
      final service = BarcodeCatalogService();
      const custom = BarcodeProductInfo(
        barcode: '9991234567890',
        name: 'Кастомный йогурт',
        suggestedStore: StoreType.kroger,
        estimatedPrice: 65.0,
      );

      await service.saveCustomBarcode(custom);

      final fetched = await service.lookupOnline('9991234567890');
      expect(fetched, isNotNull);
      expect(fetched!.name, 'Кастомный йогурт');
      expect(fetched.estimatedPrice, 65.0);
      expect(fetched.suggestedStore, StoreType.kroger);
    });

    test('содержит список демонстрационных образцов штрихкодов', () {
      expect(BarcodeCatalogService.sampleBarcodes.isNotEmpty, isTrue);
      expect(BarcodeCatalogService.sampleBarcodes.length, greaterThanOrEqualTo(6));
    });

    test('находит изображение товара по названию из демо/кеша или Open Food Facts', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('search.pl')) {
          final jsonBody = jsonEncode({
            'count': 1,
            'products': [
              {
                'product_name': 'Ritter Sport Alpine Milk',
                'brands': 'Ritter Sport',
                'image_url': 'https://images.openfoodfacts.org/ritter.jpg',
                'code': '4000417011007',
              }
            ],
          });
          return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
        }
        return http.Response('Not found', 404);
      });

      final offService = OpenFoodFactsService(client: mockClient);
      final service = BarcodeCatalogService(openFoodFactsService: offService);

      final info = await service.searchByName('Ritter Sport');
      expect(info, isNotNull);
      expect(info!.imageUrl, isNotNull);
      expect(info.imageUrl!.isNotEmpty, isTrue);
    });

    test('отдает приоритет магазинам Walmart/Kroger перед Open Food Facts', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('search') && !request.url.path.contains('search.pl')) {
          final jsonBody = jsonEncode({
            'code': 'OK',
            'items': [
              {
                'title': 'Great Value Whole Vitamin D Milk',
                'brand': 'Great Value',
                'images': ['https://i5.walmartimages.com/milk.jpg'],
                'lowest_recorded_price': 3.86,
                'upc': '078742351864',
              }
            ],
          });
          return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
        }
        if (request.url.path.contains('search.pl')) {
          final jsonBody = jsonEncode({
            'count': 1,
            'products': [
              {
                'product_name': 'OFF Milk',
                'image_url': 'https://images.openfoodfacts.org/off_milk.jpg',
                'code': '123456789',
              }
            ],
          });
          return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
        }
        return http.Response('Not found', 404);
      });

      final walmartService = WalmartProductService(client: mockClient);
      final offService = OpenFoodFactsService(client: mockClient);
      final service = BarcodeCatalogService(
        walmartProductService: walmartService,
        openFoodFactsService: offService,
      );

      final info = await service.searchByName('Vitamin D Milk');
      expect(info, isNotNull);
      expect(info!.source, 'Walmart');
      expect(info.imageUrl, 'https://i5.walmartimages.com/milk.jpg');
    });

    test('товар Bounty Coconut & Milk в кеше не подставляется для запроса milk', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('search.pl')) {
          final jsonBody = jsonEncode({
            'count': 1,
            'products': [
              {
                'product_name': 'Whole Milk',
                'image_url': 'https://images.openfoodfacts.org/real_milk.jpg',
                'code': '111222333444',
              }
            ],
          });
          return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
        }
        return http.Response('Not found', 404);
      });

      final offService = OpenFoodFactsService(client: mockClient);
      final service = BarcodeCatalogService(openFoodFactsService: offService);

      // Сохраняем в кеш батончик Bounty Coconut & Milk
      const bountyInfo = BarcodeProductInfo(
        barcode: '5000159482931',
        name: 'Bounty Coconut & Milk Chocolate Bar',
        imageUrl: 'https://images.openfoodfacts.org/bounty.jpg',
        category: 'Snacks, Chocolates, Bars',
      );
      await service.saveCustomBarcode(bountyInfo);

      // 1. Поиск 'milk' НЕ должен возвращать Bounty, а возвращает настоящее молоко
      final milkInfo = await service.searchByName('milk');
      expect(milkInfo, isNotNull);
      expect(milkInfo!.name, isNot(contains('Bounty')));
      expect(milkInfo.imageUrl, isNotNull);
      expect(
        milkInfo.name.toLowerCase().contains('milk') ||
            milkInfo.name.toLowerCase().contains('молок'),
        isTrue,
      );

      // 2. Поиск 'bounty' или 'bounty coconut & milk' корректно возвращает Bounty
      final bountyFound = await service.searchByName('bounty coconut & milk');
      expect(bountyFound, isNotNull);
      expect(bountyFound!.name, contains('Bounty'));
      expect(bountyFound.imageUrl, 'https://images.openfoodfacts.org/bounty.jpg');
    });

    test('поиск молоко не сопоставляется с шоколадом Ritter Sport молочный', () {
      final scoreForMilk = ProductMatchScore.calculate(
        'молоко',
        'Шоколад Ritter Sport молочный с фундуком 100г',
      );
      expect(scoreForMilk, lessThan(0.50));

      final scoreForChocolate = ProductMatchScore.calculate(
        'шоколад',
        'Шоколад Ritter Sport молочный с фундуком 100г',
      );
      expect(scoreForChocolate, greaterThanOrEqualTo(0.70));
    });

    test('ProductMatchScore правильно ранжирует и штрафует нерелевантные категории', () {
      // Milk vs Bounty bar
      final bountyVsMilk = ProductMatchScore.calculate('milk', 'Bounty Coconut & Milk');
      expect(bountyVsMilk, lessThan(0.30));

      // Milk vs Whole Milk
      final wholeMilkVsMilk = ProductMatchScore.calculate('milk', 'Great Value Whole Milk');
      expect(wholeMilkVsMilk, greaterThanOrEqualTo(0.70));

      // Яблоко vs Яблоки свежие
      final appleVsApples = ProductMatchScore.calculate('яблоко', 'Яблоки свежие 1кг');
      expect(appleVsApples, greaterThanOrEqualTo(0.70));

      // Хлеб vs Хлеб Бородинский
      final breadVsBread = ProductMatchScore.calculate('хлеб', 'Хлеб Бородинский нарезка');
      expect(breadVsBread, greaterThanOrEqualTo(0.75));

      // Nestle Pure Life vs Nestlé Pure Life Purified Water (с акцентом é)
      final nestleScore = ProductMatchScore.calculate(
        'Nestle Pure Life',
        'Nestlé Pure Life Purified Water, 16.9 fl oz, 24 Pack',
      );
      expect(nestleScore, greaterThanOrEqualTo(0.80));
    });

    test('находит товар и изображение для Nestle Pure Life', () async {
      final service = BarcodeCatalogService();
      final info = await service.searchByName('Nestle Pure Life');
      expect(info, isNotNull);
      expect(info!.name.toLowerCase(), contains('nestle'));
      expect(info.name.toLowerCase(), contains('pure life'));
      expect(info.imageUrl, isNotNull);
      expect(info.imageUrl!.isNotEmpty, isTrue);
    });

    test('BarcodeCatalogService отдает приоритет RapidAPI при наличии ключа', () async {
      final mockRapidClient = MockClient((request) async {
        if (request.url.path.contains('search')) {
          final jsonBody = jsonEncode({
            'status': 'OK',
            'data': [
              {
                'product_title': 'Costco Kirkland Signature Organic Milk 3-Pack',
                'product_brand': 'Kirkland Signature',
                'product_photos': ['https://images.costco.com/milk_3pk.jpg'],
                'product_price': '\$11.99',
                'store_name': 'Costco',
                'product_barcode': '096619123456',
              }
            ],
          });
          return http.Response(jsonBody, 200);
        }
        return http.Response('Not found', 404);
      });

      final rapidService = RapidApiRetailService(
        client: mockRapidClient,
        apiKey: 'valid_test_key',
      );

      final service = BarcodeCatalogService(rapidApiService: rapidService);
      final product = await service.searchByName('Kirkland Signature Organic Milk');

      expect(product, isNotNull);
      expect(product!.name, contains('Costco Kirkland'));
      expect(product.imageUrl, 'https://images.costco.com/milk_3pk.jpg');
      expect(product.estimatedPrice, 11.99);
      expect(product.source, 'Costco');
    });

    test('находит товар по штрихкоду 0002800021580 из каталога Kroger', () async {
      final service = BarcodeCatalogService();
      final product13 = await service.lookupOnline('0002800021580');
      expect(product13, isNotNull);
      expect(product13!.name, contains('Nestle Toll House'));
      expect(product13.suggestedStore, StoreType.kroger);
      expect(product13.imageUrl, isNotNull);

      final product12 = await service.lookupOnline('028000215808');
      expect(product12, isNotNull);
      expect(product12!.name, contains('Nestle Toll House'));
    });

    test('находит товар Kroger Private Selection по 13-значному коду 0001111086864', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('0011110868640') || request.url.path.contains('011110868640')) {
          final jsonBody = jsonEncode({
            'status': 1,
            'product': {
              'product_name': 'Private selection, sea salt caramel chocolate chunk',
              'brands': 'Private Selection',
              'quantity': '38 g',
              'image_url': 'https://images.openfoodfacts.org/cookies.jpg',
              'categories': 'Biscuits',
              'stores': 'Kroger',
            },
          });
          return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
        }
        return http.Response('{"status": 0}', 404);
      });

      final offService = OpenFoodFactsService(client: mockClient);
      final service = BarcodeCatalogService(openFoodFactsService: offService);

      final product = await service.lookupOnline('0001111086864');
      expect(product, isNotNull);
      expect(product!.name, contains('Private selection'));
      expect(product.brand, 'Private Selection');
      expect(product.suggestedStore, StoreType.kroger);
    });
  });
}
