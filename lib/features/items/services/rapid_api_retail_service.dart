import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../ui/components/fields/store_selector.dart';
import 'barcode_catalog_service.dart';

/// Универсальный розничный сервис для поиска товаров и штрихкодов через RapidAPI.com.
/// Поддерживает глобальные торговые сети:
/// Walmart, Costco, Schwarz Gruppe (Lidl, Kaufland), Kroger, Aldi,
/// Ahold Delhaize (Albert Heijn), Carrefour, Tesco, Albertsons, Edeka.
class RapidApiRetailService {
  RapidApiRetailService({
    http.Client? client,
    String? apiKey,
    String? searchHost,
    String? barcodeHost,
  })  : _client = client ?? http.Client(),
        _apiKey = apiKey ??
            const String.fromEnvironment('RAPID_API_KEY', defaultValue: ''),
        _searchHost = searchHost ?? 'real-time-product-search.p.rapidapi.com',
        _barcodeHost = barcodeHost ?? 'barcode-lookup.p.rapidapi.com';

  final http.Client _client;
  String _apiKey;
  final String _searchHost;
  final String _barcodeHost;
  bool _barcodeHostDisabled = false;

  /// Проверяет, настроен ли API-ключ RapidAPI
  bool get isConfigured => _apiKey.trim().isNotEmpty;

  /// Позволяет динамически установить или обновить API-ключ в рантайме
  void updateApiKey(String key) {
    _apiKey = key.trim();
    _barcodeHostDisabled = false;
    debugPrint('🔑 [RapidAPI] API Key updated. Configured: $isConfigured');
  }

  /// 1. Пайплайн поиска по названию товара (текст или голос)
  Future<BarcodeProductInfo?> searchByName(
    String productName, {
    StoreType? preferredStore,
    String countryCode = 'us',
  }) async {
    final cleanQuery = productName.trim();
    if (cleanQuery.isEmpty || cleanQuery.length < 2) return null;
    if (!isConfigured) {
      debugPrint('ℹ️ [RapidAPI] Key is empty/not configured. Skipping RapidAPI search.');
      return null;
    }

    final isNumericQuery = RegExp(r'^\d+$').hasMatch(cleanQuery);
    final storeFilter =
        isNumericQuery ? '' : _resolveStoreQuery(preferredStore);
    final queryWithStore =
        storeFilter.isNotEmpty ? '$cleanQuery $storeFilter' : cleanQuery;

    try {
      final url = Uri.https(
        _searchHost,
        '/search',
        {
          'q': queryWithStore,
          'country': countryCode,
          'language': 'en',
          'limit': '10',
        },
      );

      debugPrint('🔍 [RapidAPI] Searching: "$queryWithStore" on $_searchHost...');

      final response = await _client.get(
        url,
        headers: {
          'X-RapidAPI-Key': _apiKey,
          'X-RapidAPI-Host': _searchHost,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 7));

      debugPrint('📡 [RapidAPI] Response Status: ${response.statusCode}');

      if (response.statusCode != 200) {
        if (response.statusCode == 401 || response.statusCode == 403) {
          debugPrint('⚠️ [RapidAPI] Auth error (${response.statusCode}): verify key and API subscription on rapidapi.com');
        }
        return null;
      }

      final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;

      final dynamic data = decoded['data'] ?? decoded['products'] ?? decoded['items'] ?? decoded['result'];
      final List items = data is List ? data : [];
      if (items.isEmpty) return null;

      BarcodeProductInfo? bestMatch;
      double bestScore = 0.0;

      for (final rawItem in items) {
        if (rawItem is! Map<String, dynamic>) continue;

        final title = (rawItem['product_title'] ??
                rawItem['title'] ??
                rawItem['name'] ??
                rawItem['product_name'])
            ?.toString()
            .trim();
        if (title == null || title.isEmpty) continue;

        final imageUrl = _extractImageUrl(rawItem);
        if (imageUrl == null || imageUrl.isEmpty) continue;

        final brand = (rawItem['product_brand'] ??
                rawItem['brand'] ??
                rawItem['manufacturer'])
            ?.toString()
            .trim();

        final category = (rawItem['product_category'] ??
                rawItem['category'] ??
                rawItem['department'])
            ?.toString()
            .trim();

        final price = _extractPrice(rawItem);
        final barcode = (rawItem['product_barcode'] ??
                rawItem['barcode'] ??
                rawItem['upc'] ??
                rawItem['ean'] ??
                rawItem['product_id'])
            ?.toString()
            .trim();

        final storeName = (rawItem['store_name'] ??
                rawItem['merchant'] ??
                rawItem['seller'] ??
                rawItem['source'])
            ?.toString()
            .trim();

        final candidate = BarcodeProductInfo(
          barcode: barcode != null && barcode.isNotEmpty
              ? barcode
              : (isNumericQuery ? cleanQuery : 'rapid_${title.hashCode.abs()}'),
          name: title,
          brand: brand,
          quantity: _extractQuantity(rawItem, title),
          suggestedStore: preferredStore ?? _inferStore(storeName, title),
          estimatedPrice: price,
          imageUrl: imageUrl,
          category: category,
          source: storeName != null && storeName.isNotEmpty
              ? storeName
              : 'RapidAPI Retail',
        );

        // Если запрос был штрихкодом (цифрами), возвращаем первый валидный товар от поискового движка
        if (isNumericQuery) {
          return candidate;
        }

        final score = ProductMatchScore.calculate(
          cleanQuery,
          candidate.name,
          category: candidate.category,
        );

        if (score >= 0.85) {
          return candidate;
        }

        if (score > bestScore && score >= 0.50) {
          bestScore = score;
          bestMatch = candidate;
        }
      }

      return bestMatch;
    } catch (_) {
      return null;
    }
  }

  /// 2. Пайплайн поиска по штрихкоду (сканирование камерой)
  Future<BarcodeProductInfo?> lookupBarcode(String barcode) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;
    if (!isConfigured) {
      debugPrint('ℹ️ [RapidAPI] Key is empty/not configured. Skipping barcode lookup.');
      return null;
    }

    // 1. Пробуем прямой поиск в Barcode Database API (только если хост не отключен из-за 403)
    if (!_barcodeHostDisabled) {
      try {
        debugPrint('📷 [RapidAPI] Looking up barcode: $cleanCode...');
        final url = Uri.https(
          _barcodeHost,
          '/v3/products',
          {'barcode': cleanCode},
        );

        final response = await _client.get(
          url,
          headers: {
            'X-RapidAPI-Key': _apiKey,
            'X-RapidAPI-Host': _barcodeHost,
            'Accept': 'application/json',
          },
        ).timeout(const Duration(seconds: 4));

        debugPrint('📡 [RapidAPI Barcode] Response Status: ${response.statusCode}');

        if (response.statusCode == 401 || response.statusCode == 403) {
          _barcodeHostDisabled = true;
          debugPrint('⚠️ [RapidAPI] Barcode Host $_barcodeHost unsubscribed (403). Using Product Search API.');
        } else if (response.statusCode == 200) {
          final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is Map<String, dynamic>) {
            final products = decoded['products'] ?? decoded['items'];
            if (products is List && products.isNotEmpty) {
              final product = products.first;
              if (product is Map<String, dynamic>) {
                final title = (product['title'] ?? product['product_name'] ?? product['name'])
                    ?.toString()
                    .trim();
                if (title != null && title.isNotEmpty) {
                  final brand = (product['brand'] ?? product['manufacturer'])?.toString().trim();
                  final category = (product['category'] ?? product['department'])?.toString().trim();
                  final imageUrl = _extractImageUrl(product);
                  final price = _extractPrice(product);
                  final store = _inferStore(product['stores']?.toString(), title);

                  return BarcodeProductInfo(
                    barcode: cleanCode,
                    name: title,
                    brand: brand,
                    quantity: _extractQuantity(product, title),
                    suggestedStore: store,
                    estimatedPrice: price,
                    imageUrl: imageUrl,
                    category: category,
                    source: 'RapidAPI Barcode',
                  );
                }
              }
            }
          }
        }
      } catch (_) {}
    }

    // 2. Быстрый и точный поиск через Real-Time Product Search API
    // Вычисляем канонический 12-значный американский UPC с контрольной цифрой
    final digits = cleanCode.replaceAll(RegExp(r'\D'), '');
    final stripped = digits.replaceFirst(RegExp(r'^0+'), '');
    String? canonicalUpc;
    if (stripped.length <= 11 && stripped.isNotEmpty) {
      final base11 = stripped.padLeft(11, '0');
      final check = _computeUpcCheckDigit(base11);
      canonicalUpc = '$base11$check';
    }

    final queryCandidates = <String>{
      ?canonicalUpc,
      cleanCode,
      if (stripped.isNotEmpty) stripped,
    };

    for (final query in queryCandidates) {
      try {
        final searchResult = await searchByName(query);
        if (searchResult != null) {
          return searchResult.copyWith(barcode: cleanCode);
        }
      } catch (_) {}
    }

    return null;
  }

  static int _computeUpcCheckDigit(String codeWithoutCheck) {
    int sum = 0;
    final reversed = codeWithoutCheck.split('').reversed.toList();
    for (int i = 0; i < reversed.length; i++) {
      final digit = int.tryParse(reversed[i]) ?? 0;
      sum += (i % 2 == 0) ? digit * 3 : digit;
    }
    return (10 - (sum % 10)) % 10;
  }

  // --- Вспомогательные методы парсинга ---

  static String _resolveStoreQuery(StoreType? store) {
    if (store == null) return '';
    switch (store) {
      case StoreType.walmart:
        return 'Walmart';
      case StoreType.kroger:
        return 'Kroger';
      case StoreType.other:
        return '';
    }
  }

  static StoreType _inferStore(String? storeName, String title) {
    final text = '${storeName ?? ''} $title'.toLowerCase();
    if (text.contains('walmart') || text.contains('great value') || text.contains('equate')) {
      return StoreType.walmart;
    }
    if (text.contains('kroger') || text.contains('simple truth') || text.contains('private selection')) {
      return StoreType.kroger;
    }
    return StoreType.other;
  }

  static String? _extractImageUrl(Map<String, dynamic> item) {
    final directKeys = [
      'product_photos',
      'photos',
      'images',
      'product_images',
      'image_url',
      'imageUrl',
      'product_photo',
      'thumbnail',
      'image',
      'photo',
    ];

    for (final key in directKeys) {
      final val = item[key];
      if (val is List && val.isNotEmpty) {
        for (final img in val) {
          if (img is String && img.startsWith('http')) {
            return _sanitizeImageUrl(img);
          }
          if (img is Map && img['url'] is String && (img['url'] as String).startsWith('http')) {
            return _sanitizeImageUrl(img['url'] as String);
          }
        }
      } else if (val is String && val.startsWith('http')) {
        return _sanitizeImageUrl(val);
      }
    }
    return null;
  }

  static String _sanitizeImageUrl(String url) {
    var trimmed = url.trim();
    if (trimmed.startsWith('http://')) {
      trimmed = 'https://${trimmed.substring(7)}';
    }
    return trimmed;
  }

  static double? _extractPrice(Map<String, dynamic> item) {
    final priceVal = item['product_price'] ??
        item['price'] ??
        item['offer_price'] ??
        item['min_price'] ??
        item['lowest_recorded_price'];

    if (priceVal is num) return priceVal.toDouble();
    if (priceVal is String) {
      final clean = priceVal.replaceAll(RegExp(r'[^\d.]'), '').trim();
      if (clean.isNotEmpty) {
        return double.tryParse(clean);
      }
    }

    final offers = item['offers'] ?? item['stores'];
    if (offers is List && offers.isNotEmpty) {
      for (final off in offers) {
        if (off is Map<String, dynamic>) {
          final p = off['price'] ?? off['product_price'];
          if (p is num) return p.toDouble();
          if (p is String) {
            final clean = p.replaceAll(RegExp(r'[^\d.]'), '').trim();
            if (clean.isNotEmpty) return double.tryParse(clean);
          }
        }
      }
    }
    return null;
  }

  static String? _extractQuantity(Map<String, dynamic> item, String title) {
    final size = item['size'] ?? item['weight'] ?? item['quantity'] ?? item['volume'];
    if (size is String && size.trim().isNotEmpty) {
      return size.trim();
    }
    final match = RegExp(r'\b\d+(\.\d+)?\s*(fl\s*oz|oz|lb|g|kg|ml|l|gal|gallon|pack|ct|pk)\b', caseSensitive: false)
        .firstMatch(title);
    return match?.group(0);
  }
}
