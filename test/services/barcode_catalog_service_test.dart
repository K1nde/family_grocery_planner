import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/services/barcode_local_cache.dart';
import 'package:family_grocery_planner/features/items/services/kroger_product_service.dart';
import 'package:family_grocery_planner/features/items/services/open_food_facts_service.dart';
import 'package:family_grocery_planner/features/items/services/walmart_product_service.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';

void main() {
  setUpAll(() {
    FakeFirebaseFirestore();
  });

  setUp(() {
    BarcodeCatalogService.clearMemoryCacheForTesting();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() {
    BarcodeCatalogService.clearMemoryCacheForTesting();
  });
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

    test('отдаёт приоритет уменьшенной миниатюре image_front_small_url вместо полноразмерной image_url', () async {
      final mockClient = MockClient((request) async {
        final jsonBody = jsonEncode({
          'status': 1,
          'product': {
            'product_name': 'Oat Milk',
            'image_url': 'https://images.openfoodfacts.org/oat_full.jpg',
            'image_front_small_url': 'https://images.openfoodfacts.org/oat_400.jpg',
          },
        });
        return http.Response(jsonBody, 200, headers: {'content-type': 'application/json'});
      });

      final service = OpenFoodFactsService(client: mockClient);
      final info = await service.lookup('7622210449283');

      expect(info, isNotNull);
      expect(info!.imageUrl, 'https://images.openfoodfacts.org/oat_400.jpg');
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
    test('получает данные официального Kroger API через серверный прокси', () async {
      final mockClient = MockClient((_) async => http.Response('Not Found', 404));

      final service = KrogerProductService(
        client: mockClient,
        isCloudAvailable: () => true,
        cloudCaller: (name, data) async {
          expect(name, 'lookupStoreBarcode');
          expect(data['provider'], 'kroger');
          expect(data['barcode'], '011110417004');
          return {
            'product': {
              'barcode': '011110417004',
              'name': 'Simple Truth Organic Whole Milk',
              'brand': 'Simple Truth',
              'quantity': '1 gal',
              'suggestedStore': 'kroger',
              'estimatedPrice': 3.99,
              'imageUrl': 'https://kroger.com/milk_large.jpg',
              'category': 'Dairy, Milk',
              'source': 'Kroger API',
            },
          };
        },
      );

      final info = await service.lookup('011110417004');
      expect(info, isNotNull);
      expect(info!.name, 'Simple Truth Organic Whole Milk');
      expect(info.brand, 'Simple Truth');
      expect(info.quantity, '1 gal');
      expect(info.estimatedPrice, 3.99);
      expect(info.suggestedStore, StoreType.kroger);
      expect(info.imageUrl, 'https://kroger.com/milk_large.jpg');
      expect(info.source, 'Kroger API');
    });

    test('возвращает null если облако недоступно и открытая база не нашла товар', () async {
      final mockClient = MockClient((_) async => http.Response('Not Found', 404));
      final service = KrogerProductService(
        client: mockClient,
        isCloudAvailable: () => false,
      );
      final info = await service.lookup('011110417004');
      expect(info, isNull);
    });
  });

  group('WalmartProductService Tests', () {
    test('получает данные официального Walmart API через серверный прокси', () async {
      final mockClient = MockClient((_) async => http.Response('Not Found', 404));

      final service = WalmartProductService(
        client: mockClient,
        isCloudAvailable: () => true,
        cloudCaller: (name, data) async {
          expect(name, 'lookupStoreBarcode');
          expect(data['provider'], 'walmart');
          expect(data['barcode'], '078742351864');
          return {
            'product': {
              'barcode': '078742351864',
              'name': 'Great Value Whole Vitamin D Milk, Gallon',
              'brand': 'Great Value',
              'suggestedStore': 'walmart',
              'estimatedPrice': 3.86,
              'imageUrl': 'https://walmart.com/milk.jpg',
              'category': 'Food/Dairy',
              'source': 'Walmart API',
            },
          };
        },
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

    test('повторяет временные сбои 503/429 и FirebaseFunctionsException unavailable', () async {
      var offCalls = 0;
      final offClient = MockClient((_) async {
        offCalls++;
        if (offCalls == 1) {
          return http.Response('Service Unavailable', 503);
        }
        return http.Response(
          jsonEncode({
            'status': 1,
            'product': {'product_name': 'Retry Yogurt'},
          }),
          200,
        );
      });
      final offInfo = await OpenFoodFactsService(
        client: offClient,
        sleep: (_) async {},
      ).lookup('555555555555', expandVariants: false);
      expect(offCalls, 2);
      expect(offInfo?.name, 'Retry Yogurt');

      var walmartCalls = 0;
      final walmartClient = MockClient((_) async {
        walmartCalls++;
        if (walmartCalls == 1) {
          return http.Response('Too Many Requests', 429);
        }
        return http.Response(
          jsonEncode({
            'items': [
              {'title': 'Great Value Oats'},
            ],
          }),
          200,
        );
      });
      final walmartInfo = await WalmartProductService(
        client: walmartClient,
        isCloudAvailable: () => false,
        sleep: (_) async {},
      ).lookup('666666666666');
      expect(walmartCalls, 2);
      expect(walmartInfo?.name, 'Great Value Oats');

      var krogerCloudCalls = 0;
      final krogerInfo = await KrogerProductService(
        client: MockClient((_) async => http.Response('{}', 404)),
        isCloudAvailable: () => true,
        sleep: (_) async {},
        cloudCaller: (_, _) async {
          krogerCloudCalls++;
          if (krogerCloudCalls == 1) {
            throw FirebaseFunctionsException(
              message: 'Temporary unavailable',
              code: 'unavailable',
            );
          }
          return {
            'product': {
              'barcode': '777777777777',
              'name': 'Simple Truth Almonds',
              'suggestedStore': 'kroger',
              'source': 'Kroger API',
            },
          };
        },
      ).lookup('777777777777');
      expect(krogerCloudCalls, 2);
      expect(krogerInfo?.name, 'Simple Truth Almonds');
    });

    test('кэширует результаты на устройстве и в Firestore и работает офлайн после перезапуска', () async {
      final fakeFirestore = FakeFirebaseFirestore();
      var onlineCalls = 0;
      final onlineClient = MockClient((_) async {
        onlineCalls++;
        return http.Response(
          jsonEncode({
            'status': 1,
            'product': {
              'product_name': 'Greek Yogurt',
              'brands': 'Chobani',
            },
          }),
          200,
        );
      });

      final localCache = BarcodeLocalCache();
      final onlineService = BarcodeCatalogService(
        openFoodFactsService: OpenFoodFactsService(
          client: onlineClient,
          sleep: (_) async {},
        ),
        walmartProductService: WalmartProductService(
          client: MockClient((_) async => http.Response('{}', 404)),
          isCloudAvailable: () => false,
          sleep: (_) async {},
        ),
        krogerProductService: KrogerProductService(
          client: MockClient((_) async => http.Response('{}', 404)),
          isCloudAvailable: () => false,
          sleep: (_) async {},
        ),
        localCache: localCache,
      );

      final first = await onlineService.lookupOnline(
        '888888888888',
        firestore: fakeFirestore,
        familyId: 'fam_offline',
      );
      expect(first, isNotNull);
      expect(first!.name, contains('Greek Yogurt'));
      expect(onlineCalls, 1);

      // Wait briefly for fire-and-forget Firestore write to settle.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final firestoreSnap = await fakeFirestore
          .collection('families')
          .doc('fam_offline')
          .collection('barcode_cache')
          .doc('888888888888')
          .get();
      expect(firestoreSnap.exists, isTrue);

      // Simulate restart + offline HTTP failure.
      BarcodeCatalogService.clearMemoryCacheForTesting();
      var offlineHttpCalls = 0;
      final offlineService = BarcodeCatalogService(
        openFoodFactsService: OpenFoodFactsService(
          client: MockClient((_) async {
            offlineHttpCalls++;
            return http.Response('offline', 503);
          }),
          sleep: (_) async {},
        ),
        walmartProductService: WalmartProductService(
          client: MockClient((_) async {
            offlineHttpCalls++;
            return http.Response('offline', 503);
          }),
          isCloudAvailable: () => false,
          sleep: (_) async {},
        ),
        krogerProductService: KrogerProductService(
          client: MockClient((_) async {
            offlineHttpCalls++;
            return http.Response('offline', 503);
          }),
          isCloudAvailable: () => false,
          sleep: (_) async {},
        ),
        localCache: BarcodeLocalCache(),
      );

      final fromLocal = await offlineService.lookupOnline('888888888888');
      expect(fromLocal, isNotNull);
      expect(fromLocal!.name, contains('Greek Yogurt'));
      expect(offlineHttpCalls, 0);

      // Clear both memory & local caches to verify Firestore family cache fallback.
      BarcodeCatalogService.clearMemoryCacheForTesting();
      await BarcodeLocalCache().clear();
      final fromFirestore = await offlineService.lookupOnline(
        '888888888888',
        firestore: fakeFirestore,
        familyId: 'fam_offline',
      );
      expect(fromFirestore, isNotNull);
      expect(fromFirestore!.name, contains('Greek Yogurt'));
      expect(offlineHttpCalls, 0);
    });

    test(
      'запрашивает api.upcitemdb.com не более одного раза на код без дубля из KrogerProductService',
      () async {
        var upcDbCalls = 0;
        final sharedClient = MockClient((request) async {
          if (request.url.host == 'api.upcitemdb.com') {
            upcDbCalls++;
            return http.Response(
              jsonEncode({
                'code': 'OK',
                'items': [
                  {
                    'title': 'Simple Truth Organic Oat Milk',
                    'brand': 'Simple Truth',
                    'category': 'Dairy',
                    'offers': [
                      {
                        'merchant': 'Kroger.com',
                        'domain': 'kroger.com',
                        'price': 4.29,
                      },
                    ],
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{"status": 0}', 404);
        });

        final service = BarcodeCatalogService(
          openFoodFactsService: OpenFoodFactsService(
            client: MockClient((_) async => http.Response('{"status": 0}', 404)),
            sleep: (_) async {},
          ),
          walmartProductService: WalmartProductService(
            client: sharedClient,
            isCloudAvailable: () => false,
            sleep: (_) async {},
          ),
          krogerProductService: KrogerProductService(
            client: sharedClient,
            isCloudAvailable: () => false,
            sleep: (_) async {},
          ),
        );

        final found = await service.lookupOnline(
          '011110417004',
          preferredStore: StoreType.kroger,
        );

        expect(upcDbCalls, 1);
        expect(found, isNotNull);
        expect(found!.name, 'Simple Truth Organic Oat Milk');
        expect(found.suggestedStore, StoreType.kroger);
        expect(found.source, 'Kroger');
        expect(found.estimatedPrice, 4.29);
      },
    );
  });
}
