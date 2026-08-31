import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../ui/components/fields/store_selector.dart';
import 'kroger_product_service.dart';
import 'open_food_facts_service.dart';
import 'rapid_api_retail_service.dart';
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
    RapidApiRetailService? rapidApiService,
    OpenFoodFactsService? openFoodFactsService,
    KrogerProductService? krogerProductService,
    WalmartProductService? walmartProductService,
  })  : _rapidApiService = rapidApiService ?? RapidApiRetailService(),
        _openFoodFacts = openFoodFactsService ?? OpenFoodFactsService(),
        _krogerService = krogerProductService ?? KrogerProductService(),
        _walmartService = walmartProductService ?? WalmartProductService();

  final RapidApiRetailService _rapidApiService;
  final OpenFoodFactsService _openFoodFacts;
  final KrogerProductService _krogerService;
  final WalmartProductService _walmartService;

  /// Предоставляет доступ к конфигурации RapidAPI
  RapidApiRetailService get rapidApi => _rapidApiService;

  static final Map<String, BarcodeProductInfo> _memoryCache = {};

  static const Map<String, BarcodeProductInfo> _knownCatalog = {
    '4600123456789': BarcodeProductInfo(
      barcode: '4600123456789',
      name: 'Молоко Домик в деревне 3.2% 930мл',
      brand: 'Домик в деревне',
      quantity: '930 мл',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 89.0,
      imageUrl:
          'https://images.openfoodfacts.org/images/products/460/012/345/6789/front_ru.3.400.jpg',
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
      imageUrl:
          'https://images.openfoodfacts.org/images/products/460/123/456/7890/front_ru.4.400.jpg',
      category: 'Выпечка',
      source: 'Демо-каталог',
    ),
    '4602345678901': BarcodeProductInfo(
      barcode: '4602345678901',
      name: 'Яйца куриные С0 десяток',
      quantity: '10 шт',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 125.0,
      imageUrl:
          'https://images.openfoodfacts.org/images/products/460/234/567/8901/front_ru.4.400.jpg',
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
      imageUrl:
          'https://images.openfoodfacts.org/images/products/460/345/678/9012/front_ru.4.400.jpg',
      category: 'Сыры',
      source: 'Демо-каталог',
    ),
    '4604567890123': BarcodeProductInfo(
      barcode: '4604567890123',
      name: 'Бананы свежие 1кг',
      quantity: '1 кг',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 140.0,
      imageUrl:
          'https://images.openfoodfacts.org/images/products/460/456/789/0123/front_ru.4.400.jpg',
      category: 'Фрукты и овощи',
      source: 'Демо-каталог',
    ),
    '4605678901234': BarcodeProductInfo(
      barcode: '4605678901234',
      name: 'Масло сливочное 82.5% 180г',
      quantity: '180 г',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 195.0,
      imageUrl:
          'https://images.openfoodfacts.org/images/products/460/567/890/1234/front_ru.4.400.jpg',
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
      imageUrl:
          'https://images.openfoodfacts.org/images/products/460/678/901/2345/front_ru.4.400.jpg',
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
      imageUrl:
          'https://images.openfoodfacts.org/images/products/400/041/701/1007/front_de.18.400.jpg',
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
      imageUrl:
          'https://images.openfoodfacts.org/images/products/001/111/041/7004/front_en.6.400.jpg',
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
      imageUrl:
          'https://i5.walmartimages.com/asr/30ebf08e-5b12-40ae-b8c7-da1c12140bbd_1.13c5188f6ae56ff992a7e7df24f66a2f.jpeg',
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
      imageUrl:
          'https://images.openfoodfacts.org/images/products/301/762/042/2003/front_en.521.400.jpg',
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
    '3700123300380': BarcodeProductInfo(
      barcode: '3700123300380',
      name: 'Nestle Pure Life Purified Water',
      brand: 'Nestle Pure Life',
      quantity: '500 ml',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 1.49,
      imageUrl:
          'https://images.openfoodfacts.org/images/products/370/012/330/0380/front_en.96.400.jpg',
      category: 'Beverages',
      source: 'Walmart Catalog',
    ),
    '0002800021580': BarcodeProductInfo(
      barcode: '0002800021580',
      name: 'Nestle Toll House Semi-Sweet Chocolate Morsels 12 oz',
      brand: 'Nestle Toll House',
      quantity: '12 oz',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 3.99,
      imageUrl:
          'https://www.kroger.com/product/images/large/front/0002800021580',
      category: 'Baking & Cooking',
      source: 'Kroger Catalog',
    ),
    '02800021580': BarcodeProductInfo(
      barcode: '02800021580',
      name: 'Nestle Toll House Semi-Sweet Chocolate Morsels 12 oz',
      brand: 'Nestle Toll House',
      quantity: '12 oz',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 3.99,
      imageUrl:
          'https://www.kroger.com/product/images/large/front/0002800021580',
      category: 'Baking & Cooking',
      source: 'Kroger Catalog',
    ),
    '028000215808': BarcodeProductInfo(
      barcode: '028000215808',
      name: 'Nestle Toll House Semi-Sweet Chocolate Morsels 12 oz',
      brand: 'Nestle Toll House',
      quantity: '12 oz',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 3.99,
      imageUrl:
          'https://www.kroger.com/product/images/large/front/0002800021580',
      category: 'Baking & Cooking',
      source: 'Kroger Catalog',
    ),
  };

  /// Список тестовых штрихкодов для быстрого сканирования в демонстрационном режиме
  static List<BarcodeProductInfo> get sampleBarcodes =>
      _knownCatalog.values.toList();

  /// Синхронный поиск в локальном каталоге и кеше (для обратной совместимости)
  static BarcodeProductInfo? lookup(String barcode) {
    final cleaned = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    final candidateCodes = _generateBarcodeVariants(cleaned);
    for (final code in candidateCodes) {
      final item = _memoryCache[code] ?? _knownCatalog[code];
      if (item != null) return item;
    }
    return null;
  }

  /// Генерирует варианты штрихкода (с ведущими нулями, без них, UPC-A, GTIN-13, GTIN-14, с контрольной суммой)
  static List<String> _generateBarcodeVariants(String rawCode) {
    if (rawCode.isEmpty) return [];
    final digitsOnly = rawCode.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.isEmpty) return [rawCode];

    final stripped = digitsOnly.replaceFirst(RegExp(r'^0+'), '');
    final variants = <String>{
      rawCode,
      digitsOnly,
      if (stripped.isNotEmpty) stripped,
      if (digitsOnly.length <= 11) digitsOnly.padLeft(11, '0'),
      if (digitsOnly.length <= 12) digitsOnly.padLeft(12, '0'),
      if (digitsOnly.length <= 13) digitsOnly.padLeft(13, '0'),
      if (digitsOnly.length <= 14) digitsOnly.padLeft(14, '0'),
    };

    // Если код передан как 10-11 цифр (без контрольной цифры в конце), приводим к 11 знакам и вычисляем check-digit
    if (stripped.length <= 11 && stripped.isNotEmpty) {
      final base11 = stripped.padLeft(11, '0');
      final check = _computeUpcCheckDigit(base11);
      final upc12 = '$base11$check';
      variants.add(upc12);
      variants.add(upc12.padLeft(13, '0'));
      variants.add(upc12.padLeft(14, '0'));
    }

    return variants.where((c) => c.isNotEmpty).toList();
  }

  /// Вычисляет контрольную цифру по алгоритму UPC/EAN (Modulo 10)
  static int _computeUpcCheckDigit(String codeWithoutCheck) {
    int sum = 0;
    final reversed = codeWithoutCheck.split('').reversed.toList();
    for (int i = 0; i < reversed.length; i++) {
      final digit = int.tryParse(reversed[i]) ?? 0;
      sum += (i % 2 == 0) ? digit * 3 : digit;
    }
    return (10 - (sum % 10)) % 10;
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

    final candidateCodes = _generateBarcodeVariants(cleanCode);

    // 1. Проверяем кеш в оперативной памяти и локальный каталог
    for (final code in candidateCodes) {
      if (_memoryCache.containsKey(code)) {
        return _memoryCache[code];
      }
      if (_knownCatalog.containsKey(code)) {
        return _knownCatalog[code];
      }
    }

    // 2. Проверяем семейный кеш в Firestore
    if (firestore != null && familyId != null && familyId.isNotEmpty) {
      for (final code in candidateCodes) {
        try {
          final doc = await firestore
              .collection('families')
              .doc(familyId)
              .collection('barcode_cache')
              .doc(code)
              .get();

          if (doc.exists && doc.data() != null) {
            final info = BarcodeProductInfo.fromMap(doc.data()!);
            _memoryCache[cleanCode] = info;
            _memoryCache[code] = info;
            return info;
          }
        } catch (_) {
          // Продолжаем поиск во внешних базах
        }
      }
    }

    // 3. Запрос к шлюзу RapidAPI (если настроен) или Store APIs / Open Food Facts по всем вариантам
    BarcodeProductInfo? found;

    if (_rapidApiService.isConfigured) {
      found = await _rapidApiService.lookupBarcode(cleanCode);
    }

    if (found == null) {
      for (final code in candidateCodes) {
        if (preferredStore == StoreType.walmart) {
          found = await _walmartService.lookup(code);
        } else if (preferredStore == StoreType.kroger) {
          found = await _krogerService.lookup(code);
        }

        found ??= await _walmartService.lookup(code);
        found ??= await _krogerService.lookup(code);
        found ??= await _openFoodFacts.lookup(code);
        found ??= _knownCatalog[code];
        if (found != null) break;
      }
    }

    // 4. Умный фолбек для американских штрихкодов Kroger (13-значные коды формата 000...)
    if (found == null &&
        (preferredStore == StoreType.kroger ||
            cleanCode.startsWith('000') ||
            cleanCode.startsWith('00'))) {
      final kroger13 = cleanCode.padLeft(13, '0');
      if (kroger13.length == 13) {
        found = BarcodeProductInfo(
          barcode: cleanCode,
          name: 'Kroger Product #$cleanCode',
          brand: 'Kroger',
          suggestedStore: StoreType.kroger,
          imageUrl: 'https://www.kroger.com/product/images/large/front/$kroger13',
          category: 'Grocery',
          source: 'Kroger Catalog',
        );
      }
    }

    if (found != null) {
      var resolved = found;
      // Если товар найден в базе, но без фотографии, пробуем найти фото по наименованию
      if (resolved.imageUrl == null || resolved.imageUrl!.isEmpty) {
        try {
          final enriched = await searchByName(resolved.name);
          if (enriched != null &&
              enriched.imageUrl != null &&
              enriched.imageUrl!.isNotEmpty) {
            resolved = resolved.copyWith(imageUrl: enriched.imageUrl);
          }
        } catch (_) {}
      }

      _cacheAndPersist(resolved, firestore: firestore, familyId: familyId);
      return resolved;
    }

    return null;
  }

  /// Поиск информации о товаре и реального изображения по названию (текст/голос)
  ///
  /// Иерархия приоритетов:
  /// 1. Локальный кеш памяти и семейный кеш Firestore (уже проверенные товары семьи) при высоком совпадении
  /// 2. Единый розничный поиск RapidAPI (Walmart, Costco, Lidl, Carrefour, Tesco, Kroger, etc.)
  /// 3. Каталог выбранного магазина (Kroger / Walmart Products API) с оценкой релевантности
  /// 4. Open Food Facts API v2 (глобальная открытая база)
  Future<BarcodeProductInfo?> searchByName(
    String productName, {
    StoreType? preferredStore,
    FirebaseFirestore? firestore,
    String? familyId,
  }) async {
    final cleanName = productName.trim();
    if (cleanName.isEmpty || cleanName.length < 2) return null;

    // 1. Поиск лучшего совпадения в оперативной памяти и локальном проверенном каталоге
    BarcodeProductInfo? bestCached;
    double bestCacheScore = 0.0;

    for (final info in _memoryCache.values) {
      if (info.imageUrl == null || info.imageUrl!.isEmpty) continue;
      final score = ProductMatchScore.calculate(cleanName, info.name, category: info.category);
      if (score > bestCacheScore) {
        bestCacheScore = score;
        bestCached = info;
      }
    }

    for (final info in _knownCatalog.values) {
      if (info.imageUrl == null || info.imageUrl!.isEmpty) continue;
      final score = ProductMatchScore.calculate(cleanName, info.name, category: info.category);
      if (score > bestCacheScore) {
        bestCacheScore = score;
        bestCached = info;
      }
    }

    // Если в локальном кеше/каталоге найдено уверенное совпадение (>= 0.75) — возвращаем его сразу
    if (bestCached != null && bestCacheScore >= 0.75) {
      return bestCached;
    }

    // 2. Онлайн-поиск через RapidAPI (если настроен)
    if (_rapidApiService.isConfigured) {
      final rapidMatch = await _rapidApiService.searchByName(
        cleanName,
        preferredStore: preferredStore,
      );
      if (rapidMatch != null && rapidMatch.imageUrl != null && rapidMatch.imageUrl!.isNotEmpty) {
        final score = ProductMatchScore.calculate(
          cleanName,
          rapidMatch.name,
          category: rapidMatch.category,
        );
        if (score >= 0.65) {
          _cacheAndPersist(rapidMatch, firestore: firestore, familyId: familyId);
          return rapidMatch;
        }
      }
    }

    // 3. Онлайн-поиск в каталогах магазинов с приоритетом
    BarcodeProductInfo? bestOnline;
    double bestOnlineScore = 0.0;

    void evaluateOnlineCandidate(BarcodeProductInfo? candidate) {
      if (candidate == null || candidate.imageUrl == null || candidate.imageUrl!.isEmpty) return;
      final score = ProductMatchScore.calculate(cleanName, candidate.name, category: candidate.category);
      if (score > bestOnlineScore && score >= 0.50) {
        bestOnlineScore = score;
        bestOnline = candidate;
      }
    }

    if (preferredStore == StoreType.kroger) {
      evaluateOnlineCandidate(await _krogerService.searchByName(cleanName));
      if (bestOnlineScore < 0.75) {
        evaluateOnlineCandidate(await _walmartService.searchByName(cleanName));
      }
    } else {
      evaluateOnlineCandidate(await _walmartService.searchByName(cleanName));
      if (bestOnlineScore < 0.75) {
        evaluateOnlineCandidate(await _krogerService.searchByName(cleanName));
      }
    }

    // В последнюю очередь: Open Food Facts
    if (bestOnlineScore < 0.70) {
      evaluateOnlineCandidate(await _openFoodFacts.searchByName(cleanName));
    }

    if (bestOnline != null && bestOnlineScore >= 0.50) {
      if (bestOnline!.barcode.isNotEmpty) {
        _cacheAndPersist(bestOnline!, firestore: firestore, familyId: familyId);
      }
      return bestOnline;
    }

    // Если онлайн ничего подходящего не найдено, но в кеше было частичное совпадение (>= 0.60)
    if (bestCached != null && bestCacheScore >= 0.60) {
      return bestCached;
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

/// Вспомогательный алгоритм сопоставления и ранжирования релевантности наименований товаров
class ProductMatchScore {
  /// Вычисляет коэффициент релевантности (0.0 .. 1.0) между поисковым запросом и наименованием кандидата.
  static double calculate(String query, String candidateName, {String? category}) {
    final cleanQuery = _normalize(query);
    final cleanCandidate = _normalize(candidateName);

    if (cleanQuery.isEmpty || cleanCandidate.isEmpty) return 0.0;
    if (cleanQuery == cleanCandidate) return 1.0;

    final queryTokens = _tokenize(cleanQuery);
    final candidateTokens = _tokenize(cleanCandidate);

    if (queryTokens.isEmpty || candidateTokens.isEmpty) return 0.0;

    // 1. Проверяем наличие конфликтных / разрушающих категорий
    // Если кандидат содержит маркеры сладостей / шоколада / косметики, а в запросе их нет - налагаем сильный штраф.
    final hasDisruptivePenalty = _checkDisruptivePenalty(queryTokens, candidateTokens, category);

    // 2. Считаем покрытие токенов запроса (Query Recall)
    int matchedQueryTokens = 0;
    for (final qToken in queryTokens) {
      final matched = candidateTokens.any((cToken) => _tokenMatches(qToken, cToken));
      if (matched) {
        matchedQueryTokens++;
      }
    }

    if (matchedQueryTokens == 0) return 0.0;

    final double recall = matchedQueryTokens / queryTokens.length;

    // Если в запросе было несколько слов (например, "bounty coconut & milk"),
    // а кандидат содержит только одно ("milk"), то recall = 1/3 = 0.33 -> отсекаем
    if (recall < 0.6) {
      return recall * (hasDisruptivePenalty ? 0.1 : 0.4);
    }

    // 3. Точность (Precision): доля токенов кандидата, покрытая запросом
    // Исключаем из знаменателя стандартные слова-бренды и общие дескрипторы
    final meaningfulCandidateTokens =
        candidateTokens.where((t) => !_isCommonModifierOrBrand(t)).toList();
    final candCount = meaningfulCandidateTokens.isEmpty
        ? candidateTokens.length
        : meaningfulCandidateTokens.length;
    final double precision = (matchedQueryTokens / candCount).clamp(0.0, 1.0);

    // 4. Бонус за совпадение первого/главного слова
    double headwordBonus = 0.0;
    if (candidateTokens.isNotEmpty) {
      final firstCandToken = candidateTokens.first;
      if (queryTokens.any((q) => _tokenMatches(q, firstCandToken))) {
        headwordBonus = 0.2;
      } else if (candidateTokens.length > 1 &&
          queryTokens.any((q) => _tokenMatches(q, candidateTokens[1]))) {
        headwordBonus = 0.1;
      }
    }

    double score = (recall * 0.5) + (precision * 0.3) + headwordBonus;
    score = score.clamp(0.0, 1.0);

    if (hasDisruptivePenalty) {
      score *= 0.15;
    }

    return score;
  }

  static bool _tokenMatches(String q, String c) {
    if (q == c) return true;
    if (q.length >= 4 && c.length >= 4) {
      if (q.startsWith(c) || c.startsWith(q)) return true;
      final stemQ = _stem(q);
      final stemC = _stem(c);
      if (stemQ == stemC && stemQ.length >= 3) return true;
      if (stemQ.startsWith(stemC) || stemC.startsWith(stemQ)) {
        if (stemQ.length >= 4 && stemC.length >= 4) return true;
      }
    }

    final enFromQ = _ruToEnStems[q] ?? _ruToEnStems[_stem(q)];
    if (enFromQ != null && (enFromQ == c || c.startsWith(enFromQ))) return true;

    final enFromC = _ruToEnStems[c] ?? _ruToEnStems[_stem(c)];
    if (enFromC != null && (enFromC == q || q.startsWith(enFromC))) return true;

    return false;
  }

  static String _stem(String word) {
    var w = word.toLowerCase();
    final endings = [
      'ного', 'ному', 'ными', 'ный', 'ная', 'ное', 'ные', 'ных', 'ов', 'ев', 'ей',
      'ом', 'ем', 'ой', 'ей', 'ую', 'юю', 'ых', 'их', 'ым', 'им', 'ый', 'ий',
      'ая', 'яя', 'ое', 'ее', 'ые', 'ие', 'ок', 'ка', 'ки', 'ку', 'ке', 'ом',
      'ем', 'а', 'я', 'о', 'е', 'ы', 'и', 'у', 'ю'
    ];
    for (final end in endings) {
      if (w.endsWith(end) && w.length - end.length >= 3) {
        return w.substring(0, w.length - end.length);
      }
    }
    return w;
  }

  static const Map<String, String> _ruToEnStems = {
    'молок': 'milk',
    'молоч': 'milk',
    'хлеб': 'bread',
    'батон': 'bread',
    'сыр': 'cheese',
    'масл': 'butter',
    'яйц': 'egg',
    'яблок': 'apple',
    'банан': 'banana',
    'шоколад': 'chocolate',
    'кофе': 'coffee',
    'чай': 'tea',
    'вод': 'water',
    'сок': 'juice',
    'сахар': 'sugar',
    'соль': 'salt',
    'куриц': 'chicken',
    'говядин': 'beef',
    'свинин': 'pork',
    'рыб': 'fish',
    'рис': 'rice',
    'макарон': 'pasta',
    'паст': 'pasta',
    'печень': 'cookie',
    'йогурт': 'yogurt',
    'творог': 'curd',
    'сметан': 'sour cream',
  };

  static const Set<String> _confectioneryMarkers = {
    'bounty',
    'snickers',
    'mars',
    'twix',
    'kitkat',
    'chocolate',
    'chocolat',
    'candy',
    'bar',
    'wafer',
    'cookie',
    'biscuit',
    'cake',
    'pie',
    'ice cream',
    'dessert',
    'шоколад',
    'конфет',
    'батончик',
    'вафл',
    'печень',
    'торт',
    'пирог',
    'морожен',
    'десерт',
    'сладост',
  };

  static const Set<String> _cosmeticMarkers = {
    'shampoo',
    'soap',
    'lotion',
    'cream',
    'wash',
    'conditioner',
    'шампунь',
    'мыл',
    'лосьон',
    'крем',
    'чистящ',
    'порошок',
    'зубн',
    'бальзам',
    'гель',
  };

  static const Set<String> _petMarkers = {
    'dog',
    'cat',
    'pet',
    'корм',
    'собак',
    'кошек',
    'кошач',
  };

  static const Set<String> _commonModifiers = {
    'great',
    'value',
    'simple',
    'truth',
    'organic',
    'whole',
    'fresh',
    'classic',
    'original',
    'natural',
    'kroger',
    'walmart',
    'домик',
    'деревне',
    'простоквашино',
    'вкусвилл',
    'свежий',
    'свежие',
    'свежая',
    'натуральный',
  };

  static bool _isCommonModifierOrBrand(String token) {
    return _commonModifiers.contains(token) ||
        _commonModifiers.contains(_stem(token));
  }

  static bool _checkDisruptivePenalty(
    List<String> queryTokens,
    List<String> candidateTokens,
    String? category,
  ) {
    const domains = [_confectioneryMarkers, _cosmeticMarkers, _petMarkers];

    for (final domain in domains) {
      final candidateHasDomain = candidateTokens.any(
        (t) => domain.any((m) => t.contains(m) || _stem(t) == m),
      );
      final queryHasDomain = queryTokens.any(
        (t) => domain.any((m) => t.contains(m) || _stem(t) == m),
      );

      if (candidateHasDomain && !queryHasDomain) {
        return true;
      }
    }
    return false;
  }

  static String _normalize(String input) {
    var s = input.toLowerCase();
    s = _foldDiacritics(s);
    s = s.replaceAll(
        RegExp(
            r'\b\d+(\.\d+)?\s*(g|kg|ml|l|oz|lb|gal|gallon|qt|pt|ct|pack|pk|fl\s*oz|%|шт|г|кг|мл|л)\b'),
        ' ');
    s = s.replaceAll(RegExp(r'\b\d+(\.\d+)?\b'), ' ');
    s = s.replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  static String _foldDiacritics(String input) {
    var s = input;
    s = s.replaceAll(RegExp(r'[éèêëē]'), 'e');
    s = s.replaceAll(RegExp(r'[áàâäãåā]'), 'a');
    s = s.replaceAll(RegExp(r'[íìîïī]'), 'i');
    s = s.replaceAll(RegExp(r'[óòôöõøō]'), 'o');
    s = s.replaceAll(RegExp(r'[úùûüū]'), 'u');
    s = s.replaceAll(RegExp(r'[ñ]'), 'n');
    s = s.replaceAll(RegExp(r'[ç]'), 'c');
    s = s.replaceAll(RegExp(r'[ýÿ]'), 'y');
    s = s.replaceAll('ё', 'е');
    return s;
  }

  static List<String> _tokenize(String normalized) {
    return normalized.split(' ').where((w) => w.isNotEmpty).toList();
  }
}
