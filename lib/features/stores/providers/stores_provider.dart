import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/locale_provider.dart';
import '../../family/presentation/providers/family_providers.dart';
import '../../items/providers/items_providers.dart';
import '../models/app_store.dart';
import '../services/stores_service.dart';

bool get _isFirebaseInitialized => Firebase.apps.isNotEmpty;

/// Провайдер экземпляра сервиса магазинов
final storesServiceProvider = Provider<StoresService>((ref) {
  final familyRepo =
      _isFirebaseInitialized ? ref.watch(familyRepositoryProvider) : null;
  return StoresService(familyRepository: familyRepo);
});

/// Хранит историю переименований магазинов (`oldLower -> newName`),
/// синхронизированную с локальным хранилищем, чтобы карточки товаров,
/// фильтры и формы мгновенно отображали новое имя.
class StoreRenamesNotifier extends Notifier<Map<String, String>> {
  int _initGeneration = 0;

  @override
  Map<String, String> build() {
    _init();
    return const {};
  }

  Future<void> _init() async {
    final generation = ++_initGeneration;
    final service = ref.read(storesServiceProvider);
    final persisted = await service.getLocalStoreRenames();
    if (generation != _initGeneration || persisted.isEmpty) return;

    final merged = Map<String, String>.from(persisted);
    for (final entry in state.entries) {
      merged[entry.key] = entry.value;
    }
    state = merged;
  }

  void mergePersistedRenames(Map<String, String> persisted) {
    if (persisted.isEmpty) return;
    final merged = Map<String, String>.from(persisted);
    for (final entry in state.entries) {
      merged[entry.key] = entry.value;
    }
    state = merged;
  }

  void recordRename(
    String oldName,
    String newName, {
    Iterable<String> aliases = const [],
  }) {
    _initGeneration++;
    final cleanOld =
        StoresService.extractStoreName(oldName).trim().toLowerCase();
    final cleanNew = StoresService.extractStoreName(newName).trim();
    if (cleanOld.isEmpty || cleanNew.isEmpty) {
      return;
    }
    final cleanNewLower = cleanNew.toLowerCase();
    if (cleanOld == cleanNewLower && aliases.isEmpty) {
      return;
    }
    final next = Map<String, String>.from(state);
    for (final entry in next.entries.toList()) {
      if (entry.value.trim().toLowerCase() == cleanOld) {
        if (entry.key == cleanNewLower) {
          next.remove(entry.key);
        } else {
          next[entry.key] = cleanNew;
        }
      }
    }
    next.remove(cleanNewLower);
    if (cleanOld != cleanNewLower) {
      next[cleanOld] = cleanNew;
    }
    for (final alias in aliases) {
      final lowerAlias = alias.trim().toLowerCase();
      if (lowerAlias.isNotEmpty && lowerAlias != cleanNewLower) {
        next[lowerAlias] = cleanNew;
      }
    }
    state = next;
    ref.read(storesServiceProvider).saveLocalStoreRenames(next);
  }

  void clearRenameFor(String storeName) {
    final lower = StoresService.extractStoreName(storeName).trim().toLowerCase();
    if (lower.isEmpty || !state.containsKey(lower)) return;
    _initGeneration++;
    final next = Map<String, String>.from(state)..remove(lower);
    state = next;
    ref.read(storesServiceProvider).saveLocalStoreRenames(next);
  }
}

final storeRenamesProvider =
    NotifierProvider<StoreRenamesNotifier, Map<String, String>>(
  StoreRenamesNotifier.new,
);

/// Разрешает актуальное имя магазина с учётом переименований и списка [allStores].
String resolveSyncedStoreKey(
  String rawStoreKey,
  Map<String, String> renames,
  List<AppStore> allStores,
) {
  final extracted = StoresService.extractStoreName(rawStoreKey).trim();
  if (extracted.isEmpty) return '';

  var renamed = extracted;
  var hops = 0;
  while (hops < 5) {
    final mapped = renames[renamed.trim().toLowerCase()];
    if (mapped == null ||
        mapped.trim().isEmpty ||
        mapped.trim().toLowerCase() == renamed.trim().toLowerCase()) {
      break;
    }
    renamed = mapped.trim();
    hops++;
  }

  final lower = extracted.toLowerCase();
  final renamedLower = renamed.toLowerCase();

  for (final s in allStores) {
    final storeNameLower = s.name.trim().toLowerCase();
    if (renames.containsKey(storeNameLower)) continue;
    if (s.id.trim().toLowerCase() == renamedLower ||
        storeNameLower == renamedLower ||
        s.aliases.contains(lower) ||
        s.aliases.contains(renamedLower)) {
      return s.name;
    }
  }

  final isStandardOrEmpty = lower.isEmpty ||
      lower == 'walmart' ||
      lower == 'kroger' ||
      lower == 'other' ||
      lower == 'without_store' ||
      lower == 'другой';
  if (!isStandardOrEmpty && renamedLower == lower) {
    final activeCustomStores = allStores
        .where(
          (s) =>
              s.isCustom &&
              s.name.trim().toLowerCase() != 'walmart' &&
              s.name.trim().toLowerCase() != 'kroger' &&
              !renames.containsKey(s.name.trim().toLowerCase()),
        )
        .toList();
    if (activeCustomStores.length == 1) {
      return activeCustomStores.first.name;
    }
  }

  return renamed;
}

/// Нотификатор управления пользовательскими магазинами
class CustomStoresNotifier extends Notifier<List<String>> {
  int _initGeneration = 0;

  @override
  List<String> build() {
    final familyAsync =
        _isFirebaseInitialized ? ref.watch(currentFamilyProvider) : null;
    final family = familyAsync?.value;
    final isFamilyLoading = _isFirebaseInitialized &&
        (familyAsync == null ||
            (familyAsync.isLoading && !familyAsync.hasValue));
    final canSeedDefaults =
        !_isFirebaseInitialized || (!isFamilyLoading && family != null);
    final familyStores = family?.customStores ?? [];
    _init(familyStores, canSeedDefaults: canSeedDefaults);
    return familyStores;
  }

  Future<void> _init(
    List<String> familyStores, {
    required bool canSeedDefaults,
  }) async {
    final generation = ++_initGeneration;
    final service = ref.read(storesServiceProvider);
    final localRenames = await service.getLocalStoreRenames();
    if (generation != _initGeneration) return;
    if (localRenames.isNotEmpty) {
      ref.read(storeRenamesProvider.notifier).mergePersistedRenames(localRenames);
    }

    final local = await service.getLocalCustomStores();
    if (generation != _initGeneration) return;
    final renames = {
      ...localRenames,
      ...ref.read(storeRenamesProvider),
    };

    final map = <String, String>{};
    final localAliases = <String>{};
    for (final s in local) {
      final store = StoresService.deserializeStore(s);
      final name = store.name.trim().toLowerCase();
      if (name.isNotEmpty) {
        map[name] = s;
        localAliases.addAll(store.aliases);
      }
    }
    for (final s in familyStores) {
      final store = StoresService.deserializeStore(s);
      final name = store.name.trim().toLowerCase();
      if (name.isEmpty) continue;
      if (renames.containsKey(name) || localAliases.contains(name)) {
        continue;
      }
      for (final alias in store.aliases) {
        if (map.containsKey(alias) && !localAliases.contains(name)) {
          map.remove(alias);
        }
      }
      if (!map.containsKey(name)) {
        map[name] = s;
      } else if (store.aliases.isNotEmpty) {
        final existingStore = StoresService.deserializeStore(map[name]!);
        final mergedAliases = <String>{...existingStore.aliases, ...store.aliases}
          ..removeWhere((a) => a.isEmpty || a == name);
        if (mergedAliases.length > existingStore.aliases.length) {
          map[name] = StoresService.serializeStore(
            AppStore.custom(
              existingStore.name,
              id: existingStore.id,
              iconName: existingStore.iconName,
              customImagePath: existingStore.customImagePath,
              colorValue: existingStore.colorValue,
              aliases: mergedAliases.toList(),
            ),
          );
        }
      }
    }

    if (map.isEmpty && canSeedDefaults) {
      final alreadySeeded = await service.hasSeededDefaultStores();
      if (generation != _initGeneration) return;
      if (!alreadySeeded) {
        final seeded = await service.seedDefaultStores(
          locale: ref.read(localeProvider),
          familyId: _resolveFamilyId(),
        );
        if (generation != _initGeneration) return;
        state = seeded;
        return;
      }
    } else if (map.isNotEmpty) {
      await service.markDefaultStoresSeeded();
      if (generation != _initGeneration) return;
    }

    state = map.values.toList();
  }

  String? _resolveFamilyId() {
    if (!_isFirebaseInitialized) return null;
    final family = ref.read(currentFamilyProvider).value;
    final activeListFamilyId = ref.read(activeShoppingListProvider)?.familyId;
    return family?.id ??
        ref.read(currentFamilyIdProvider) ??
        (activeListFamilyId != null && activeListFamilyId.isNotEmpty
            ? activeListFamilyId
            : null);
  }

  /// Добавляет новый магазин в семью и локальное хранилище
  Future<bool> addStore(
    String name, {
    String? iconName,
    String? customImagePath,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;

    _initGeneration++;
    final service = ref.read(storesServiceProvider);
    final familyId = _resolveFamilyId();
    final renamesNotifier = ref.read(storeRenamesProvider.notifier);

    final updated = await service.addCustomStore(
      cleanName,
      iconName: iconName,
      customImagePath: customImagePath,
      familyId: familyId,
      currentCustomStores: state,
    );

    renamesNotifier.clearRenameFor(cleanName);
    state = updated;
    return true;
  }

  /// Удаляет магазин
  Future<void> deleteStore(String name) async {
    _initGeneration++;
    final service = ref.read(storesServiceProvider);
    final familyId = _resolveFamilyId();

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
    _initGeneration++;
    final service = ref.read(storesServiceProvider);
    final familyId = _resolveFamilyId();
    final itemsRepo =
        _isFirebaseInitialized ? ref.read(itemsRepositoryProvider) : null;
    final renamesNotifier = ref.read(storeRenamesProvider.notifier);

    final updated = await service.renameCustomStore(
      oldName: oldName,
      newName: newName,
      newIconName: newIconName,
      newCustomImagePath: newCustomImagePath,
      familyId: familyId,
      currentCustomStores: state,
    );

    final cleanNewLower =
        StoresService.extractStoreName(newName).trim().toLowerCase();
    final renamedStore = updated
        .map(StoresService.deserializeStore)
        .where((s) => s.name.trim().toLowerCase() == cleanNewLower)
        .firstOrNull;
    final aliases = renamedStore?.aliases ?? const <String>[];

    renamesNotifier.recordRename(oldName, newName, aliases: aliases);
    state = updated;

    if (itemsRepo != null && familyId != null && familyId.isNotEmpty) {
      try {
        await itemsRepo.renameItemsStore(
          familyId: familyId,
          oldName: oldName,
          newName: newName,
          aliases: aliases.toSet(),
          healOrphanedCustomStores: updated.length == 1,
        );
      } catch (_) {}
    }
  }
}

/// Провайдер списка кастомных магазинов
final customStoresProvider =
    NotifierProvider<CustomStoresNotifier, List<String>>(
  CustomStoresNotifier.new,
);

/// Провайдер полного единого списка магазинов семьи
final allStoresProvider = Provider<List<AppStore>>((ref) {
  final service = ref.watch(storesServiceProvider);
  final localCustomStores = ref.watch(customStoresProvider);

  return service.resolveAllStores(
    localCustomStores: localCustomStores,
  );
});
