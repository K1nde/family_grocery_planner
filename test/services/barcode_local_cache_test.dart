import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/services/barcode_local_cache.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('BarcodeLocalCache', () {
    test('persists products across separate cache instances (restart simulation)', () async {
      final now = DateTime.utc(2026, 12, 1, 10, 0);
      final writer = BarcodeLocalCache(clock: () => now);
      const item = BarcodeProductInfo(
        barcode: '0011110417004',
        name: 'Whole Milk 1 Gal',
        brand: 'Simple Truth',
        quantity: '1 gal',
        suggestedStore: StoreType.kroger,
        estimatedPrice: 3.99,
        imageUrl: 'https://example.com/milk.jpg',
        category: 'Dairy',
        source: 'Kroger API',
      );

      await writer.put(<String>['011110417004'], item);

      final readerAfterRestart = BarcodeLocalCache(clock: () => now);
      final restoredByNormalized =
          await readerAfterRestart.get(<String>['011110417004']);
      final restoredByCanonical =
          await readerAfterRestart.get(<String>['0011110417004']);

      expect(restoredByNormalized, isNotNull);
      expect(restoredByNormalized!.name, 'Whole Milk 1 Gal');
      expect(restoredByNormalized.suggestedStore, StoreType.kroger);
      expect(restoredByNormalized.estimatedPrice, 3.99);
      expect(restoredByCanonical, isNotNull);
      expect(restoredByCanonical!.barcode, '0011110417004');
    });

    test('expires regular entries after 30 days but preserves Custom entries up to 180 days', () async {
      var now = DateTime.utc(2026, 1, 1);
      final cache = BarcodeLocalCache(clock: () => now);

      await cache.put(
        <String>['111111111111'],
        const BarcodeProductInfo(
          barcode: '111111111111',
          name: 'Catalog Item',
          source: 'Open Food Facts',
        ),
      );
      await cache.put(
        <String>['222222222222'],
        const BarcodeProductInfo(
          barcode: '222222222222',
          name: 'User Custom Item',
          source: 'Custom',
        ),
      );

      now = DateTime.utc(2026, 2, 15); // +45 days
      expect(await cache.get(<String>['111111111111']), isNull);
      final customStillFresh = await cache.get(<String>['222222222222']);
      expect(customStillFresh, isNotNull);
      expect(customStillFresh!.name, 'User Custom Item');

      now = DateTime.utc(2026, 7, 15); // +195 days
      expect(await cache.get(<String>['222222222222']), isNull);
    });

    test('evicts oldest entries when exceeding maxEntries', () async {
      var tick = 0;
      final cache = BarcodeLocalCache(
        maxEntries: 2,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1000000 + (++tick) * 1000),
      );

      await cache.put(
        const <String>['1001'],
        const BarcodeProductInfo(barcode: '1001', name: 'First'),
      );
      await cache.put(
        const <String>['1002'],
        const BarcodeProductInfo(barcode: '1002', name: 'Second'),
      );
      await cache.put(
        const <String>['1003'],
        const BarcodeProductInfo(barcode: '1003', name: 'Third'),
      );

      expect(await cache.get(const <String>['1001']), isNull);
      expect((await cache.get(const <String>['1002']))?.name, 'Second');
      expect((await cache.get(const <String>['1003']))?.name, 'Third');
    });

    test('recovers cleanly from corrupt JSON in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        BarcodeLocalCache.prefsKey: '{not valid json',
      });

      final cache = BarcodeLocalCache();
      expect(await cache.get(const <String>['012345678905']), isNull);

      await cache.put(
        const <String>['012345678905'],
        const BarcodeProductInfo(barcode: '012345678905', name: 'Recovered'),
      );
      expect((await cache.get(const <String>['012345678905']))?.name, 'Recovered');

      final prefs = await SharedPreferences.getInstance();
      final decoded =
          jsonDecode(prefs.getString(BarcodeLocalCache.prefsKey)!) as Map;
      expect(decoded.containsKey('012345678905'), isTrue);
    });
  });
}
