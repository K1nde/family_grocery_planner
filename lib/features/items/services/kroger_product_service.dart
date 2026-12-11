import 'package:http/http.dart' as http;
import '../../../core/network/http_retry.dart';
import '../models/store_type.dart';
import 'barcode_catalog_service.dart';

/// Сервис поиска товаров Kroger по UPC/штрихкоду.
///
/// Официальные запросы к Kroger API выполняются на сервере через Cloud Function
/// `lookupStoreBarcode` (секреты не встраиваются в клиентский бинарник).
/// Открытый fallback к публичной базе UPC (`api.upcitemdb.com`) выполняется один раз
/// в [WalmartProductService], чтобы избежать дублирующих сетевых запросов и двойного расхода квоты.
class KrogerProductService {
  KrogerProductService({
    // ignore: unused_parameter
    http.Client? client,
    BarcodeCloudCaller? cloudCaller,
    bool Function()? isCloudAvailable,
    this.sleep,
    this.maxAttempts = 3,
  })  : _cloudCaller = cloudCaller ?? defaultBarcodeCloudCaller,
        _hasCustomCloudCaller = cloudCaller != null,
        _isCloudAvailable = isCloudAvailable ?? isBarcodeCloudAvailable;

  static final RegExp _barcodeCleanRegex = RegExp(r'[\s-]+');

  final BarcodeCloudCaller _cloudCaller;
  final bool _hasCustomCloudCaller;
  final bool Function() _isCloudAvailable;
  final RetrySleepFn? sleep;
  final int maxAttempts;

  /// Поиск товара по UPC/штрихкоду через серверный прокси Kroger API.
  Future<BarcodeProductInfo?> lookup(String barcode) async {
    final cleanCode = barcode.replaceAll(_barcodeCleanRegex, '').trim();
    if (cleanCode.isEmpty) return null;

    return lookupBarcodeViaCloud(
      provider: 'kroger',
      barcode: cleanCode,
      fallbackStore: StoreType.kroger,
      defaultSource: 'Kroger API',
      cloudCaller: _cloudCaller,
      shouldTryCloud: _hasCustomCloudCaller || _isCloudAvailable(),
      sleep: sleep,
    );
  }
}
