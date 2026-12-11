import 'dart:async';

import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/locale_provider.dart';
import '../../../core/logging/app_logger.dart';
import '../../../models/family.dart';
import '../../family/presentation/providers/family_providers.dart';
import '../../items/providers/items_providers.dart';
import '../models/app_store.dart';
import '../services/stores_service.dart';

/// Провайдер экземпляра сервиса магазинов
final storesServiceProvider = Provider<StoresService>((ref) {
  final syncEnabled = ref.watch(familySyncEnabledProvider);
  final familyRepo = syncEnabled ? ref.watch(familyRepositoryProvider) : null;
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
    if (!ref.mounted || generation != _initGeneration || persisted.isEmpty) {
      return;
    }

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

  return renamed;
}

@immutable
class FamilyStoresSlice {
  const FamilyStoresSlice({
    required this.hasFamilyData,
    required this.canSeedDefaults,
    required this.customStores,
  });

  final bool hasFamilyData;
  final bool canSeedDefaults;
  final List<String> customStores;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FamilyStoresSlice &&
          runtimeType == other.runtimeType &&
          hasFamilyData == other.hasFamilyData &&
          canSeedDefaults == other.canSeedDefaults &&
          listEquals(customStores, other.customStores);

  @override
  int get hashCode =>
      Object.hash(hasFamilyData, canSeedDefaults, Object.hashAll(customStores));
}

FamilyStoresSlice selectFamilyStoresSlice(AsyncValue<Family?> familyAsync) {
  final family = familyAsync.value;
  final isFamilyLoading = familyAsync.isLoading && !familyAsync.hasValue;
  return FamilyStoresSlice(
    hasFamilyData: family != null,
    canSeedDefaults: !isFamilyLoading && family != null,
    customStores: family?.customStores ?? const <String>[],
  );
}

/// Нотификатор управления пользовательскими магазинами
class CustomStoresNotifier extends Notifier<List<String>> {
  int _initGeneration = 0;

  @override
  List<String> build() {
    final syncEnabled = ref.watch(familySyncEnabledProvider);
    final slice = syncEnabled
        ? ref.watch(currentFamilyProvider.select(selectFamilyStoresSlice))
        : const FamilyStoresSlice(
            hasFamilyData: false,
            canSeedDefaults: true,
            customStores: <String>[],
          );
    final familyStores = List<String>.from(slice.customStores);
    _init(
      familyStores,
      hasFamilyData: slice.hasFamilyData,
      canSeedDefaults: slice.canSeedDefaults,
    );
    return familyStores;
  }

  List<String> _deduplicateStoresByName(Iterable<String> rawStores) {
    final map = <String, String>{};
    for (final s in rawStores) {
      final store = StoresService.deserializeStore(s);
      final name = store.name.trim().toLowerCase();
      if (name.isNotEmpty) {
        map[name] = s;
      }
    }
    return map.values.toList();
  }

  Future<void> _init(
    List<String> familyStores, {
    required bool hasFamilyData,
    required bool canSeedDefaults,
  }) async {
    final generation = ++_initGeneration;
    final service = ref.read(storesServiceProvider);
    final localRenames = await service.getLocalStoreRenames();
    if (!ref.mounted || generation != _initGeneration) return;
    if (localRenames.isNotEmpty) {
      ref.read(storeRenamesProvider.notifier).mergePersistedRenames(localRenames);
    }

    if (hasFamilyData) {
      final authoritative = _deduplicateStoresByName(familyStores);
      if (authoritative.isNotEmpty) {
        final renamesNotifier = ref.read(storeRenamesProvider.notifier);
        for (final raw in authoritative) {
          renamesNotifier.clearRenameFor(StoresService.extractStoreName(raw));
        }
        await service.saveLocalCustomStores(authoritative);
        if (!ref.mounted || generation != _initGeneration) return;
        state = authoritative;
        return;
      }

      final alreadySeeded = await service.hasSeededDefaultStores();
      if (!ref.mounted || generation != _initGeneration) return;
      if (!alreadySeeded && canSeedDefaults) {
        final seeded = await service.seedDefaultStores(
          locale: ref.read(localeProvider),
          familyId: _resolveFamilyId(),
        );
        if (!ref.mounted || generation != _initGeneration) return;
        state = seeded;
        return;
      }

      await service.saveLocalCustomStores(const <String>[]);
      if (!ref.mounted || generation != _initGeneration) return;
      state = const <String>[];
      return;
    }

    final local = _deduplicateStoresByName(await service.getLocalCustomStores());
    if (!ref.mounted || generation != _initGeneration) return;

    if (local.isEmpty && canSeedDefaults) {
      final alreadySeeded = await service.hasSeededDefaultStores();
      if (!ref.mounted || generation != _initGeneration) return;
      if (!alreadySeeded) {
        final seeded = await service.seedDefaultStores(
          locale: ref.read(localeProvider),
          familyId: _resolveFamilyId(),
        );
        if (!ref.mounted || generation != _initGeneration) return;
        state = seeded;
        return;
      }
    } else if (local.isNotEmpty) {
      await service.markDefaultStoresSeeded();
      if (!ref.mounted || generation != _initGeneration) return;
    }

    state = local;
  }

  String? _resolveFamilyId() {
    if (!ref.read(familySyncEnabledProvider)) return null;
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
    if (!ref.mounted) return true;

    renamesNotifier.clearRenameFor(cleanName);
    state = updated;
    return true;
  }

  /// Удаляет магазин
  Future<void> deleteStore(String name) async {
    _initGeneration++;
    final service = ref.read(storesServiceProvider);
    final storageService = ref.read(itemImageStorageServiceProvider);
    final familyId = _resolveFamilyId();
    final targetLower = StoresService.extractStoreName(name).trim().toLowerCase();
    final existingImageUrl = state
        .map(StoresService.deserializeStore)
        .where((s) => s.name.trim().toLowerCase() == targetLower)
        .firstOrNull
        ?.customImagePath;

    final updated = await service.deleteCustomStore(
      name,
      familyId: familyId,
      currentCustomStores: state,
    );
    if (familyId != null &&
        familyId.isNotEmpty &&
        existingImageUrl != null &&
        existingImageUrl.isNotEmpty) {
      unawaited(
        storageService.deleteStoreIconByUrl(
          existingImageUrl,
          expectedFamilyId: familyId,
        ),
      );
    }
    if (!ref.mounted) return;

    state = updated;
  }

  /// Переименовывает магазин или обновляет его иконку / картинку
  Future<void> renameStore({
    required String oldName,
    required String newName,
    String? newIconName,
    String? newCustomImagePath,
    bool clearCustomImage = false,
  }) async {
    _initGeneration++;
    final service = ref.read(storesServiceProvider);
    final storageService = ref.read(itemImageStorageServiceProvider);
    final familyId = _resolveFamilyId();
    final itemsRepo =
        ref.read(familySyncEnabledProvider) ? ref.read(itemsRepositoryProvider) : null;
    final renamesNotifier = ref.read(storeRenamesProvider.notifier);

    final oldLower =
        StoresService.extractStoreName(oldName).trim().toLowerCase();
    final previousImageUrl = state
        .map(StoresService.deserializeStore)
        .where(
          (s) =>
              s.name.trim().toLowerCase() == oldLower ||
              s.aliases.contains(oldLower),
        )
        .firstOrNull
        ?.customImagePath;

    final updated = await service.renameCustomStore(
      oldName: oldName,
      newName: newName,
      newIconName: newIconName,
      newCustomImagePath: newCustomImagePath,
      clearCustomImage: clearCustomImage,
      familyId: familyId,
      currentCustomStores: state,
    );

    if (familyId != null &&
        familyId.isNotEmpty &&
        previousImageUrl != null &&
        previousImageUrl.isNotEmpty &&
        (clearCustomImage ||
            (newCustomImagePath != null &&
                newCustomImagePath != previousImageUrl))) {
      unawaited(
        storageService.deleteStoreIconByUrl(
          previousImageUrl,
          expectedFamilyId: familyId,
        ),
      );
    }

    final cleanNewLower =
        StoresService.extractStoreName(newName).trim().toLowerCase();
    final renamedStore = updated
        .map(StoresService.deserializeStore)
        .where((s) => s.name.trim().toLowerCase() == cleanNewLower)
        .firstOrNull;
    final aliases = renamedStore?.aliases ?? const <String>[];

    if (ref.mounted) {
      renamesNotifier.recordRename(oldName, newName, aliases: aliases);
      state = updated;
    }

    if (itemsRepo != null && familyId != null && familyId.isNotEmpty) {
      try {
        await itemsRepo.renameItemsStore(
          familyId: familyId,
          oldName: oldName,
          newName: newName,
          aliases: aliases.toSet(),
        );
      } catch (e, stackTrace) {
        AppLogger.warning(
          'Failed to rename items store across Firestore',
          tag: 'CustomStoresNotifier',
          error: e,
          stackTrace: stackTrace,
        );
      }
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
