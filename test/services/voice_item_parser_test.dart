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
      expect(result.estimatedPrice, 85.0);
      expect(result.store, StoreType.walmart);
      expect(result.note, isNotNull);
      expect(result.note!.contains('3.2%'), isTrue);
    });

    test('парсит текстовые числительные и магазин', () {
      const phrase = 'две пачки печенья в крогер за 120р';
      final result = VoiceItemParser.parse(phrase);

      expect(result.name.toLowerCase().contains('печенья'), isTrue);
      expect(result.quantity, 2);
      expect(result.estimatedPrice, 120.0);
      expect(result.store, StoreType.kroger);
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
      expect(result.estimatedPrice, 4.50);
      expect(result.store, StoreType.walmart);
      expect(result.note != null && result.note!.contains('fresh'), isTrue);
    });
  });

  group('BarcodeCatalogService Tests', () {
    test('находит существующий штрихкод', () {
      final info = BarcodeCatalogService.lookup('4600123456789');
      expect(info, isNotNull);
      expect(info!.name.contains('Молоко'), isTrue);
      expect(info.estimatedPrice, 89.0);
    });

    test('возвращает null для неизвестного штрихкода', () {
      final info = BarcodeCatalogService.lookup('9999999999999');
      expect(info, isNull);
    });

    test('содержит список тестовых штрихкодов', () {
      expect(BarcodeCatalogService.sampleBarcodes.isNotEmpty, isTrue);
    });
  });
}
