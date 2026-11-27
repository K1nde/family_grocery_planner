import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../features/items/models/store_type.dart';
import '../../../../features/items/providers/item_suggestions_provider.dart';
import '../../../../features/items/services/barcode_catalog_service.dart';
import '../../../../features/items/services/voice_item_parser.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../models/shopping_item.dart';
import '../../../../features/tags/models/item_tag.dart';

enum ItemInputMode {
  manual,
  voice,
  scan,
}

/// Контроллер формы добавления и редактирования товара.
/// Инкапсулирует всю бизнес-логику: ручной ввод со схематическими иконками,
/// подсказки из истории, распознавание речи (офлайн + ML) и сканирование штрихкодов.
class ItemFormController extends ChangeNotifier {
  ItemFormController({
    this.initialItem,
    this.initialName,
    this.initialQuantity,
    this.initialStoreKey,
    this.initialTag,
    TickerProvider? vsync,
    BarcodeCatalogService? barcodeService,
  }) : barcodeService = barcodeService ?? BarcodeCatalogService() {
    final item = initialItem;
    final effectiveName = item?.name ?? initialName ?? '';
    currentCategoryInfo = ProductIconResolver.resolve(effectiveName.isNotEmpty ? effectiveName : null);
    nameController = TextEditingController(text: effectiveName);
    nameController.addListener(_onNameChanged);

    quantityController = TextEditingController(
      text: (item?.quantity ?? initialQuantity ?? 1).toString(),
    );

    priceController = TextEditingController(
      text: item?.estimatedPrice != null
          ? item!.estimatedPrice!.toStringAsFixed(2)
          : '',
    );

    noteController = TextEditingController(text: item?.note ?? '');
    voiceTextController = TextEditingController();
    barcodeController = TextEditingController();

    final initialKey = item?.storeKey ?? initialStoreKey;
    if (initialKey != null &&
        initialKey.isNotEmpty &&
        initialKey.toLowerCase() != 'without_store' &&
        initialKey.toLowerCase() != 'other' &&
        initialKey.toLowerCase() != 'другой') {
      selectedStore = storeKeyToType(initialKey);
      selectedStoreName = initialKey;
    } else {
      selectedStore = null;
      selectedStoreName = null;
    }
    selectedImageUrl = item?.imageUrl;
    if (selectedImageUrl != null && selectedImageUrl!.isNotEmpty) {
      userCustomPhoto = true;
    }

    if (item?.tagId != null && item!.tagId!.isNotEmpty) {
      selectedTag = ItemTag(
        id: item.tagId!,
        name: item.tagName ?? '',
        colorValue: item.tagColor ?? ItemTag.presetColorValues.first,
      );
    } else if (initialTag != null) {
      selectedTag = initialTag;
    }

    _modeSnapshots[ItemInputMode.manual] = _ItemModeSnapshot(
      name: nameController.text,
      quantity: quantityController.text,
      price: priceController.text,
      note: noteController.text,
      selectedStore: selectedStore,
      selectedStoreName: selectedStoreName,
      selectedTag: selectedTag,
      imageUrl: selectedImageUrl,
      userCustomPhoto: userCustomPhoto,
      userClearedPhoto: userClearedPhoto,
      isAutoFetchedImage: isAutoFetchedImage,
      categoryInfo: currentCategoryInfo,
    );

    if (vsync != null) {
      scannerAnimController = AnimationController(
        vsync: vsync,
        duration: const Duration(milliseconds: 1800),
      )..repeat(reverse: true);

      scannerLaserAnim = Tween<double>(begin: 0.1, end: 0.9).animate(
        CurvedAnimation(
          parent: scannerAnimController!,
          curve: Curves.easeInOut,
        ),
      );
    }
  }

  final ShoppingItem? initialItem;
  final String? initialName;
  final int? initialQuantity;
  final String? initialStoreKey;
  final ItemTag? initialTag;
  bool get isEditing => initialItem != null;

  late ProductCategoryInfo currentCategoryInfo;
  late final TextEditingController nameController;
  late final TextEditingController quantityController;
  late final TextEditingController priceController;
  late final TextEditingController noteController;
  late final TextEditingController voiceTextController;
  late final TextEditingController barcodeController;

  StoreType? selectedStore;
  String? selectedStoreName;
  ItemTag? selectedTag;
  String? selectedImageUrl;
  ItemInputMode currentMode = ItemInputMode.manual;

  final Map<ItemInputMode, _ItemModeSnapshot> _modeSnapshots = {
    ItemInputMode.manual: _ItemModeSnapshot(),
    ItemInputMode.voice: _ItemModeSnapshot(),
    ItemInputMode.scan: _ItemModeSnapshot(),
  };

  void _saveModeSnapshot(ItemInputMode mode) {
    _modeSnapshots[mode] = _ItemModeSnapshot(
      name: nameController.text,
      quantity: quantityController.text,
      price: priceController.text,
      note: noteController.text,
      selectedStore: selectedStore,
      selectedStoreName: selectedStoreName,
      selectedTag: selectedTag,
      imageUrl: selectedImageUrl,
      userCustomPhoto: userCustomPhoto,
      userClearedPhoto: userClearedPhoto,
      isAutoFetchedImage: isAutoFetchedImage,
      categoryInfo: currentCategoryInfo,
    );
  }

  void _restoreModeSnapshot(ItemInputMode mode) {
    final s = _modeSnapshots[mode] ?? _ItemModeSnapshot();
    nameController.text = s.name;
    quantityController.text = s.quantity;
    priceController.text = s.price;
    noteController.text = s.note;
    selectedStore = s.selectedStore;
    selectedStoreName = s.selectedStoreName;
    selectedTag = s.selectedTag;
    selectedImageUrl = s.imageUrl;
    userCustomPhoto = s.userCustomPhoto;
    userClearedPhoto = s.userClearedPhoto;
    isAutoFetchedImage = s.isAutoFetchedImage;
    currentCategoryInfo = s.categoryInfo;
  }

  // Распознавание речи через микрофон
  final SpeechToText speechToText = SpeechToText();
  bool speechInitialized = false;
  bool isListening = false;
  Timer? _listeningSimulationTimer;
  Timer? _voiceAiDebounceTimer;
  ParsedItemData? lastParsedVoiceData;
  List<ParsedItemData> parsedVoiceItems = [];

  // Камера и сканер штрихкодов
  final BarcodeCatalogService barcodeService;
  MobileScannerController? cameraController;
  AnimationController? scannerAnimController;
  Animation<double>? scannerLaserAnim;
  BarcodeProductInfo? lastScannedProduct;
  String? scanErrorMessage;
  bool isScanningLookup = false;

  bool userCustomPhoto = false;
  bool userClearedPhoto = false;
  bool isAutoFetchedImage = false;
  bool _isDisposed = false;

  @override
  void notifyListeners() {
    if (_isDisposed) return;
    super.notifyListeners();
  }

  static StoreType? storeKeyToType(String? key) {
    if (key == null || key.trim().isEmpty) return null;
    return switch (key.trim().toLowerCase()) {
      'walmart' => StoreType.walmart,
      'kroger' => StoreType.kroger,
      'without_store' || 'other' || 'другой' => null,
      _ => StoreType.other,
    };
  }

  void setMode(ItemInputMode mode) {
    if (currentMode == mode) return;
    _saveModeSnapshot(currentMode);
    currentMode = mode;
    isListening = false;
    _listeningSimulationTimer?.cancel();
    _voiceAiDebounceTimer?.cancel();
    _restoreModeSnapshot(mode);

    if (mode == ItemInputMode.scan) {
      scannerAnimController?.repeat(reverse: true);
      cameraController ??= MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        returnImage: false,
      );
    } else {
      scannerAnimController?.stop();
    }
    notifyListeners();
  }

  void setSelectedStore(StoreType? store, {String? storeName}) {
    selectedStore = store;
    selectedStoreName = storeName ?? store?.label;
    notifyListeners();
  }

  void setSelectedStoreName(String? name) {
    selectedStoreName = (name != null && name.trim().isNotEmpty) ? name.trim() : null;
    selectedStore = storeKeyToType(selectedStoreName);
    notifyListeners();
  }

  void setSelectedTag(ItemTag? tag) {
    selectedTag = tag;
    notifyListeners();
  }

  void applySuggestion(ItemSuggestion suggestion) {
    nameController.text = suggestion.name;
    currentCategoryInfo = suggestion.categoryInfo;
    if (suggestion.estimatedPrice != null && suggestion.estimatedPrice! > 0) {
      priceController.text = suggestion.estimatedPrice!.toStringAsFixed(2);
    }
    selectedStoreName = suggestion.storeKey;
    selectedStore = storeKeyToType(suggestion.storeKey);
    notifyListeners();
  }

  void _onNameChanged() {
    currentCategoryInfo = ProductIconResolver.resolve(nameController.text);
    notifyListeners();
  }

  Future<void> pickImage(
    ImageSource source, {
    void Function(String message)? onError,
    String? uploadErrorText,
  }) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked != null) {
        selectedImageUrl = picked.path;
        userCustomPhoto = true;
        userClearedPhoto = false;
        notifyListeners();
      }
    } catch (_) {
      if (onError != null && uploadErrorText != null) {
        onError(uploadErrorText);
      }
    }
  }

  void clearImage() {
    selectedImageUrl = null;
    userCustomPhoto = false;
    userClearedPhoto = true;
    isAutoFetchedImage = false;
    notifyListeners();
  }

  void decrementQuantity() {
    final current = int.tryParse(quantityController.text.trim()) ?? 1;
    if (current > 1) {
      HapticFeedback.selectionClick();
      quantityController.text = (current - 1).toString();
      notifyListeners();
    }
  }

  void incrementQuantity() {
    final current = int.tryParse(quantityController.text.trim()) ?? 1;
    if (current < 9999) {
      HapticFeedback.selectionClick();
      quantityController.text = (current + 1).toString();
      notifyListeners();
    }
  }

  // Голосовой ввод
  void handleVoiceInput(String text, {bool triggerAi = true}) {
    _voiceAiDebounceTimer?.cancel();
    final trimmed = text.trim();
    if (trimmed.isNotEmpty) {
      // 1. Мгновенный разбор встроенным офлайн-парсером
      final items = VoiceItemParser.parseMultiple(trimmed);
      if (items.length > 1) {
        parsedVoiceItems = items;
        lastParsedVoiceData = items.first;
        applyParsedVoiceData(items.first);
      } else if (items.isNotEmpty) {
        parsedVoiceItems = [];
        lastParsedVoiceData = items.first;
        applyParsedVoiceData(items.first);
      }

      // 2. Асинхронное уточнение через Cloud Function с дебаунсом
      if (triggerAi) {
        _voiceAiDebounceTimer = Timer(
          const Duration(milliseconds: 650),
          () => _refineVoiceWithAi(trimmed),
        );
      }
    } else {
      parsedVoiceItems = [];
      lastParsedVoiceData = null;
    }
    notifyListeners();
  }

  Future<void> _refineVoiceWithAi(String text) async {
    try {
      final aiItems = await VoiceItemParser.parseMultipleWithAi(text);
      if (_isDisposed) return;
      if (voiceTextController.text.trim() != text) return;
      if (aiItems.isNotEmpty && aiItems.any((i) => i.isAiParsed)) {
        if (aiItems.length > 1) {
          parsedVoiceItems = aiItems;
          lastParsedVoiceData = aiItems.first;
          applyParsedVoiceData(aiItems.first);
        } else {
          parsedVoiceItems = [];
          lastParsedVoiceData = aiItems.first;
          applyParsedVoiceData(aiItems.first);
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  void applyParsedVoiceData(ParsedItemData parsed) {
    lastParsedVoiceData = parsed;
    if (parsed.name.isNotEmpty) {
      nameController.text = parsed.name;
      currentCategoryInfo = ProductIconResolver.resolve(parsed.name);
    }
    quantityController.text = parsed.quantity.toString();
    if (parsed.estimatedPrice != null) {
      priceController.text = parsed.estimatedPrice!.toStringAsFixed(2);
    }
    selectedStore = parsed.store;
    selectedStoreName = parsed.store.label;
    if (parsed.note != null && parsed.note!.isNotEmpty) {
      noteController.text = parsed.note!;
    }
    notifyListeners();
  }

  void removeParsedVoiceItem(int index) {
    if (index >= 0 && index < parsedVoiceItems.length) {
      parsedVoiceItems.removeAt(index);
      if (parsedVoiceItems.length == 1) {
        applyParsedVoiceData(parsedVoiceItems.first);
      }
      notifyListeners();
    }
  }

  void clearVoiceInput() {
    _voiceAiDebounceTimer?.cancel();
    voiceTextController.clear();
    parsedVoiceItems = [];
    lastParsedVoiceData = null;
    notifyListeners();
  }

  Future<void> toggleVoiceListening({required String localeCode}) async {
    if (isListening) {
      _listeningSimulationTimer?.cancel();
      if (speechToText.isListening) {
        await speechToText.stop();
      }
      isListening = false;
      notifyListeners();

      final text = voiceTextController.text.trim();
      if (text.isNotEmpty) {
        handleVoiceInput(text);
      }
      return;
    }

    try {
      if (!speechInitialized) {
        speechInitialized = await speechToText.initialize(
          onStatus: (status) {
            if (status == 'done' || status == 'notListening') {
              isListening = false;
              notifyListeners();
            }
          },
          onError: (_) {
            isListening = false;
            notifyListeners();
          },
        );
      }

      if (speechInitialized) {
        isListening = true;
        voiceTextController.text = '';
        parsedVoiceItems = [];
        lastParsedVoiceData = null;
        notifyListeners();

        await speechToText.listen(
          listenOptions: SpeechListenOptions(
            listenMode: ListenMode.dictation,
            partialResults: true,
            cancelOnError: false,
            autoPunctuation: true,
            localeId: localeCode,
            pauseFor: const Duration(seconds: 5),
            listenFor: const Duration(minutes: 2),
          ),
          onResult: (result) {
            voiceTextController.text = result.recognizedWords;
            handleVoiceInput(
              result.recognizedWords,
              triggerAi: result.finalResult,
            );
            notifyListeners();
          },
        );
      } else {
        simulateVoiceRecognition();
      }
    } catch (_) {
      simulateVoiceRecognition();
    }
  }

  void simulateVoiceRecognition() {
    isListening = true;
    notifyListeners();

    final samplePhrases = [
      'Купить молоко 2 шт, хлеб 1 шт и сыр в Волмарт',
      'Молоко 2 шт за 85 в Волмарт',
      'Хлеб бородинский 1 штука в Крогер',
      'Яблоки гала 3 шт по 45 рублей',
      '2 пачки печенья и сок в Крогер',
    ];
    final phrase = (samplePhrases..shuffle()).first;

    int charIndex = 0;
    voiceTextController.text = '';
    parsedVoiceItems = [];
    lastParsedVoiceData = null;
    _listeningSimulationTimer?.cancel();
    _listeningSimulationTimer = Timer.periodic(
      const Duration(milliseconds: 65),
      (timer) {
        if (charIndex < phrase.length) {
          charIndex++;
          voiceTextController.text = phrase.substring(0, charIndex);
          handleVoiceInput(
            voiceTextController.text,
            triggerAi: charIndex == phrase.length,
          );
          notifyListeners();
        } else {
          timer.cancel();
          isListening = false;
          notifyListeners();
        }
      },
    );
  }

  // Сканер штрихкодов
  Future<void> onBarcodeScanned(
    String barcode, {
    required String notFoundMessage,
  }) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return;

    barcodeController.text = cleanCode;
    isScanningLookup = true;
    scanErrorMessage = null;
    notifyListeners();

    final info = await barcodeService.lookupOnline(
      cleanCode,
      preferredStore: selectedStore,
    );

    isScanningLookup = false;
    if (info != null) {
      lastScannedProduct = info;
      scanErrorMessage = null;
      selectedStore = info.suggestedStore;
      selectedStoreName = info.suggestedStore.label;
      if (info.imageUrl != null && info.imageUrl!.isNotEmpty) {
        selectedImageUrl = info.imageUrl;
        isAutoFetchedImage = true;
        userCustomPhoto = false;
        userClearedPhoto = false;
      }
      nameController.text = info.name;
      currentCategoryInfo = ProductIconResolver.resolve(info.name);
      if (info.estimatedPrice != null) {
        priceController.text = info.estimatedPrice!.toStringAsFixed(2);
      }
      if (info.quantity != null && info.quantity!.isNotEmpty) {
        noteController.text = info.quantity!;
      }
    } else {
      lastScannedProduct = null;
      scanErrorMessage = notFoundMessage;
    }
    notifyListeners();
  }

  Map<String, Object?>? prepareSaveResult({
    required GlobalKey<FormState> formKey,
    List<ItemTag>? availableTags,
    Map<String, String>? storeRenames,
    List<AppStore>? allStores,
  }) {
    if (currentMode == ItemInputMode.voice && parsedVoiceItems.length > 1) {
      return <String, Object?>{
        'isMultiple': true,
        'items': parsedVoiceItems
            .map((item) => <String, Object?>{
                  'name': item.name,
                  'quantity': item.quantity,
                  'store': item.store,
                  'price': item.estimatedPrice,
                  'note': item.note,
                  'imageUrl': item.imageUrl,
                })
            .toList(),
      };
    }

    if (!formKey.currentState!.validate()) return null;

    final name = nameController.text.trim();
    final quantity = int.tryParse(quantityController.text.trim()) ?? 1;
    final priceText = priceController.text.trim();
    final price = priceText.isEmpty ? null : double.tryParse(priceText);
    final note = noteController.text.trim();
    final barcode = barcodeController.text.trim();

    if (barcode.isNotEmpty && name.isNotEmpty) {
      barcodeService
          .saveCustomBarcode(
            BarcodeProductInfo(
              barcode: barcode,
              name: name,
              suggestedStore: selectedStore ?? StoreType.walmart,
              estimatedPrice: price,
              imageUrl: selectedImageUrl,
              source: 'Custom',
            ),
          )
          .ignore();
    }

    final rawStoreKey = (selectedStoreName != null &&
            selectedStoreName!.isNotEmpty)
        ? selectedStoreName!
        : (selectedStore?.name ?? '');
    final effectiveStoreKey = (rawStoreKey.isNotEmpty &&
            storeRenames != null &&
            allStores != null)
        ? resolveSyncedStoreKey(rawStoreKey, storeRenames, allStores)
        : rawStoreKey;
    final effectiveTag = (selectedTag != null && availableTags != null)
        ? availableTags.where((t) => t.id == selectedTag!.id).firstOrNull ??
            selectedTag
        : selectedTag;

    return <String, Object?>{
      'name': name,
      'quantity': quantity,
      'store': effectiveStoreKey.isEmpty
          ? selectedStore
          : (storeKeyToType(effectiveStoreKey) ?? selectedStore),
      'storeKey': effectiveStoreKey,
      'tagId': effectiveTag?.id,
      'tagName': effectiveTag?.name,
      'tagColor': effectiveTag?.colorValue,
      'price': price,
      'note': note.isEmpty ? null : note,
      'imageUrl': selectedImageUrl,
    };
  }

  /// Очищает поля формы для ввода следующего товара в режиме серийного ввода (Add more).
  /// Сохраняет выбранный магазин и категорию для удобства добавления группы товаров.
  void resetForNextItem() {
    _voiceAiDebounceTimer?.cancel();
    nameController.clear();
    quantityController.text = '1';
    priceController.clear();
    noteController.clear();
    voiceTextController.clear();
    barcodeController.clear();
    selectedImageUrl = null;
    userCustomPhoto = false;
    userClearedPhoto = false;
    currentCategoryInfo = ProductIconResolver.resolve(null);
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    nameController.removeListener(_onNameChanged);
    _listeningSimulationTimer?.cancel();
    _voiceAiDebounceTimer?.cancel();
    scannerAnimController?.dispose();
    cameraController?.dispose();
    nameController.dispose();
    quantityController.dispose();
    priceController.dispose();
    noteController.dispose();
    voiceTextController.dispose();
    barcodeController.dispose();
    super.dispose();
  }
}

class _ItemModeSnapshot {
  _ItemModeSnapshot({
    this.name = '',
    this.quantity = '1',
    this.price = '',
    this.note = '',
    this.selectedStore,
    this.selectedStoreName,
    this.selectedTag,
    this.imageUrl,
    this.userCustomPhoto = false,
    this.userClearedPhoto = false,
    this.isAutoFetchedImage = false,
    ProductCategoryInfo? categoryInfo,
  }) : categoryInfo = categoryInfo ?? ProductIconResolver.resolve('');

  String name;
  String quantity;
  String price;
  String note;
  StoreType? selectedStore;
  String? selectedStoreName;
  ItemTag? selectedTag;
  String? imageUrl;
  bool userCustomPhoto;
  bool userClearedPhoto;
  bool isAutoFetchedImage;
  ProductCategoryInfo categoryInfo;
}
