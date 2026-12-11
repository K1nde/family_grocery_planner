import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/network/http_retry.dart';
import '../models/store_type.dart';
import 'barcode_local_cache.dart';
import 'kroger_product_service.dart';
import 'open_food_facts_service.dart';
import 'walmart_product_service.dart';

/// Вызов облачной функции поиска товара по штрихкоду.
typedef BarcodeCloudCaller = Future<Map<String, dynamic>> Function(
  String name,
  Map<String, dynamic> data,
);

/// Проверяет, доступна ли авторизованная сессия Firebase для вызова прокси штрихкодов.
bool isBarcodeCloudAvailable() {
  if (Firebase.apps.isEmpty) return false;
  try {
    return FirebaseAuth.instance.currentUser != null;
  } catch (_) {
    return false;
  }
}

/// Стандартный вызов Cloud Function для поиска штрихкода в регионе `us-central1`.
Future<Map<String, dynamic>> defaultBarcodeCloudCaller(
  String name,
  Map<String, dynamic> data,
) async {
  final callable =
      FirebaseFunctions.instanceFor(region: 'us-central1').httpsCallable(
    name,
    options: HttpsCallableOptions(timeout: const Duration(seconds: 6)),
  );
  final result = await callable.call<Object?>(data);
  final raw = result.data;
  return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
}

const Set<String> _retryableCloudCodes = <String>{
  'unavailable',
  'deadline-exceeded',
  'internal',
};

bool _isTransientBarcodeCloudError(Object error) {
  if (error is FirebaseFunctionsException) {
    return _retryableCloudCodes.contains(error.code);
  }
  return isRetryableNetworkError(error);
}

/// Запрашивает товар у серверной функции `lookupStoreBarcode` с фолбэком в null при сбое.
Future<BarcodeProductInfo?> lookupBarcodeViaCloud({
  required String provider,
  required String barcode,
  required StoreType fallbackStore,
  required String defaultSource,
  required BarcodeCloudCaller cloudCaller,
  required bool shouldTryCloud,
  RetrySleepFn? sleep,
}) async {
  if (!shouldTryCloud) return null;
  try {
    final raw = await runWithRetry(
      () => cloudCaller('lookupStoreBarcode', {
        'provider': provider,
        'barcode': barcode,
      }),
      shouldRetry: _isTransientBarcodeCloudError,
      maxAttempts: 2,
      initialDelay: const Duration(milliseconds: 250),
      sleep: sleep,
    );
    final productRaw = raw['product'];
    if (productRaw is Map) {
      final productMap = Map<String, dynamic>.from(productRaw);
      final name = (productMap['name'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) {
        productMap['barcode'] ??= barcode;
        productMap['suggestedStore'] ??= fallbackStore.name;
        productMap['source'] ??= defaultSource;
        return BarcodeProductInfo.fromMap(productMap);
      }
    }
  } catch (e) {
    AppLogger.warning(
      'Cloud lookupStoreBarcode ($provider) fallback',
      tag: 'BarcodeCatalog',
      error: e,
    );
  }
  return null;
}

/// Общий список собственных торговых марок Walmart для сопоставления в сервисах штрихкодов.
const List<String> kWalmartStoreBrands = [
  'great value',
  'equate',
  'marketside',
  'mainstays',
  "sam's choice",
  'sams choice',
  'freshness guaranteed',
  'spring valley',
  "parent's choice",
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

  Map<String, dynamic> toJsonMap() {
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
    };
  }

  Map<String, dynamic> toMap() {
    return {
      ...toJsonMap(),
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
    BarcodeLocalCache? localCache,
    this.defaultFirestore,
    this.defaultFamilyId,
  })  : _openFoodFacts = openFoodFactsService ?? OpenFoodFactsService(),
        _krogerService = krogerProductService ?? KrogerProductService(),
        _walmartService = walmartProductService ?? WalmartProductService(),
        _localCache = localCache ?? BarcodeLocalCache();

  final OpenFoodFactsService _openFoodFacts;
  final KrogerProductService _krogerService;
  final WalmartProductService _walmartService;
  final BarcodeLocalCache _localCache;
  final FirebaseFirestore? defaultFirestore;
  final String? defaultFamilyId;

  static const int _maxMemoryCacheEntries = 200;
  static final Map<String, BarcodeProductInfo> _memoryCache = {};

  static void clearMemoryCache() => _memoryCache.clear();

  @visibleForTesting
  static void clearMemoryCacheForTesting() => clearMemoryCache();

  /// Очищает как in-memory кэш, так и дисковый кэш штрихкодов на устройстве.
  Future<void> clearAllCaches() async {
    clearMemoryCache();
    await _localCache.clear();
  }

  static void _putInMemoryCache(String key, BarcodeProductInfo info) {
    if (_memoryCache.containsKey(key)) {
      _memoryCache.remove(key);
    } else if (_memoryCache.length >= _maxMemoryCacheEntries) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
    _memoryCache[key] = info;
  }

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

  /// Ограничивает внешний сетевой поиск (Kroger/Walmart/OFF) максимум 2 каноническими вариантами:
  /// исходным кодом и при необходимости 1 вариантом с/без ведущего нуля (UPC-12 <-> EAN-13).
  static List<String> selectExternalBarcodeVariants(
    String cleanCode,
    List<String> candidateCodes,
  ) {
    if (candidateCodes.isEmpty) {
      return cleanCode.isEmpty ? const <String>[] : <String>[cleanCode];
    }
    final digitsOnly = cleanCode.replaceAll(RegExp(r'\D'), '');
    final primary = digitsOnly.isNotEmpty ? digitsOnly : cleanCode;
    final selected = <String>[primary];

    String? toggleVariant;
    if (digitsOnly.length == 12) {
      toggleVariant = '0$digitsOnly';
    } else if ((digitsOnly.length == 13 || digitsOnly.length == 14) &&
        digitsOnly.startsWith('0')) {
      toggleVariant = digitsOnly.substring(1);
    }

    if (toggleVariant != null &&
        toggleVariant.isNotEmpty &&
        toggleVariant != primary) {
      selected.add(toggleVariant);
    }
    return selected.take(2).toList(growable: false);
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

  /// Многоуровневый онлайн-поиск (Memory -> Local Cache -> Firestore -> Store APIs -> Open Food Facts)
  Future<BarcodeProductInfo?> lookupOnline(
    String barcode, {
    StoreType? preferredStore,
    FirebaseFirestore? firestore,
    String? familyId,
  }) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return null;

    final candidateCodes = _generateBarcodeVariants(cleanCode);
    final effectiveFirestore = firestore ?? defaultFirestore;
    final effectiveFamilyId = familyId ?? defaultFamilyId;

    // 1. Проверяем кеш в оперативной памяти
    for (final code in candidateCodes) {
      if (_memoryCache.containsKey(code)) {
        final cached = _memoryCache[code]!;
        return cached;
      }
    }

    // 2. Проверяем локальный дисковый кеш устройства (SharedPreferences)
    final localProduct = await _localCache.get(candidateCodes);
    if (localProduct != null) {
      _putInMemoryCache(cleanCode, localProduct);
      if (localProduct.barcode.isNotEmpty) {
        _putInMemoryCache(localProduct.barcode, localProduct);
      }
      return localProduct;
    }

    // 3. Проверяем семейный кеш в Firestore
    if (effectiveFirestore != null &&
        effectiveFamilyId != null &&
        effectiveFamilyId.isNotEmpty) {
      for (final code in candidateCodes) {
        try {
          final doc = await effectiveFirestore
              .collection('families')
              .doc(effectiveFamilyId)
              .collection('barcode_cache')
              .doc(code)
              .get();

          if (doc.exists && doc.data() != null) {
            final info = BarcodeProductInfo.fromMap(doc.data()!);
            _putInMemoryCache(cleanCode, info);
            _putInMemoryCache(code, info);
            await _localCache.put([cleanCode, code, info.barcode], info);
            return info;
          }
        } catch (_) {
          // Продолжаем поиск во внешних базах
        }
      }
    }

    // 4. Параллельный запрос ко всем базам данных (Store APIs и Open Food Facts)
    // Для внешних API используем не более 2 канонических вариантов, чтобы избежать водопада запросов.
    final externalCodes = selectExternalBarcodeVariants(cleanCode, candidateCodes);
    BarcodeProductInfo? found;

    for (final code in externalCodes) {
      // Запускаем запросы ко всем сервисам одновременно
      final results = await Future.wait([
        _krogerService.lookup(code),
        _walmartService.lookup(code),
        _openFoodFacts.lookup(code, expandVariants: false),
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
      await _cacheAndPersist(
        found,
        requestedCode: cleanCode,
        firestore: effectiveFirestore,
        familyId: effectiveFamilyId,
      );
      return found;
    }

    return null;
  }

  /// Сохраняет товар в память, локальный кеш устройства и в семейный кеш Firestore (автообучение базы)
  Future<void> saveCustomBarcode(
    BarcodeProductInfo info, {
    FirebaseFirestore? firestore,
    String? familyId,
  }) async {
    final effectiveFirestore = firestore ?? defaultFirestore;
    final effectiveFamilyId = familyId ?? defaultFamilyId;

    _putInMemoryCache(info.barcode, info);
    await _localCache.put([info.barcode], info);

    if (effectiveFirestore != null &&
        effectiveFamilyId != null &&
        effectiveFamilyId.isNotEmpty) {
      try {
        await effectiveFirestore
            .collection('families')
            .doc(effectiveFamilyId)
            .collection('barcode_cache')
            .doc(info.barcode)
            .set(info.toMap(), SetOptions(merge: true));
      } catch (_) {
        // Игнорируем сетевые сбои сохранения кеша
      }
    }
  }

  Future<void> _cacheAndPersist(
    BarcodeProductInfo info, {
    String? requestedCode,
    FirebaseFirestore? firestore,
    String? familyId,
  }) async {
    _putInMemoryCache(info.barcode, info);
    if (requestedCode != null && requestedCode.isNotEmpty) {
      _putInMemoryCache(requestedCode, info);
    }
    await _localCache.put(
      [?requestedCode, info.barcode],
      info,
    );
    if (firestore != null && familyId != null && familyId.isNotEmpty) {
      unawaited(
        firestore
            .collection('families')
            .doc(familyId)
            .collection('barcode_cache')
            .doc(info.barcode)
            .set(info.toMap(), SetOptions(merge: true))
            .catchError((Object e) {
          AppLogger.warning(
            'Failed to persist barcode to Firestore cache',
            tag: 'BarcodeCatalog',
            error: e,
          );
        }),
      );
    }
  }
}
