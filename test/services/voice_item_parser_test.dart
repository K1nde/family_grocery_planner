import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/services/voice_item_parser.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VoiceItemParser Tests', () {
    test('парсит полное русскоязычное голосовое сообщение', () {
      const phrase = 'Купить молоко 2 пачки по 85 рублей в Волмарт, жирность 3.2%';
      final result = VoiceItemParser.parse(phrase);

      expect(result.name.toLowerCase().contains('молоко'), isTrue);
      expect(result.quantity, 2);
      expect(result.unit, 'пач');
      expect(result.estimatedPrice, 85.0);
      expect(result.store, StoreType.walmart);
      expect(result.note, isNotNull);
      expect(result.note!.contains('3.2%'), isTrue);
    });

    test('парсит текстовые числительные и магазин', () {
      const phrase = 'две пачки печенья в крогер за 120р';
      final result = VoiceItemParser.parse(phrase);

      expect(result.name.toLowerCase().contains('печенье'), isTrue);
      expect(result.quantity, 2);
      expect(result.unit, 'пач');
      expect(result.estimatedPrice, 120.0);
      expect(result.store, StoreType.kroger);
    });

    test('парсит составные числительные (двадцать пять)', () {
      const phrase = 'двадцать пять яблок по 15 рублей в волмарт';
      final result = VoiceItemParser.parse(phrase);

      expect(result.name.toLowerCase().contains('яблоки'), isTrue);
      expect(result.quantity, 25);
      expect(result.estimatedPrice, 15.0);
      expect(result.store, StoreType.walmart);
    });

    test('парсит специальные количества (дюжина, десяток, пару)', () {
      const phrase1 = 'дюжина яиц в волмарт за 4 доллара';
      final res1 = VoiceItemParser.parse(phrase1);
      expect(res1.name.toLowerCase().contains('яйца'), isTrue);
      expect(res1.quantity, 12);
      expect(res1.estimatedPrice, 4.0);

      const phrase2 = 'пару банок кофе за 300';
      final res2 = VoiceItemParser.parse(phrase2);
      expect(res2.name.toLowerCase().contains('кофе'), isTrue);
      expect(res2.quantity, 2);
      expect(res2.unit, 'бан');
      expect(res2.estimatedPrice, 300.0);
    });

    test('парсит рубли с копейками', () {
      const phrase = 'Творог 1 пачка 89 рублей 50 копеек в крогер';
      final result = VoiceItemParser.parse(phrase);

      expect(result.name.toLowerCase().contains('творог'), isTrue);
      expect(result.quantity, 1);
      expect(result.estimatedPrice, 89.50);
      expect(result.store, StoreType.kroger);
    });

    test('лемматизирует продукты из родительного падежа', () {
      const phrase = 'Взять 3 кг бананов';
      final result = VoiceItemParser.parse(phrase);

      expect(result.name.contains('Бананы'), isTrue);
      expect(result.quantity, 3);
      expect(result.unit, 'кг');
    });

    test('парсит простое название без цены и количества', () {
      const phrase = 'Бананы';
      final result = VoiceItemParser.parse(phrase);

      expect(result.name, 'Бананы');
      expect(result.quantity, 1);
      expect(result.estimatedPrice, isNull);
    });

    test('парсит англоязычную фразу', () {
      const phrase = 'Buy 3 packs of apples for \$4.50 at walmart take fresh';
      final result = VoiceItemParser.parse(phrase);

      expect(result.name.toLowerCase().contains('apples'), isTrue);
      expect(result.quantity, 3);
      expect(result.unit, 'пач');
      expect(result.estimatedPrice, 4.50);
      expect(result.store, StoreType.walmart);
      expect(result.note != null && result.note!.contains('fresh'), isTrue);
    });

    test('парсит несколько товаров из одной фразы (parseMultiple)', () {
      const multiPhrase = 'Молоко 2 шт за 80р в волмарт; Хлеб 1 шт; Сыр за 200р в крогер';
      final items = VoiceItemParser.parseMultiple(multiPhrase);

      expect(items.length, 3);
      expect(items[0].name.toLowerCase().contains('молоко'), isTrue);
      expect(items[0].quantity, 2);
      expect(items[0].estimatedPrice, 80.0);
      expect(items[0].store, StoreType.walmart);

      expect(items[1].name.toLowerCase().contains('хлеб'), isTrue);
      expect(items[1].quantity, 1);

      expect(items[2].name.toLowerCase().contains('сыр'), isTrue);
      expect(items[2].estimatedPrice, 200.0);
      expect(items[2].store, StoreType.kroger);
    });

    test('парсит разговорные мультитоварные фразы с союзами "и" и запятыми', () {
      const phrase1 = 'купи 2 пачки молока и хлеб в крогер';
      final items1 = VoiceItemParser.parseMultiple(phrase1);
      expect(items1.length, 2);
      expect(items1[0].name.toLowerCase().contains('молоко'), isTrue);
      expect(items1[0].quantity, 2);
      expect(items1[0].unit, 'пач');
      expect(items1[0].store, StoreType.kroger);
      expect(items1[1].name.toLowerCase().contains('хлеб'), isTrue);
      expect(items1[1].quantity, 1);
      expect(items1[1].store, StoreType.kroger);

      const phrase2 = 'сыр, масло, яйца и сок';
      final items2 = VoiceItemParser.parseMultiple(phrase2);
      expect(items2.length, 4);
      expect(items2[0].name.contains('Сыр'), isTrue);
      expect(items2[1].name.contains('Масло'), isTrue);
      expect(items2[2].name.contains('Яйца'), isTrue);
      expect(items2[3].name.contains('Сок'), isTrue);
    });

    test('парсит сплошную диктовку списка без союзов и знаков препинания', () {
      const phrase = 'молоко две пачки 30 рублей хлеб одна булка масло растительное';
      final items = VoiceItemParser.parseMultiple(phrase);

      expect(items.length, 3);
      expect(items[0].name, 'Молоко');
      expect(items[0].quantity, 2);
      expect(items[0].unit, 'пач');
      expect(items[0].estimatedPrice, 30.0);

      expect(items[1].name, 'Хлеб');
      expect(items[1].quantity, 1);
      expect(items[1].unit, 'шт');

      expect(items[2].name, 'Масло растительное');
      expect(items[2].quantity, 1);
    });

    test('парсит перечисление нескольких товаров с количествами без союзов', () {
      const phrase = '2 молока 3 хлеба 1 масло в крогер';
      final items = VoiceItemParser.parseMultiple(phrase);

      expect(items.length, 3);
      expect(items[0].name, 'Молоко');
      expect(items[0].quantity, 2);
      expect(items[0].store, StoreType.kroger);

      expect(items[1].name, 'Хлеб');
      expect(items[1].quantity, 3);
      expect(items[1].store, StoreType.kroger);

      expect(items[2].name, 'Масло');
      expect(items[2].quantity, 1);
      expect(items[2].store, StoreType.kroger);
    });

    test('парсит сложные фразы с единицами измерения и склонениями', () {
      const phrase1 = 'три бутылки кефира по 75 рублей в крогере';
      final res1 = VoiceItemParser.parse(phrase1);
      expect(res1.name.contains('Кефир'), isTrue);
      expect(res1.quantity, 3);
      expect(res1.unit, 'бут');
      expect(res1.estimatedPrice, 75.0);
      expect(res1.store, StoreType.kroger);

      const phrase2 = 'полтора килограмма яблок за 150';
      final res2 = VoiceItemParser.parse(phrase2);
      expect(res2.name.contains('Яблоки'), isTrue);
      expect(res2.quantity, 2);
      expect(res2.unit, 'кг');
      expect(res2.estimatedPrice, 150.0);

      const phrase3 = 'сорок две коробки конфет в волмарт';
      final res3 = VoiceItemParser.parse(phrase3);
      expect(res3.name.contains('Конфеты'), isTrue);
      expect(res3.quantity, 42);
      expect(res3.unit, 'кор');
      expect(res3.store, StoreType.walmart);
    });

    test('ParsedItemData serialization roundtrip', () {
      const original = ParsedItemData(
        name: 'Органическое молоко',
        quantity: 2,
        unit: 'пач',
        estimatedPrice: 95.5,
        store: StoreType.kroger,
        note: 'свежее',
        rawTranscript: 'test',
        confidence: 0.98,
        isAiParsed: true,
      );

      final map = original.toMap();
      final restored = ParsedItemData.fromMap(map);

      expect(restored.name, original.name);
      expect(restored.quantity, original.quantity);
      expect(restored.unit, original.unit);
      expect(restored.estimatedPrice, original.estimatedPrice);
      expect(restored.store, original.store);
      expect(restored.note, original.note);
      expect(restored.isAiParsed, original.isAiParsed);
    });

    test('parseMultipleWithAi использует серверный parseVoiceItems и откатывается к локальному парсеру при сбое',
        () async {
      final emptyResult = await VoiceItemParser.parseMultipleWithAi('   ');
      expect(emptyResult, isEmpty);

      final aiItems = await VoiceItemParser.parseMultipleWithAi(
        'купи две пачки молока и хлеб в крогер',
        languageCode: 'ru',
        isCloudAvailable: () => true,
        cloudCaller: (name, data) async {
          expect(name, 'parseVoiceItems');
          expect(data['transcript'], 'купи две пачки молока и хлеб в крогер');
          expect(data['locale'], 'ru');
          return {
            'items': [
              {
                'name': 'Молоко',
                'quantity': 2,
                'unit': 'пач',
                'store': 'kroger',
              },
              {
                'name': 'Хлеб',
                'quantity': 1,
                'store': 'kroger',
              },
            ],
          };
        },
      );
      expect(aiItems, hasLength(2));
      expect(aiItems[0].name, 'Молоко');
      expect(aiItems[0].quantity, 2);
      expect(aiItems[0].store, StoreType.kroger);
      expect(aiItems[0].isAiParsed, isTrue);

      final fallbackItems = await VoiceItemParser.parseMultipleWithAi(
        'сыр и масло в волмарт',
        isCloudAvailable: () => true,
        cloudCaller: (_, _) async => throw Exception('unavailable'),
      );
      expect(fallbackItems, hasLength(2));
      expect(fallbackItems.every((e) => !e.isAiParsed), isTrue);
    });
  });

  group('BarcodeCatalogService Tests', () {
    test('сохраняет и находит товар в кеше', () async {
      final service = BarcodeCatalogService();
      const item = BarcodeProductInfo(
        barcode: '111222333444',
        name: 'Тестовый товар',
        estimatedPrice: 50.0,
      );
      await service.saveCustomBarcode(item);

      final info = BarcodeCatalogService.lookup('111222333444');
      expect(info, isNotNull);
      expect(info!.name, 'Тестовый товар');
      expect(info.estimatedPrice, 50.0);
    });

    test('возвращает null для неизвестного штрихкода', () {
      final info = BarcodeCatalogService.lookup('0000000000000');
      expect(info, isNull);
    });
  });
}
