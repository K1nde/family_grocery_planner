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
      ).timeout(const Duration(seconds: 5));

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
      ).timeout(const Duration(seconds: 6));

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

  /// Поиск товара и изображения по наименованию в розничном каталоге Walmart / Target / Retail DB
  Future<BarcodeProductInfo?> searchByName(String productName) async {
    final cleanQuery = productName.trim();
    if (cleanQuery.isEmpty || cleanQuery.length < 2) return null;

    final translatedTerm = _mapRuToEnGrocery(cleanQuery);
    final searchTerms = [
      cleanQuery,
      if (translatedTerm != cleanQuery) translatedTerm,
      'great value $translatedTerm',
      'walmart $translatedTerm',
    ];

    BarcodeProductInfo? bestMatch;
    double bestScore = 0.0;

    for (final term in searchTerms.toSet()) {
      try {
        final url = Uri.parse(
          'https://api.upcitemdb.com/prod/trial/search?s=${Uri.encodeComponent(term)}&match_mode=0&type=product',
        );

        final response = await _client.get(
          url,
          headers: {
            'User-Agent': 'FamilyGroceryPlanner/1.0',
            'Accept': 'application/json',
          },
        ).timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is Map<String, dynamic>) {
            final items = decoded['items'];
            if (items is List && items.isNotEmpty) {
              for (final item in items) {
                if (item is! Map<String, dynamic>) continue;
                final title = (item['title'] as String?)?.trim();
                if (title == null || title.isEmpty) continue;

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
                          sanitized.contains('target.scene7.com') ||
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

                if (imageUrl == null &&
                    item['image'] is String &&
                    (item['image'] as String).startsWith('http')) {
                  imageUrl = (item['image'] as String).trim();
                }
                if (imageUrl == null &&
                    item['thumbnail'] is String &&
                    (item['thumbnail'] as String).startsWith('http')) {
                  imageUrl = (item['thumbnail'] as String).trim();
                }

                if (imageUrl != null && imageUrl.isNotEmpty) {
                  final brand = (item['brand'] as String?)?.trim();
                  final category = (item['category'] as String?)?.trim();
                  final size = (item['size'] as String?)?.trim();
                  final upc =
                      ((item['upc'] ?? item['ean'] ?? '') as String).trim();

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

                  StoreType suggestedStore = StoreType.walmart;
                  String source = 'Walmart';

                  if (isKrogerBrand) {
                    suggestedStore = StoreType.kroger;
                    source = 'Kroger';
                  } else if (!isWalmartBrand) {
                    suggestedStore = StoreType.walmart;
                    source = 'Store Catalog';
                  }

                  final candidate = BarcodeProductInfo(
                    barcode: upc,
                    name: title,
                    brand: brand,
                    quantity: size != null && size.isNotEmpty ? size : null,
                    suggestedStore: suggestedStore,
                    estimatedPrice: price,
                    imageUrl: imageUrl,
                    category: category,
                    source: source,
                  );

                  final score = ProductMatchScore.calculate(
                    cleanQuery,
                    title,
                    category: category,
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
          }
        }
      } catch (_) {
        // Игнорируем сетевые ошибки
      }
    }

    return bestMatch;
  }

  String _mapRuToEnGrocery(String ruText) {
    final lower = ruText.toLowerCase().trim();
    for (final entry in _ruToEnDict.entries) {
      if (lower.contains(entry.key)) {
        return entry.value;
      }
    }
    return ruText;
  }

  static const Map<String, String> _ruToEnDict = {
    'молок': 'milk',
    'хлеб': 'bread',
    'сыр': 'cheese',
    'масл': 'butter',
    'яйц': 'eggs',
    'куриц': 'chicken',
    'говядин': 'beef',
    'свинин': 'pork',
    'рыб': 'fish',
    'яблок': 'apple',
    'банан': 'banana',
    'томат': 'tomato',
    'помидор': 'tomato',
    'огур': 'cucumber',
    'картоф': 'potato',
    'вод': 'water',
    'сок': 'juice',
    'кофе': 'coffee',
    'чай': 'tea',
    'сахар': 'sugar',
    'соль': 'salt',
    'рис': 'rice',
    'макарон': 'pasta',
    'паст': 'pasta',
    'шоколад': 'chocolate',
    'печень': 'cookies',
    'йогурт': 'yogurt',
    'мук': 'flour',
    'индейк': 'turkey',
    'клубник': 'strawberry',
    'апельсин': 'orange',
    'лимон': 'lemon',
  };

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
