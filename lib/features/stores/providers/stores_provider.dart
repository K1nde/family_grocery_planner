import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/providers/family_providers.dart';
import '../models/app_store.dart';
import '../services/stores_service.dart';

/// Провайдер экземпляра сервиса магазинов
final storesServiceProvider = Provider<StoresService>((ref) {
  final familyRepo = ref.watch(familyRepositoryProvider);
  return StoresService(familyRepository: familyRepo);
});

/// Нотификатор управления пользовательскими магазинами
class CustomStoresNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    _init();
    return [];
  }

  Future<void> _init() async {
    final service = ref.read(storesServiceProvider);
    final local = await service.getLocalCustomStores();
    state = local;
  }

  /// Добавляет новый магазин в семью и локальное хранилище
  Future<bool> addStore(
    String name, {
    String? iconName,
    String? customImagePath,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;

    final service = ref.read(storesServiceProvider);
    final family = ref.read(currentFamilyProvider).value;
    final familyId = family?.id;

    final updated = await service.addCustomStore(
      cleanName,
      iconName: iconName,
      customImagePath: customImagePath,
      familyId: familyId,
      currentCustomStores: state,
    );

    state = updated;
    return true;
  }

  /// Удаляет магазин
  Future<void> deleteStore(String name) async {
    final service = ref.read(storesServiceProvider);
    final family = ref.read(currentFamilyProvider).value;
    final familyId = family?.id;

    final updated = await service.deleteCustomStore(
      name,
      familyId: familyId,
      currentCustomStores: state,
    );

    state = updated;
  }

  /// Переименовывает магазин или обновляет его иконку / картинку
  Future<void> renameStore({
    required String oldName,
    required String newName,
    String? newIconName,
    String? newCustomImagePath,
  }) async {
    final service = ref.read(storesServiceProvider);
    final family = ref.read(currentFamilyProvider).value;
    final familyId = family?.id;

    final updated = await service.renameCustomStore(
      oldName: oldName,
      newName: newName,
      newIconName: newIconName,
      newCustomImagePath: newCustomImagePath,
      familyId: familyId,
      currentCustomStores: state,
    );

    state = updated;
  }
}

/// Провайдер списка кастомных магазинов
final customStoresProvider =
    NotifierProvider<CustomStoresNotifier, List<String>>(
  CustomStoresNotifier.new,
);

/// Провайдер полного списка всех магазинов (стандартные + кастомные)
final allStoresProvider = Provider<List<AppStore>>((ref) {
  final service = ref.watch(storesServiceProvider);
  final family = ref.watch(currentFamilyProvider).value;
  final localCustomStores = ref.watch(customStoresProvider);

  return service.resolveAllStores(
    family: family,
    localCustomStores: localCustomStores,
  );
});
