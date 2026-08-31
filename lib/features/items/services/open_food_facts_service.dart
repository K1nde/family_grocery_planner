import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../ui/components/fields/store_selector.dart';
import 'barcode_catalog_service.dart';

/// Сервис взаимодействия с открытой международной базой данных Open Food Facts API v2
class OpenFoodFactsService {
  OpenFoodFactsService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl = 'https://world.openfoodfacts.org/api/v2/product';
  static const String _userAgent =
      'FamilyGroceryPlanner/1.0 (https://github.com/family-grocery-planner; contact@familygrocery.app)';

  static const List<String> _walmartBrands = [
    'great value',
    'equate',
    'marketside',
    'mainstays',
    'sam\'s choice',
    'sams choice',
    'freshness guaranteed',
    'spring valley',
    'parent\'s choice',
    'parents choice',
    'no boundaries',
    'time and tru',
    'wonder nation',
    'ozark trail',
    'athletic works',
    'hyper tough',
    'onn',
    'better homes & gardens',
    'pen+gear',
    'special choice',
  ];

  static const List<String> _krogerBrands = [
    'kroger',
    'simple truth',
    'private selection',
    'heritage farm',
    'home chef',
    'comforts',
    'big k',
    'checkers',
    'pet pride',
  ];

  /// Запрашивает информацию о товаре по штрихкоду (EAN / UPC)
  Future<BarcodeProductInfo?> lookup(String barcode) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;

    // Сначала пробуем исходный код, затем при необходимости с/без лидирующего нуля
    final codesToTry = [
      cleanCode,
      if (cleanCode.length == 12) '0$cleanCode',
      if (cleanCode.length == 13 && cleanCode.startsWith('0'))
        cleanCode.substring(1),
    ];

    for (final code in codesToTry) {
      final info = await _queryOpenFoodFacts(code, cleanCode);
      if (info != null) return info;
    }

    return null;
  }

  /// Ищет изображение и информацию о товаре по его названию в Open Food Facts
  Future<BarcodeProductInfo?> searchByName(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty || cleanQuery.length < 2) return null;

    // 1. Пробуем прямой поиск по полному запросу
    var info = await _searchOpenFoodFacts(cleanQuery);
    if (info != null && info.imageUrl != null) return info;

    // 2. Если ничего не найдено, очищаем от брендов, артикулов и спецсимволов
    final simplified = _simplifySearchQuery(cleanQuery);
    if (simplified.isNotEmpty &&
        simplified.toLowerCase() != cleanQuery.toLowerCase()) {
      info = await _searchOpenFoodFacts(simplified);
      if (info != null && info.imageUrl != null) return info;
    }

    return null;
  }

  Future<BarcodeProductInfo?> _searchOpenFoodFacts(String searchQuery) async {
    final url = Uri.parse(
      'https://world.openfoodfacts.org/cgi/search.pl?search_terms=${Uri.encodeComponent(searchQuery)}&search_simple=1&action=process&json=1&page_size=5',
    );

    try {
      final response = await _client.get(
        url,
        headers: {
          'User-Agent': _userAgent,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode != 200) return null;

      final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;

      final products = decoded['products'];
      if (products is! List || products.isEmpty) return null;

      BarcodeProductInfo? bestMatch;
      double bestScore = 0.0;

      for (final p in products) {
        if (p is Map<String, dynamic>) {
          final imageUrl = _extractImageUrl(p);
          if (imageUrl != null && imageUrl.isNotEmpty) {
            final rawName = _extractProductName(p);
            final brand = (p['brands'] as String?)?.trim();
            final quantity = (p['quantity'] as String?)?.trim();
            final categories = (p['categories'] as String?)?.trim();
            final stores = (p['stores'] as String?)?.toLowerCase() ?? '';
            final code = (p['code'] as String?) ?? '';

            final lowerBrand = brand?.toLowerCase() ?? '';
            final isWalmart = stores.contains('walmart') ||
                _walmartBrands.any((b) => lowerBrand.contains(b));
            final isKroger = stores.contains('kroger') ||
                _krogerBrands.any((b) => lowerBrand.contains(b));

            StoreType suggestedStore = StoreType.walmart;
            String source = 'Open Food Facts';

            if (isWalmart) {
              suggestedStore = StoreType.walmart;
              source = 'Walmart';
            } else if (isKroger) {
              suggestedStore = StoreType.kroger;
              source = 'Kroger';
            }

            final resolvedName = rawName.isNotEmpty ? rawName : searchQuery;
            final candidate = BarcodeProductInfo(
              barcode: code,
              name: resolvedName,
              brand: brand,
              quantity: quantity,
              suggestedStore: suggestedStore,
              imageUrl: imageUrl,
              category: categories,
              source: source,
            );

            final score = ProductMatchScore.calculate(
              searchQuery,
              resolvedName,
              category: categories,
            );

            if (score >= 0.85) {
              return candidate;
            }

            if (score > bestScore && score >= 0.50) {
              bestScore = score;
              bestMatch = candidate;
            }
          }
        }
      }

      return bestMatch;
    } catch (_) {
      // Игнорируем сетевые ошибки и возвращаем null для плавного фолбека
    }
    return null;
  }

  String _simplifySearchQuery(String query) {
    var q = query.toLowerCase();
    for (final b in [
      ..._walmartBrands,
      ..._krogerBrands,
      'kroger',
      'walmart',
      'sam\'s choice',
    ]) {
      q = q.replaceAll(b, ' ');
    }
    q = q.replaceAll(RegExp(r'\b\d+[-/]\d+[-/]\d+\b'), ' ');
    q = q.replaceAll(RegExp(r'\b\d{3,}\b'), ' ');
    q = q.replaceAll(
      RegExp(
        r'\b(?:multifunction|infrared|patient|skin|classic|organic|original)\b',
        caseSensitive: false,
      ),
      ' ',
    );
    q = q
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return q;
  }

  Future<BarcodeProductInfo?> _queryOpenFoodFacts(
    String queryCode,
    String originalBarcode,
  ) async {
    final url = Uri.parse('$_baseUrl/$queryCode.json');

    try {
      final response = await _client.get(
        url,
        headers: {
          'User-Agent': _userAgent,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) {
        return null;
      }

      final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;

      final status = decoded['status'];
      if (status != 1) return null;

      final product = decoded['product'];
      if (product is! Map<String, dynamic>) return null;

      final rawName = _extractProductName(product);
      if (rawName.isEmpty) return null;

      final brand = (product['brands'] as String?)?.trim();
      final quantity = (product['quantity'] as String?)?.trim();
      final imageUrl = _extractImageUrl(product);
      final categories = (product['categories'] as String?)?.trim();
      final stores = (product['stores'] as String?)?.toLowerCase() ?? '';

      final displayName = _formatDisplayName(
        name: rawName,
        brand: brand,
        quantity: quantity,
      );

      final lowerBrand = brand?.toLowerCase() ?? '';
      final isWalmart = stores.contains('walmart') ||
          _walmartBrands.any((b) => lowerBrand.contains(b));
      final isKroger = stores.contains('kroger') ||
          _krogerBrands.any((b) => lowerBrand.contains(b));

      StoreType suggestedStore = StoreType.walmart;
      String source = 'Open Food Facts';

      if (isWalmart) {
        suggestedStore = StoreType.walmart;
        source = 'Walmart';
      } else if (isKroger) {
        suggestedStore = StoreType.kroger;
        source = 'Kroger';
      }

      return BarcodeProductInfo(
        barcode: originalBarcode,
        name: displayName,
        brand: brand,
        quantity: quantity,
        suggestedStore: suggestedStore,
        imageUrl: imageUrl,
        category: categories,
        source: source,
      );
    } catch (_) {
      return null;
    }
  }

  String _extractProductName(Map<String, dynamic> product) {
    final candidates = [
      product['product_name_ru'],
      product['product_name'],
      product['product_name_en'],
      product['generic_name_ru'],
      product['generic_name'],
      product['generic_name_en'],
    ];

    for (final c in candidates) {
      if (c is String && c.trim().isNotEmpty) {
        return c.trim();
      }
    }
    return '';
  }

  String? _extractImageUrl(Map<String, dynamic> product) {
    final candidates = [
      product['image_url'],
      product['image_front_url'],
      product['image_front_small_url'],
      product['image_small_url'],
      product['image_thumb_url'],
    ];

    for (final c in candidates) {
      if (c is String && c.trim().isNotEmpty && c.startsWith('http')) {
        return c.trim();
      }
    }

    if (product['selected_images'] is Map) {
      final selected = product['selected_images'] as Map;
      if (selected['front'] is Map) {
        final front = selected['front'] as Map;
        if (front['display'] is Map) {
          final display = front['display'] as Map;
          for (final val in display.values) {
            if (val is String && val.startsWith('http')) {
              return val.trim();
            }
          }
        }
      }
    }

    return null;
  }

  String _formatDisplayName({
    required String name,
    String? brand,
    String? quantity,
  }) {
    var result = name;
    if (brand != null &&
        brand.isNotEmpty &&
        !result.toLowerCase().contains(brand.toLowerCase())) {
      result = '$brand $result';
    }
    if (quantity != null &&
        quantity.isNotEmpty &&
        !result.toLowerCase().contains(quantity.toLowerCase())) {
      result = '$result $quantity';
    }
    return result;
  }
}
