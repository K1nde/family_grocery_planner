import '../../../ui/components/fields/store_selector.dart';

class BarcodeProductInfo {
  const BarcodeProductInfo({
    required this.barcode,
    required this.name,
    this.suggestedStore = StoreType.walmart,
    this.estimatedPrice,
    this.category,
  });

  final String barcode;
  final String name;
  final StoreType suggestedStore;
  final double? estimatedPrice;
  final String? category;
}

/// Сервис сопоставления штрихкодов с базой продуктов питания и хозтоваров
class BarcodeCatalogService {
  static const Map<String, BarcodeProductInfo> _knownCatalog = {
    '4600123456789': BarcodeProductInfo(
      barcode: '4600123456789',
      name: 'Молоко Домик в деревне 3.2% 930мл',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 89.0,
      category: 'Молочные продукты',
    ),
    '4601234567890': BarcodeProductInfo(
      barcode: '4601234567890',
      name: 'Хлеб Бородинский нарезка 400г',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 48.0,
      category: 'Выпечка',
    ),
    '4602345678901': BarcodeProductInfo(
      barcode: '4602345678901',
      name: 'Яйца куриные С0 десяток',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 125.0,
      category: 'Бакалея',
    ),
    '4603456789012': BarcodeProductInfo(
      barcode: '4603456789012',
      name: 'Сыр Российский 45% 200г',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 185.0,
      category: 'Сыры',
    ),
    '4604567890123': BarcodeProductInfo(
      barcode: '4604567890123',
      name: 'Бананы свежие 1кг',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 140.0,
      category: 'Фрукты и овощи',
    ),
    '4605678901234': BarcodeProductInfo(
      barcode: '4605678901234',
      name: 'Масло сливочное 82.5% 180г',
      suggestedStore: StoreType.kroger,
      estimatedPrice: 195.0,
      category: 'Молочные продукты',
    ),
    '4606789012345': BarcodeProductInfo(
      barcode: '4606789012345',
      name: 'Кофе молотый Jacobs Monarch 250г',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 380.0,
      category: 'Напитки',
    ),
    '4607890123456': BarcodeProductInfo(
      barcode: '4607890123456',
      name: 'Шоколад Ritter Sport молочный с фундуком 100г',
      suggestedStore: StoreType.other,
      estimatedPrice: 160.0,
      category: 'Сладости',
    ),
    '012345678905': BarcodeProductInfo(
      barcode: '012345678905',
      name: 'Organic Whole Milk 1 Gallon',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 4.29,
      category: 'Dairy',
    ),
    '078742351864': BarcodeProductInfo(
      barcode: '078742351864',
      name: 'Great Value White Bread 20oz',
      suggestedStore: StoreType.walmart,
      estimatedPrice: 1.48,
      category: 'Bakery',
    ),
  };

  /// Список тестовых штрихкодов для быстрого сканирования в демонстрационном режиме
  static List<BarcodeProductInfo> get sampleBarcodes =>
      _knownCatalog.values.toList();

  /// Поиск информации о товаре по штрихкоду
  static BarcodeProductInfo? lookup(String barcode) {
    final cleaned = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    return _knownCatalog[cleaned];
  }
}
