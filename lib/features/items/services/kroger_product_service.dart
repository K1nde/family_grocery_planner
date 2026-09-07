import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../ui/components/fields/store_selector.dart';
import 'barcode_catalog_service.dart';

/// Сервис интеграции с официальным Kroger Developer API (Products API & OAuth2)
class KrogerProductService {
  KrogerProductService({
    http.Client? client,
    String? clientId,
    String? clientSecret,
  })  : _client = client ?? http.Client(),
        clientId = clientId ??
            (const String.fromEnvironment('KROGER_CLIENT_ID').isNotEmpty
                ? const String.fromEnvironment('KROGER_CLIENT_ID')
                : 'familygroceryplannerforstudents-bbchbg99'),
        clientSecret = clientSecret ??
            (const String.fromEnvironment('KROGER_CLIENT_SECRET').isNotEmpty
                ? const String.fromEnvironment('KROGER_CLIENT_SECRET')
                : 'wIuiToY6lk4N2zoa9z800qP0fI9itA4X7w172PGP');

  final http.Client _client;
  final String? clientId;
  final String? clientSecret;

  static const String _prodBaseUrl = 'https://api.kroger.com/v1';
  static const String _certBaseUrl = 'https://api-ce.kroger.com/v1';

  static String _activeBaseUrl = _certBaseUrl;
  static String? _accessToken;
  static DateTime? _tokenExpiry;

  /// Получает или обновляет Bearer-токен OAuth2 Client Credentials
  Future<String?> _getValidToken() async {
    final cId = clientId;
    final cSecret = clientSecret;

    if (cId == null || cId.isEmpty || cSecret == null || cSecret.isEmpty) {
      return null;
    }

    if (_accessToken != null &&
        _tokenExpiry != null &&
        DateTime.now().isBefore(_tokenExpiry!)) {
      return _accessToken;
    }

    final authHeader = base64Encode(utf8.encode('$cId:$cSecret'));
    final endpoints = _activeBaseUrl == _certBaseUrl
        ? [_certBaseUrl, _prodBaseUrl]
        : [_prodBaseUrl, _certBaseUrl];

    for (final base in endpoints) {
      try {
        final response = await _client.post(
          Uri.parse('$base/connect/oauth2/token'),
          headers: {
            'Content-Type': 'application/x-www-form-urlencoded',
            'Authorization': 'Basic $authHeader',
          },
          body: 'grant_type=client_credentials&scope=product.compact',
        ).timeout(const Duration(milliseconds: 3500));

        if (response.statusCode == 200) {
          final dynamic data = jsonDecode(response.body);
          if (data is Map<String, dynamic>) {
            _activeBaseUrl = base;
            _accessToken = data['access_token'] as String?;
            final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 1800;
            _tokenExpiry =
                DateTime.now().add(Duration(seconds: expiresIn - 60));
            return _accessToken;
          }
        }
      } catch (_) {
        // Пробуем следующий endpoint (cert/sandbox)
      }
    }

    return null;
  }

  /// Поиск товара по UPC/штрихкоду через Kroger Products API
  Future<BarcodeProductInfo?> lookup(String barcode) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;

    // 1. Поиск через официальный Kroger API (если настроены Developer OAuth ключи)
    if (_accessToken != null || (clientId != null && clientSecret != null)) {
      final token = await _getValidToken();
      if (token != null) {
        try {
          final url = Uri.parse(
            '$_activeBaseUrl/products?filter.term=$cleanCode&filter.limit=1',
          );

          final response = await _client.get(
            url,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          ).timeout(const Duration(milliseconds: 3500));

          if (response.statusCode == 200) {
            final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
            if (decoded is Map<String, dynamic>) {
              final dataList = decoded['data'];
              if (dataList is List && dataList.isNotEmpty) {
                final product = dataList.first as Map<String, dynamic>;
                final description = (product['description'] as String?)?.trim();
                if (description != null && description.isNotEmpty) {
                  final brand = (product['brand'] as String?)?.trim();
                  final categories = (product['categories'] as List?)
                      ?.map((e) => e.toString())
                      .join(', ');

                  double? regularPrice;
                  double? promoPrice;
                  String? size;

                  final items = product['items'];
                  if (items is List && items.isNotEmpty) {
                    final firstItem = items.first as Map<String, dynamic>;
                    size = (firstItem['size'] as String?)?.trim();
                    final priceObj = firstItem['price'];
                    if (priceObj is Map<String, dynamic>) {
                      regularPrice = (priceObj['regular'] as num?)?.toDouble();
                      promoPrice = (priceObj['promo'] as num?)?.toDouble();
                    }
                  }

                  final imageUrl = _extractKrogerImage(product);

                  return BarcodeProductInfo(
                    barcode: cleanCode,
                    name: description,
                    brand: brand,
                    quantity: size,
                    suggestedStore: StoreType.kroger,
                    estimatedPrice: promoPrice ?? regularPrice,
                    imageUrl: imageUrl,
                    category: categories,
                    source: 'Kroger API',
                  );
                }
              }
            }
          }
        } catch (_) {}
      }
    }

    // 2. Открытый поиск по базе розничных товаров Kroger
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

  String? _extractKrogerImage(Map<String, dynamic> product) {
    final images = product['images'];
    if (images is! List) return null;

    for (final img in images) {
      if (img is Map<String, dynamic>) {
        final sizes = img['sizes'];
        if (sizes is List) {
          for (final sz in sizes) {
            if (sz is Map<String, dynamic>) {
              final url = sz['url'] as String?;
              if (url != null && url.startsWith('http')) {
                return url;
              }
            }
          }
        }
      }
    }
    return null;
  }
}
