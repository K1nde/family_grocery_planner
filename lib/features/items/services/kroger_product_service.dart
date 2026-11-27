import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../ui/components/fields/store_selector.dart';
import 'barcode_catalog_service.dart';

/// Сервис поиска товаров Kroger по UPC/штрихкоду.
///
/// Официальные запросы к Kroger API выполняются на сервере через Cloud Function
/// `lookupStoreBarcode` (секреты не встраиваются в клиентский бинарник).
class KrogerProductService {
  KrogerProductService({
    http.Client? client,
    BarcodeCloudCaller? cloudCaller,
    bool Function()? isCloudAvailable,
  })  : _client = client ?? http.Client(),
        _cloudCaller = cloudCaller ?? defaultBarcodeCloudCaller,
        _hasCustomCloudCaller = cloudCaller != null,
        _isCloudAvailable = isCloudAvailable ?? isBarcodeCloudAvailable;

  final http.Client _client;
  final BarcodeCloudCaller _cloudCaller;
  final bool _hasCustomCloudCaller;
  final bool Function() _isCloudAvailable;

  /// Поиск товара по UPC/штрихкоду через серверный прокси Kroger API с фолбэком на открытый каталог.
  Future<BarcodeProductInfo?> lookup(String barcode) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;

    // 1. Серверный прокси официального Kroger API
    final cloudProduct = await lookupBarcodeViaCloud(
      provider: 'kroger',
      barcode: cleanCode,
      fallbackStore: StoreType.kroger,
      defaultSource: 'Kroger API',
      cloudCaller: _cloudCaller,
      shouldTryCloud: _hasCustomCloudCaller || _isCloudAvailable(),
    );
    if (cloudProduct != null) {
      return cloudProduct;
    }

    // 2. Открытый поиск по публичной базе UPC
    return _lookupOpenKroger(cleanCode);
  }

  Future<BarcodeProductInfo?> _lookupOpenKroger(String cleanCode) async {
    try {
      final url = Uri.parse(
        'https://api.upcitemdb.com/prod/trial/lookup?upc=$cleanCode',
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
            final item = items.first as Map<String, dynamic>;
            final title = (item['title'] as String?)?.trim();
            if (title != null && title.isNotEmpty) {
              final brand = (item['brand'] as String?)?.trim();
              final category = (item['category'] as String?)?.trim();
              final size = (item['size'] as String?)?.trim();

              final imageUrl = _extractOpenImageUrl(item['images']);
              double? price;
              final offers = item['offers'];
              if (offers is List && offers.isNotEmpty) {
                for (final off in offers) {
                  if (off is Map<String, dynamic>) {
                    price = (off['price'] as num?)?.toDouble();
                    if (price != null) break;
                  }
                }
              }
              price ??= (item['lowest_recorded_price'] as num?)?.toDouble();

              return BarcodeProductInfo(
                barcode: cleanCode,
                name: title,
                brand: brand ?? 'Kroger',
                quantity: size != null && size.isNotEmpty ? size : null,
                suggestedStore: StoreType.kroger,
                estimatedPrice: price,
                imageUrl: imageUrl,
                category: category,
                source: 'Kroger',
              );
            }
          }
        }
      }
    } catch (_) {}
    return null;
  }

  String? _extractOpenImageUrl(dynamic images) {
    if (images is! List || images.isEmpty) return null;
    for (final img in images) {
      if (img is String && img.startsWith('http')) {
        var sanitized = img.trim();
        if (sanitized.startsWith('http://')) {
          sanitized = 'https://${sanitized.substring(7)}';
        }
        return sanitized;
      }
    }
    return null;
  }
}
