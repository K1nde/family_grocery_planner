import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/network/http_retry.dart';
import '../models/store_type.dart';
import 'barcode_catalog_service.dart';

/// Сервис поиска товаров Walmart по UPC / штрихкоду.
///
/// Запросы к официальному Walmart API выполняются на сервере через Cloud Function
/// `lookupStoreBarcode` (ключ хранится только в Firebase Secret Manager).
class WalmartProductService {
  WalmartProductService({
    http.Client? client,
    BarcodeCloudCaller? cloudCaller,
    bool Function()? isCloudAvailable,
    this.sleep,
    this.maxAttempts = 3,
  })  : _client = client ?? http.Client(),
        _cloudCaller = cloudCaller ?? defaultBarcodeCloudCaller,
        _hasCustomCloudCaller = cloudCaller != null,
        _isCloudAvailable = isCloudAvailable ?? isBarcodeCloudAvailable;

  final http.Client _client;
  final BarcodeCloudCaller _cloudCaller;
  final bool _hasCustomCloudCaller;
  final bool Function() _isCloudAvailable;
  final RetrySleepFn? sleep;
  final int maxAttempts;

  static const String _openUpcBase =
      'https://api.upcitemdb.com/prod/trial/lookup';
  static final RegExp _barcodeCleanRegex = RegExp(r'[\s-]+');

  /// Поиск информации о товаре Walmart по штрихкоду UPC.
  Future<BarcodeProductInfo?> lookup(String barcode) async {
    final cleanCode = barcode.replaceAll(_barcodeCleanRegex, '').trim();
    if (cleanCode.isEmpty) return null;

    // 1. Серверный прокси официального API Walmart
    final cloudProduct = await lookupBarcodeViaCloud(
      provider: 'walmart',
      barcode: cleanCode,
      fallbackStore: StoreType.walmart,
      defaultSource: 'Walmart API',
      cloudCaller: _cloudCaller,
      shouldTryCloud: _hasCustomCloudCaller || _isCloudAvailable(),
      sleep: sleep,
    );
    if (cloudProduct != null) {
      return cloudProduct;
    }

    // 2. Открытый поиск по базе UPC товаров Walmart / ритейлеров
    return _lookupOpenUpc(cleanCode);
  }

  Future<BarcodeProductInfo?> _lookupOpenUpc(String cleanCode) async {
    try {
      final url = Uri.parse('$_openUpcBase?upc=$cleanCode');
      final response = await getWithRetry(
        _client,
        url,
        headers: {
          'User-Agent': 'FamilyGroceryPlanner/1.0',
          'Accept': 'application/json',
        },
        timeout: const Duration(milliseconds: 3500),
        maxAttempts: maxAttempts,
        sleep: sleep,
      );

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

              final isWalmartBrand = _isWalmartBrand(brand, title);
              final isKrogerBrand = _isKrogerBrand(brand, title);

              // Извлекаем точную цену с учётом приоритета ритейлера
              double? price;
              double? firstNumericOfferPrice;
              final offers = item['offers'];
              if (offers is List && offers.isNotEmpty) {
                for (final off in offers) {
                  if (off is Map<String, dynamic>) {
                    final offerPrice = (off['price'] as num?)?.toDouble();
                    if (offerPrice == null) continue;
                    firstNumericOfferPrice ??= offerPrice;
                    final merchant =
                        (off['merchant'] as String?)?.toLowerCase() ?? '';
                    final domain =
                        (off['domain'] as String?)?.toLowerCase() ?? '';
                    final matchesKroger = isKrogerBrand &&
                        (merchant.contains('kroger') ||
                            domain.contains('kroger'));
                    final matchesWalmart = !isKrogerBrand &&
                        (merchant.contains('wal-mart') ||
                            merchant.contains('walmart') ||
                            domain.contains('walmart'));
                    if (matchesKroger || matchesWalmart) {
                      price = offerPrice;
                      break;
                    }
                  }
                }
              }
              price ??= firstNumericOfferPrice ??
                  (item['lowest_recorded_price'] as num?)?.toDouble();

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

    for (final wb in kWalmartStoreBrands) {
      if (lowerBrand.contains(wb) || lowerTitle.contains(wb)) {
        return true;
      }
    }
    return false;
  }
}
