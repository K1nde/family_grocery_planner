import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../ui/components/fields/store_selector.dart';
import 'barcode_catalog_service.dart';

/// Сервис интеграции с официальным Kroger Developer API (Products API & OAuth2)
class KrogerProductService {
  KrogerProductService({
    http.Client? client,
    this.clientId,
    this.clientSecret,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String? clientId;
  final String? clientSecret;

  static const String _oauthUrl =
      'https://api.kroger.com/v1/connect/oauth2/token';
  static const String _productsUrl = 'https://api.kroger.com/v1/products';

  String? _accessToken;
  DateTime? _tokenExpiry;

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

    try {
      final authHeader = base64Encode(utf8.encode('$cId:$cSecret'));
      final response = await _client.post(
        Uri.parse(_oauthUrl),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Basic $authHeader',
        },
        body: 'grant_type=client_credentials&scope=product.compact',
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          _accessToken = data['access_token'] as String?;
          final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 1800;
          _tokenExpiry =
              DateTime.now().add(Duration(seconds: expiresIn - 60));
          return _accessToken;
        }
      }
    } catch (_) {
      // Игнорируем сетевые ошибки, переходя к фолбекам
    }

    return null;
  }

  /// Поиск товара по UPC/штрихкоду через Kroger Products API
  Future<BarcodeProductInfo?> lookup(String barcode) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;

    final token = await _getValidToken();
    if (token == null) {
      // Если ключи не настроены, возвращаем null для перехода к открытым базам
      return null;
    }

    try {
      final url = Uri.parse(
        '$_productsUrl?filter.term=$cleanCode&filter.limit=1',
      );

      final response = await _client.get(
        url,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        return null;
      }

      final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;

      final dataList = decoded['data'];
      if (dataList is! List || dataList.isEmpty) return null;

      final product = dataList.first as Map<String, dynamic>;
      final description = (product['description'] as String?)?.trim();
      if (description == null || description.isEmpty) return null;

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
    } catch (_) {
      return null;
    }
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
