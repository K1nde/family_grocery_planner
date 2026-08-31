import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../ui/components/fields/store_selector.dart';
import 'kroger_product_service.dart';
import 'open_food_facts_service.dart';
import 'walmart_product_service.dart';

/// Модель данных о товаре, полученная из базы штрихкодов или API магазинов
class BarcodeProductInfo {
  const BarcodeProductInfo({
    required this.barcode,
    required this.name,
    this.brand,
    this.quantity,
    this.suggestedStore = StoreType.walmart,
    this.estimatedPrice,
    this.imageUrl,
    this.category,
    this.source = 'Catalog',
  });

  final String barcode;
  final String name;
  final String? brand;
  final String? quantity;
  final StoreType suggestedStore;
  final double? estimatedPrice;
  final String? imageUrl;
  final String? category;
  final String source;

  Map<String, dynamic> toMap() {
    return {
      'barcode': barcode,
      'name': name,
      'brand': brand,
      'quantity': quantity,
      'suggestedStore': suggestedStore.name,
      'estimatedPrice': estimatedPrice,
      'imageUrl': imageUrl,
      'category': category,
      'source': source,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory BarcodeProductInfo.fromMap(Map<String, dynamic> map) {
    StoreType store = StoreType.walmart;
    final rawStore = map['suggestedStore'] as String?;
    if (rawStore != null) {
      if (rawStore.toLowerCase() == 'kroger') {
        store = StoreType.kroger;
      } else if (rawStore.toLowerCase() == 'other') {
        store = StoreType.other;
      }
    }

    return BarcodeProductInfo(
      barcode: (map['barcode'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      brand: map['brand'] as String?,
      quantity: map['quantity'] as String?,
      suggestedStore: store,
      estimatedPrice: (map['estimatedPrice'] as num?)?.toDouble(),
      imageUrl: map['imageUrl'] as String?,
      category: map['category'] as String?,
      source: (map['source'] as String?) ?? 'Firestore Cache',
    );
  }

  BarcodeProductInfo copyWith({
    String? barcode,
    String? name,
    String? brand,
    String? quantity,
    StoreType? suggestedStore,
    double? estimatedPrice,
    String? imageUrl,
    String? category,
    String? source,
  }) {
    return BarcodeProductInfo(
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      quantity: quantity ?? this.quantity,
      suggestedStore: suggestedStore ?? this.suggestedStore,
      estimatedPrice: estimatedPrice ?? this.estimatedPrice,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      source: source ?? this.source,
    );
  }
}

/// Сервис сопоставления штрихкодов с реальными базами (Open Food Facts, Store APIs, Firestore)
class BarcodeCatalogService {
  BarcodeCatalogService({
    OpenFoodFactsService? openFoodFactsService,
    KrogerProductService? krogerProductService,
    WalmartProductService? walmartProductService,
  })  : _openFoodFacts = openFoodFactsService ?? OpenFoodFactsService(),
        _krogerService = krogerProductService ?? KrogerProductService(),
        _walmartService = walmartProductService ?? WalmartProductService();

  final OpenFoodFactsService _openFoodFacts;
  final KrogerProductService _krogerService;
  final WalmartProductService _walmartService;

  static final Map<String, BarcodeProductInfo> _memoryCache = {};

  static const Map<String, BarcodeProductInfo> _knownCatalog = {
    '4600123456789': BarcodeProductInfo(
      barcode: '4600123456789',
      name: 'Молоко Домик в деревне 3.2% 930мл',
      brand: 'Домик в деревне',
      quantity: '930 мл',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 89.0,
      category: 'Молочные продукты',
      source: 'Демо-каталог',
    ),
    '4601234567890': BarcodeProductInfo(
      barcode: '4601234567890',
      name: 'Хлеб Бородинский нарезка 400г',
      brand: 'Бородинский',
      quantity: '400 г',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 48.0,
      category: 'Выпечка',
      source: 'Демо-каталог',
    ),
    '4602345678901': BarcodeProductInfo(
      barcode: '4602345678901',
      name: 'Яйца куриные С0 десяток',
      quantity: '10 шт',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 125.0,
      category: 'Бакалея',
      source: 'Демо-каталог',
    ),
    '4603456789012': BarcodeProductInfo(
      barcode: '4603456789012',
      name: 'Сыр Российский 45% 200г',
      brand: 'Российский',
      quantity: '200 г',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 185.0,
      category: 'Сыры',
      source: 'Демо-каталог',
    ),
    '4604567890123': BarcodeProductInfo(
      barcode: '4604567890123',
      name: 'Бананы свежие 1кг',
      quantity: '1 кг',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 140.0,
      category: 'Фрукты и овощи',
      source: 'Демо-каталог',
    ),
    '4605678901234': BarcodeProductInfo(
      barcode: '4605678901234',
      name: 'Масло сливочное 82.5% 180г',
      quantity: '180 г',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 195.0,
      category: 'Молочные продукты',
      source: 'Демо-каталог',
    ),
    '4606789012345': BarcodeProductInfo(
      barcode: '4606789012345',
      name: 'Кофе молотый Jacobs Monarch 250г',
      brand: 'Jacobs Monarch',
      quantity: '250 г',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 380.0,
      category: 'Напитки',
      source: 'Демо-каталог',
    ),
    '4607890123456': BarcodeProductInfo(
      barcode: '4607890123456',
      name: 'Шоколад Ritter Sport молочный с фундуком 100г',
      brand: 'Ritter Sport',
      quantity: '100 г',
      suggestedStore: StoreType.other,
      estimatedPrice: 160.0,
      category: 'Сладости',
      source: 'Демо-каталог',
    ),
    '012345678905': BarcodeProductInfo(
      barcode: '012345678905',
      name: 'Simple Truth Organic Whole Milk 1 Gallon',
      brand: 'Simple Truth',
      quantity: '1 Gallon',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 4.29,
      category: 'Dairy',
      source: 'Kroger Catalog',
    ),
    '078742351864': BarcodeProductInfo(
      barcode: '078742351864',
      name: 'Great Value White Bread 20oz',
      brand: 'Great Value',
      quantity: '20 oz',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 1.48,
      category: 'Bakery',
      source: 'Walmart Catalog',
    ),
    '5449000000996': BarcodeProductInfo(
      barcode: '5449000000996',
      name: 'Coca-Cola Classic 330ml',
      brand: 'Coca-Cola',
      quantity: '330 ml',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 1.99,
      imageUrl:
          'https://images.openfoodfacts.org/images/products/544/900/000/0996/front_en.1129.400.jpg',
      category: 'Beverages',
      source: 'Open Food Facts',
    ),
    '3017620422003': BarcodeProductInfo(
      barcode: '3017620422003',
      name: 'Nutella Hazelnut Spread with Cocoa 400g',
      brand: 'Nutella',
      quantity: '400 g',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 3.99,
      category: 'Spreads',
      source: 'Open Food Facts',
    ),
    '078742370033': BarcodeProductInfo(
      barcode: '078742370033',
      name: 'Great Value Creamy Peanut Butter 40 oz',
      brand: 'Great Value',
      quantity: '40 oz',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 2.26,
      imageUrl:
          'https://i5.walmartimages.com/asr/56a8bcae-2b5b-4bc3-9fe1-93539f18f632_3.a6c49bd01fd2aa466f45a24db28a5bd9.jpeg?odnHeight=450&odnWidth=450&odnBg=ffffff',
      category: 'Dips & Spreads',
      source: 'Walmart',
    ),
  };

  /// Список тестовых штрихкодов для быстрого сканирования в демонстрационном режиме
  static List<BarcodeProductInfo> get sampleBarcodes =>
      _knownCatalog.values.toList();

  /// Синхронный поиск в локальном каталоге и кеше (для обратной совместимости)
  static BarcodeProductInfo? lookup(String barcode) {
    final cleaned = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    return _memoryCache[cleaned] ?? _knownCatalog[cleaned];
  }

  /// Многоуровневый онлайн-поиск (Memory Cache -> Firestore -> Store APIs -> Open Food Facts -> Demo)
  Future<BarcodeProductInfo?> lookupOnline(
    String barcode, {
    StoreType? preferredStore,
    FirebaseFirestore? firestore,
    String? familyId,
  }) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;

    // 1. Проверяем кеш в оперативной памяти
    if (_memoryCache.containsKey(cleanCode)) {
      return _memoryCache[cleanCode];
    }

    // 2. Проверяем семейный кеш в Firestore
    if (firestore != null && familyId != null && familyId.isNotEmpty) {
      try {
        final doc = await firestore
            .collection('families')
            .doc(familyId)
            .collection('barcode_cache')
            .doc(cleanCode)
            .get();

        if (doc.exists && doc.data() != null) {
          final info = BarcodeProductInfo.fromMap(doc.data()!);
          _memoryCache[cleanCode] = info;
          return info;
        }
      } catch (_) {
        // Продолжаем поиск во внешних базах
      }
    }

    // 3. Запрос к Store APIs (Walmart / Kroger)
    if (preferredStore == StoreType.walmart) {
      final walmartInfo = await _walmartService.lookup(cleanCode);
      if (walmartInfo != null) {
        _cacheAndPersist(walmartInfo, firestore: firestore, familyId: familyId);
        return walmartInfo;
      }
    } else if (preferredStore == StoreType.kroger) {
      final krogerInfo = await _krogerService.lookup(cleanCode);
      if (krogerInfo != null) {
        _cacheAndPersist(krogerInfo, firestore: firestore, familyId: familyId);
        return krogerInfo;
      }
    }

    // 4. Пробуем каталог Walmart / Retailer UPC Database (с официальными фото товаров)
    final walmartResult = await _walmartService.lookup(cleanCode);
    if (walmartResult != null) {
      _cacheAndPersist(walmartResult, firestore: firestore, familyId: familyId);
      return walmartResult;
    }

    // 5. Пробуем Kroger API
    final krogerResult = await _krogerService.lookup(cleanCode);
    if (krogerResult != null) {
      _cacheAndPersist(krogerResult, firestore: firestore, familyId: familyId);
      return krogerResult;
    }

    // 6. Запрос к глобальной базе Open Food Facts API v2 (3+ млн продуктов)
    final offResult = await _openFoodFacts.lookup(cleanCode);
    if (offResult != null) {
      _cacheAndPersist(offResult, firestore: firestore, familyId: familyId);
      return offResult;
    }

    // 5. Локальный каталог образцов
    if (_knownCatalog.containsKey(cleanCode)) {
      final fallback = _knownCatalog[cleanCode]!;
      _memoryCache[cleanCode] = fallback;
      return fallback;
    }

    return null;
  }

  /// Сохраняет товар в память и в семейный кеш Firestore (автообучение базы)
  Future<void> saveCustomBarcode(
    BarcodeProductInfo info, {
    FirebaseFirestore? firestore,
    String? familyId,
  }) async {
    _memoryCache[info.barcode] = info;

    if (firestore != null && familyId != null && familyId.isNotEmpty) {
      try {
        await firestore
            .collection('families')
            .doc(familyId)
            .collection('barcode_cache')
            .doc(info.barcode)
            .set(info.toMap(), SetOptions(merge: true));
      } catch (_) {
        // Игнорируем сетевые сбои сохранения кеша
      }
    }
  }

  void _cacheAndPersist(
    BarcodeProductInfo info, {
    FirebaseFirestore? firestore,
    String? familyId,
  }) {
    _memoryCache[info.barcode] = info;
    if (firestore != null && familyId != null && familyId.isNotEmpty) {
      firestore
          .collection('families')
          .doc(familyId)
          .collection('barcode_cache')
          .doc(info.barcode)
          .set(info.toMap(), SetOptions(merge: true))
          .ignore();
    }
  }
}
