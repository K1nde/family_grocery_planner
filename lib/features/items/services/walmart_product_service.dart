import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../ui/components/fields/store_selector.dart';
import 'barcode_catalog_service.dart';

/// Сервис интеграции с каталогом товаров Walmart по UPC / штрихкоду
class WalmartProductService {
  WalmartProductService({
    http.Client? client,
    String? apiKey,
  })  : _client = client ?? http.Client(),
        apiKey = apiKey ??
            (const String.fromEnvironment('WALMART_API_KEY').isNotEmpty
                ? const String.fromEnvironment('WALMART_API_KEY')
                : null);

  final http.Client _client;
  final String? apiKey;

  static const String _walmartApiBase =
      'https://developer.api.walmart.com/api-proxy/service/affil/product/v2/items';
  static const String _openUpcBase =
      'https://api.upcitemdb.com/prod/trial/lookup';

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

  /// Поиск информации о товаре Walmart по штрихкоду UPC
  Future<BarcodeProductInfo?> lookup(String barcode) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;

    // 1. Официальный API Walmart (если передан ключ аффилиата)
    if (apiKey != null && apiKey!.isNotEmpty) {
      final officialResult = await _lookupOfficialApi(cleanCode);
      if (officialResult != null) return officialResult;
    }

    // 2. Открытый поиск по базе UPC товаров Walmart / ритейлеров (с официальными фото и ценами)
    return _lookupOpenUpc(cleanCode);
  }

  Future<BarcodeProductInfo?> _lookupOfficialApi(String cleanCode) async {
    try {
      final url = Uri.parse('$_walmartApiBase?upc=$cleanCode');
      final response = await _client.get(
        url,
        headers: {
          'WM_SEC.KEY_VERSION': '1',
          'WM_CONSUMER.ID': apiKey!,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(milliseconds: 3500));

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          final items = decoded['items'];
          if (items is List && items.isNotEmpty) {
            final item = items.first as Map<String, dynamic>;
            final title = (item['name'] ?? item['title']) as String?;
            if (title != null && title.isNotEmpty) {
              final price = (item['salePrice'] ?? item['price'] as num?)
                  ?.toDouble();
              final brand = item['brandName'] as String?;
              final imageUrl = (item['largeImage'] ??
                  item['mediumImage'] ??
                  item['thumbnailImage']) as String?;
              final category = item['categoryNode'] as String?;

              return BarcodeProductInfo(
                barcode: cleanCode,
                name: title,
                brand: brand,
                suggestedStore: StoreType.walmart,
                estimatedPrice: price,
                imageUrl: imageUrl,
                category: category,
                source: 'Walmart API',
              );
            }
          }
        }
      }
    } catch (_) {
      // Фолбек к открытой базе
    }
    return null;
  }

  Future<BarcodeProductInfo?> _lookupOpenUpc(String cleanCode) async {
    try {
      final url = Uri.parse('$_openUpcBase?upc=$cleanCode');
      final response = await _client.get(
        url,
        headers: {
          'User-Agent': 'FamilyGroceryPlanner/1.0',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(milliseconds: 3500));

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          final items = decoded['items'];
          if (items is List && items.isNotEmpty) {
            final item = items.first as Map<String, dynamic>;
            final title = (item['title'] as String?)?.trim();
            if (title != null && title.isNotEmpty) {
              final brand = (item['brand'] as String?)?.trim();
              final category = (item['category'] as String?)?.trim();
              final size = (item['size'] as String?)?.trim();

              // Извлекаем официальное изображение Walmart / Sam's Club / CDN
              String? imageUrl;
              final images = item['images'];
              if (images is List && images.isNotEmpty) {
                for (final img in images) {
                  if (img is String && img.startsWith('http')) {
                    var sanitized = img.trim();
                    if (sanitized.startsWith('http://')) {
                      sanitized = 'https://${sanitized.substring(7)}';
                    }
                    if (sanitized.contains('walmartimages.com') ||
                        sanitized.contains('walmart.com') ||
                        sanitized.contains('kroger.com') ||
                        sanitized.contains('samsclub.com')) {
                      imageUrl = sanitized;
                      break;
                    }
                  }
                }
                if (imageUrl == null) {
                  for (final img in images) {
                    if (img is String && img.startsWith('http')) {
                      var sanitized = img.trim();
                      if (sanitized.startsWith('http://')) {
                        sanitized = 'https://${sanitized.substring(7)}';
                      }
                      imageUrl = sanitized;
                      break;
                    }
                  }
                }
              }

              // Извлекаем точную цену
              double? price;
              final offers = item['offers'];
              if (offers is List && offers.isNotEmpty) {
                for (final off in offers) {
                  if (off is Map<String, dynamic>) {
                    final merchant =
                        (off['merchant'] as String?)?.toLowerCase() ?? '';
                    final domain =
                        (off['domain'] as String?)?.toLowerCase() ?? '';
                    if (merchant.contains('wal-mart') ||
                        merchant.contains('walmart') ||
                        domain.contains('walmart')) {
                      price = (off['price'] as num?)?.toDouble();
                      break;
                    }
                  }
                }
              }
              price ??= (item['lowest_recorded_price'] as num?)?.toDouble();

              final isWalmartBrand = _isWalmartBrand(brand, title);
              final isKrogerBrand = _isKrogerBrand(brand, title);

              StoreType suggestedStore = StoreType.other;
              String source = 'UPC Catalog';

              if (isWalmartBrand) {
                suggestedStore = StoreType.walmart;
                source = 'Walmart';
              } else if (isKrogerBrand) {
                suggestedStore = StoreType.kroger;
                source = 'Kroger';
              }

              return BarcodeProductInfo(
                barcode: cleanCode,
                name: title,
                brand: brand,
                quantity: size != null && size.isNotEmpty ? size : null,
                suggestedStore: suggestedStore,
                estimatedPrice: price,
                imageUrl: imageUrl,
                category: category,
                source: source,
              );
            }
          }
        }
      }
    } catch (_) {
      // Игнорируем сетевые ошибки
    }
    return null;
  }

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

  bool _isKrogerBrand(String? brand, String title) {
    final lowerBrand = (brand ?? '').toLowerCase();
    final lowerTitle = title.toLowerCase();

    for (final kb in _krogerBrands) {
      if (lowerBrand.contains(kb) || lowerTitle.contains(kb)) {
        return true;
      }
    }
    return false;
  }

  bool _isWalmartBrand(String? brand, String title) {
    final lowerBrand = (brand ?? '').toLowerCase();
    final lowerTitle = title.toLowerCase();

    for (final wb in _walmartBrands) {
      if (lowerBrand.contains(wb) || lowerTitle.contains(wb)) {
        return true;
      }
    }
    return false;
  }
}
