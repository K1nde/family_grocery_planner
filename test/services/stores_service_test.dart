import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/services/stores_service.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppStore Model Tests', () {
    test('содержит стандартные магазины Walmart, Kroger', () {
      expect(AppStore.defaultStores.length, 2);
      expect(AppStore.walmart.name, 'Walmart');
      expect(AppStore.walmart.storeType, StoreType.walmart);
      expect(AppStore.kroger.name, 'Kroger');
      expect(AppStore.kroger.storeType, StoreType.kroger);
    });

    test('создает кастомный магазин с флагом isCustom = true', () {
      final store = AppStore.custom('Costco');
      expect(store.name, 'Costco');
      expect(store.id, 'Costco');
      expect(store.isCustom, isTrue);
      expect(store.storeType, StoreType.other);
    });

    test('сериализуется и десериализуется в Map', () {
      final store = AppStore.custom('ВкусВилл');
      final map = store.toMap();
      final fromMap = AppStore.fromMap(map);
      expect(fromMap.name, 'ВкусВилл');
      expect(fromMap.isCustom, isTrue);
    });
  });

  group('StoresService Tests', () {
    late StoresService service;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      service = StoresService();
    });

    test('resolveAllStores возвращает стандартные магазины при пустом списке', () {
      final stores = service.resolveAllStores();
      expect(stores.length, 2);
      expect(stores[0].name, 'Walmart');
      expect(stores[1].name, 'Kroger');
    });

    test('resolveAllStores объединяет магазины семьи и локальные магазины без дубликатов', () {
      const family = Family(
        id: 'fam_1',
        name: 'Family',
        ownerId: 'owner_1',
        inviteCode: 'ABC123',
        customStores: ['Costco', 'Trader Joe\'s'],
      );

      final stores = service.resolveAllStores(
        family: family,
        localCustomStores: ['Costco', 'Target', 'ВкусВилл'],
      );

      expect(stores.length, 6); // 2 standard + 4 unique custom
      final names = stores.map((s) => s.name).toList();
      expect(names, containsAll(['Walmart', 'Kroger', 'Costco', 'Trader Joe\'s', 'Target', 'ВкусВилл']));
    });

    test('addCustomStore добавляет новый магазин и сохраняет в SharedPreferences', () async {
      final updated = await service.addCustomStore(
        'Costco',
        currentCustomStores: [],
      );

      expect(updated, ['Costco']);

      final local = await service.getLocalCustomStores();
      expect(local, ['Costco']);
    });

    test('addCustomStore не добавляет дубликаты и стандартные магазины', () async {
      var list = await service.addCustomStore(
        'Costco',
        currentCustomStores: ['Costco'],
      );
      expect(list.length, 1);

      list = await service.addCustomStore(
        'costco', // регистронезависимый дубликат
        currentCustomStores: ['Costco'],
      );
      expect(list.length, 1);

      list = await service.addCustomStore(
        'Walmart', // стандартный магазин
        currentCustomStores: ['Costco'],
      );
      expect(list.length, 1);
    });

    test('deleteCustomStore удаляет магазин из списка', () async {
      final updated = await service.deleteCustomStore(
        'Costco',
        currentCustomStores: ['Costco', 'Target'],
      );

      expect(updated, ['Target']);

      final local = await service.getLocalCustomStores();
      expect(local, ['Target']);
    });

    test('renameCustomStore переименовывает магазин и обновляет иконку', () async {
      final updated = await service.renameCustomStore(
        oldName: 'Costco',
        newName: 'Costco Wholesale',
        newIconName: 'warehouse',
        currentCustomStores: ['Costco', 'Target'],
      );

      expect(updated.length, 2);
      final store = StoresService.deserializeStore(updated[0]);
      expect(store.name, 'Costco Wholesale');
      expect(store.iconName, 'warehouse');
    });

    test('сериализует и десериализует магазины с иконками и путями к фото', () {
      final custom = AppStore.custom(
        'ВкусВилл',
        iconName: 'apple',
        customImagePath: '/path/to/image.jpg',
      );
      final serialized = StoresService.serializeStore(custom);
      final restored = StoresService.deserializeStore(serialized);

      expect(restored.name, 'ВкусВилл');
      expect(restored.iconName, 'apple');
      expect(restored.customImagePath, '/path/to/image.jpg');
      expect(restored.hasCustomImage, isTrue);
    });

    test('StoreIcons возвращает корректные IconData', () {
      expect(StoreIcons.getIcon('storefront'), isNotNull);
      expect(StoreIcons.getIcon('warehouse'), isNotNull);
      expect(StoreIcons.getIcon('apple'), isNotNull);
      expect(StoreIcons.getIcon('unknown_non_existent'), StoreIcons.getIcon('storefront'));
    });

    test('renameCustomStore накапливает алиасы при повторном переименовании и сохраняет renames', () async {
      final step1 = await service.renameCustomStore(
        oldName: 'StoreA',
        newName: 'StoreB',
        currentCustomStores: ['StoreA', 'Target'],
      );
      final step2 = await service.renameCustomStore(
        oldName: 'StoreB',
        newName: 'StoreC',
        currentCustomStores: step1,
      );

      final store = StoresService.deserializeStore(step2[0]);
      expect(store.name, 'StoreC');
      expect(store.aliases, containsAll(['storea', 'storeb']));

      final persistedRenames = await service.getLocalStoreRenames();
      expect(persistedRenames['storea'], 'StoreC');
      expect(persistedRenames['storeb'], 'StoreC');
    });

    test('resolveAllStores игнорирует устаревшее семейное имя, присутствующее в алиасах локального магазина', () {
      const family = Family(
        id: 'fam_1',
        name: 'Family',
        ownerId: 'owner_1',
        inviteCode: 'ABC123',
        customStores: ['StoreA'],
      );
      final localRenamed = StoresService.serializeStore(
        AppStore.custom('StoreC', aliases: ['storea', 'storeb']),
      );

      final stores = service.resolveAllStores(
        family: family,
        localCustomStores: [localRenamed],
      );

      final customNames = stores.where((s) => s.isCustom).map((s) => s.name).toList();
      expect(customNames, ['StoreC']);
    });
  });
}
