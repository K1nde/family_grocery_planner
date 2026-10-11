import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/services/kroger_product_service.dart';
import 'package:family_grocery_planner/features/items/services/open_food_facts_service.dart';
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
    });

    test('BarcodeCatalogService возвращает null если товар не найден (без синтетических товаров)', () async {
      final mockClient = MockClient((request) async {
        return http.Response('{"status": 0}', 404);
      });

      final offService = OpenFoodFactsService(client: mockClient);
      final walmartService = WalmartProductService(client: mockClient);
      final krogerService = KrogerProductService(client: mockClient);
      final service = BarcodeCatalogService(
        openFoodFactsService: offService,
        walmartProductService: walmartService,
        krogerProductService: krogerService,
      );

      final product = await service.lookupOnline('9999999999999');
      expect(product, isNull);
    });

    test('находит товар Kroger Private Selection по 13-значному коду 0001111086864', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('0001111086864') ||
            request.url.path.contains('0011110868640') ||
            request.url.path.contains('011110868640') ||
            request.url.path.contains('1111086864')) {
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
      expect(product!.name.toLowerCase(), contains('private selection'));
      expect(product.brand, 'Private Selection');
      expect(product.suggestedStore, StoreType.kroger);
    });
  });
}
