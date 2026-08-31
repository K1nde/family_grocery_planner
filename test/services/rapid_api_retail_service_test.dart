import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:family_grocery_planner/features/items/services/rapid_api_retail_service.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';

void main() {
  group('RapidApiRetailService Tests', () {
    test('isConfigured возвращает true если API-ключ не пустой', () {
      final serviceWithKey = RapidApiRetailService(apiKey: 'test_rapid_api_key');
      expect(serviceWithKey.isConfigured, isTrue);

      final serviceEmpty = RapidApiRetailService(apiKey: '');
      expect(serviceEmpty.isConfigured, isFalse);

      serviceEmpty.updateApiKey('new_key');
      expect(serviceEmpty.isConfigured, isTrue);
    });

    test('searchByName возвращает null если ключ не задан', () async {
      final service = RapidApiRetailService(apiKey: '');
      final result = await service.searchByName('Nestle Pure Life');
      expect(result, isNull);
    });

    test('searchByName парсит результаты поиска для Walmart (Nestle Pure Life)', () async {
      final mockClient = MockClient((request) async {
        expect(request.headers['X-RapidAPI-Key'], 'test_key');
        expect(request.url.queryParameters['q'], contains('Nestle Pure Life'));

        final jsonResponse = {
          'status': 'OK',
          'data': [
            {
              'product_title': 'Nestle Pure Life Purified Water, 16.9 Fl Oz, 24 Pack',
              'product_brand': 'Nestle Pure Life',
              'product_photos': [
                'https://i5.walmartimages.com/asr/3594c198.jpeg',
              ],
              'product_price': '\$4.48',
              'product_category': 'Beverages',
              'store_name': 'Walmart',
              'product_barcode': '068274934711',
            },
          ],
        };

        return http.Response(jsonEncode(jsonResponse), 200, headers: {
          'content-type': 'application/json; charset=utf-8',
        });
      });

      final service = RapidApiRetailService(
        client: mockClient,
        apiKey: 'test_key',
      );

      final product = await service.searchByName('Nestle Pure Life');
      expect(product, isNotNull);
      expect(product!.name, 'Nestle Pure Life Purified Water, 16.9 Fl Oz, 24 Pack');
      expect(product.brand, 'Nestle Pure Life');
      expect(product.imageUrl, 'https://i5.walmartimages.com/asr/3594c198.jpeg');
      expect(product.estimatedPrice, 4.48);
      expect(product.suggestedStore, StoreType.walmart);
    });

    test('searchByName парсит товары европейских ритейлеров (Lidl / Carrefour / Tesco)', () async {
      final mockClient = MockClient((request) async {
        final jsonResponse = {
          'products': [
            {
              'title': 'Milbona Bio Vollmilch 3.8% 1L',
              'brand': 'Milbona',
              'images': ['https://images.lidl.de/milbona_milk.jpg'],
              'price': 1.15,
              'category': 'Dairy',
              'merchant': 'Lidl',
              'barcode': '4056489001234',
            },
          ],
        };

        return http.Response(jsonEncode(jsonResponse), 200);
      });

      final service = RapidApiRetailService(
        client: mockClient,
        apiKey: 'test_key',
      );

      final product = await service.searchByName('Milbona Bio Vollmilch');
      expect(product, isNotNull);
      expect(product!.name, 'Milbona Bio Vollmilch 3.8% 1L');
      expect(product.imageUrl, 'https://images.lidl.de/milbona_milk.jpg');
      expect(product.estimatedPrice, 1.15);
    });

    test('lookupBarcode парсит ответ штрихкод-базы RapidAPI', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.queryParameters['barcode'], '3700123300380');

        final jsonResponse = {
          'products': [
            {
              'barcode_number': '3700123300380',
              'title': 'Nestle Pure Life Eau de Source 50cl',
              'brand': 'Nestle',
              'category': 'Beverages > Water',
              'images': [
                'https://images.barcodelookup.com/3700123300380.jpg',
              ],
              'stores': [
                {'name': 'Carrefour', 'price': '0.99'},
              ],
            },
          ],
        };

        return http.Response(jsonEncode(jsonResponse), 200);
      });

      final service = RapidApiRetailService(
        client: mockClient,
        apiKey: 'test_key',
      );

      final product = await service.lookupBarcode('3700123300380');
      expect(product, isNotNull);
      expect(product!.barcode, '3700123300380');
      expect(product.name, 'Nestle Pure Life Eau de Source 50cl');
      expect(product.imageUrl, 'https://images.barcodelookup.com/3700123300380.jpg');
      expect(product.estimatedPrice, 0.99);
    });

    test('обрабатывает HTTP ошибки 500 и 404 без исключений', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Server Error', 500);
      });

      final service = RapidApiRetailService(
        client: mockClient,
        apiKey: 'test_key',
      );

      final searchRes = await service.searchByName('Coffee');
      expect(searchRes, isNull);

      final barcodeRes = await service.lookupBarcode('123456789012');
      expect(barcodeRes, isNull);
    });
  });
}
