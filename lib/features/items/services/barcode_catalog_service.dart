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
    final rawStore = (map['suggestedStore'] as String?)?.toLowerCase();
    final store = switch (rawStore) {
      'kroger' => StoreType.kroger,
      'other' => StoreType.other,
      _ => StoreType.walmart,
    };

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

  /// Список сохраненных в памяти штрихкодов
  static List<BarcodeProductInfo> get sampleBarcodes =>
      _memoryCache.values.toList();

  /// Синхронный поиск в локальном кеше памяти
  static BarcodeProductInfo? lookup(String barcode) {
    final cleaned = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    final candidateCodes = _generateBarcodeVariants(cleaned);
    for (final code in candidateCodes) {
      final item = _memoryCache[code];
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
    final variants = <String>{};

    // 1. В первую очередь — точный код, который передал пользователь или сканер
    variants.add(digitsOnly);
    variants.add(rawCode);

    // 2. Стандартные соответствия UPC-12 (США) и EAN-13 (Международный)
    if (digitsOnly.length == 13) {
      if (digitsOnly.startsWith('0')) {
        variants.add(digitsOnly.substring(1)); // UPC-12 без первого ведущего нуля
      }
      if (digitsOnly.startsWith('00')) {
        variants.add(digitsOnly.substring(2)); // UPC-11
      }
    } else if (digitsOnly.length == 12) {
      variants.add('0$digitsOnly'); // EAN-13 с ведущим нулем
    } else if (digitsOnly.length == 14) {
      if (digitsOnly.startsWith('00')) {
        variants.add(digitsOnly.substring(2));
      } else if (digitsOnly.startsWith('0')) {
        variants.add(digitsOnly.substring(1));
      }
    }

    // 3. Вычисляем вариант с контрольной цифрой check-digit (если значащих цифр <= 11)
    if (stripped.isNotEmpty && stripped.length <= 11) {
      final base11 = stripped.padLeft(11, '0');
      final check = _computeUpcCheckDigit(base11);
      final upc12 = '$base11$check';
      variants.add(upc12);
      variants.add('0$upc12');
    }

    if (stripped.isNotEmpty) {
      variants.add(stripped);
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

  /// Многоуровневый онлайн-поиск (Memory Cache -> Firestore -> Store APIs -> Open Food Facts)
  Future<BarcodeProductInfo?> lookupOnline(
    String barcode, {
    StoreType? preferredStore,
    FirebaseFirestore? firestore,
    String? familyId,
  }) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;

    final candidateCodes = _generateBarcodeVariants(cleanCode);

    // 1. Проверяем кеш в оперативной памяти
    for (final code in candidateCodes) {
      if (_memoryCache.containsKey(code)) {
        final cached = _memoryCache[code]!;
        return cached;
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

    // 3. Параллельный запрос ко всем базам данных (Store APIs и Open Food Facts)
    BarcodeProductInfo? found;

    for (final code in candidateCodes) {
      // Запускаем запросы ко всем сервисам одновременно
      final results = await Future.wait([
        _krogerService.lookup(code),
        _walmartService.lookup(code),
        _openFoodFacts.lookup(code),
      ]);

      final krogerProduct = results[0];
      final walmartProduct = results[1];
      final offProduct = results[2];

      // Строгий приоритет источников:
      // 1. Приоритетный магазин пользователя (Kroger или Walmart)
      // 2. Любой найденный магазин с официальной ценой и данными
      // 3. Open Food Facts — только если в магазинах товар не найден
      final storeProduct = (preferredStore == StoreType.kroger)
          ? (krogerProduct ?? walmartProduct)
          : (walmartProduct ?? krogerProduct);

      if (storeProduct != null) {
        found = storeProduct;
        break;
      }
      if (offProduct != null) {
        found = offProduct;
        break;
      }
    }

    if (found != null) {
      _cacheAndPersist(found, firestore: firestore, familyId: familyId);
      return found;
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
