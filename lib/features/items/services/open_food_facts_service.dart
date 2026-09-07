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

    final firstInfo = await _queryOpenFoodFacts(codesToTry.first, cleanCode);
    if (firstInfo != null) return firstInfo;

    if (codesToTry.length > 1) {
      final others = await Future.wait(
        codesToTry.skip(1).map((code) => _queryOpenFoodFacts(code, cleanCode)),
      );
      for (final info in others) {
        if (info != null) return info;
      }
    }

    return null;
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
      ).timeout(const Duration(milliseconds: 3500));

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
