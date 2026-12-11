import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../features/items/models/store_type.dart';
import '../../../../features/items/providers/item_suggestions_provider.dart';
import '../../../../features/items/services/barcode_catalog_service.dart';
import '../../../../features/items/services/item_image_storage_service.dart';
import '../../../../features/items/services/pending_item_image_queue.dart';
import '../../../../features/items/services/voice_item_parser.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../models/shopping_item.dart';
import '../../../../features/tags/models/item_tag.dart';
import 'item_form_state.dart';

export 'item_form_state.dart';

part 'item_form_media_scanner_part.dart';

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
    this.familyId,
    this.firestore,
    this.activeCurrencyCode = 'USD',
    TickerProvider? vsync,
    BarcodeCatalogService? barcodeService,
    ItemImageStorageService? imageStorageService,
    ItemImagePickerFn? imagePicker,
    SpeechToText? speechToText,
    CameraControllerFactory? cameraControllerFactory,
  })  : barcodeService = barcodeService ?? BarcodeCatalogService(),
        imageStorageService =
            imageStorageService ?? ItemImageStorageService(),
        _imagePicker = imagePicker ?? _defaultImagePicker,
        speechToText = speechToText ?? SpeechToText(),
        _cameraControllerFactory =
            cameraControllerFactory ?? _defaultCameraControllerFactory {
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

    quantityController.addListener(_syncDirty);
    priceController.addListener(_syncDirty);
    noteController.addListener(_syncDirty);
    voiceTextController.addListener(_syncDirty);
    barcodeController.addListener(_syncDirty);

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

    _captureBaseline();

    _modeSnapshots[ItemInputMode.manual] = _ItemModeSnapshot(
      name: nameController.text,
      quantity: quantityController.text,
      price: priceController.text,
      note: noteController.text,
      selectedStore: selectedStore,
      selectedStoreName: selectedStoreName,
      selectedTag: selectedTag,
      imageUrl: selectedImageUrl,
      pendingLocalImageBytes: pendingLocalImageBytes,
      userCustomPhoto: userCustomPhoto,
      userClearedPhoto: userClearedPhoto,
      isAutoFetchedImage: isAutoFetchedImage,
      categoryInfo: currentCategoryInfo,
    );

    if (vsync != null) {
      scannerAnimController = AnimationController(
        vsync: vsync,
        duration: const Duration(milliseconds: 1800),
      );

      scannerLaserAnim = Tween<double>(begin: 0.1, end: 0.9).animate(
        CurvedAnimation(
          parent: scannerAnimController!,
          curve: Curves.easeInOut,
        ),
      );
    }

    modeNotifier = ValueNotifier<ItemInputMode>(currentMode);
    categoryInfoNotifier = ValueNotifier<ProductCategoryInfo>(currentCategoryInfo);
    imageStateNotifier = ValueNotifier<ItemFormImageState>(
      ItemFormImageState(
        imageUrl: selectedImageUrl,
        isUploading: isUploadingImage,
      ),
    );
    storeSelectionNotifier = ValueNotifier<ItemFormStoreSelection>(
      ItemFormStoreSelection(
        store: selectedStore,
        storeName: selectedStoreName,
      ),
    );
    selectedTagNotifier = ValueNotifier<ItemTag?>(selectedTag);
    voiceStateNotifier = ValueNotifier<ItemFormVoiceState>(
      ItemFormVoiceState(
        isListening: isListening,
        errorMessage: voiceErrorMessage,
        permissionDenied: voicePermissionDenied,
        lastParsed: lastParsedVoiceData,
        parsedItems: List<ParsedItemData>.unmodifiable(parsedVoiceItems),
        transcript: voiceTextController.text,
      ),
    );
    voiceItemsCountNotifier = ValueNotifier<int>(parsedVoiceItems.length);
    scannerStateNotifier = ValueNotifier<ItemFormScannerState>(
      ItemFormScannerState(
        isLookingUp: isScanningLookup,
        lastProduct: lastScannedProduct,
        errorMessage: scanErrorMessage,
        hasCamera: cameraController != null,
      ),
    );
  }

  static final RegExp _barcodeCleanRegex = RegExp(r'[\s-]+');

  late final ValueNotifier<ItemInputMode> modeNotifier;
  late final ValueNotifier<ProductCategoryInfo> categoryInfoNotifier;
  late final ValueNotifier<ItemFormImageState> imageStateNotifier;
  late final ValueNotifier<ItemFormStoreSelection> storeSelectionNotifier;
  late final ValueNotifier<ItemTag?> selectedTagNotifier;
  late final ValueNotifier<ItemFormVoiceState> voiceStateNotifier;
  late final ValueNotifier<int> voiceItemsCountNotifier;
  late final ValueNotifier<ItemFormScannerState> scannerStateNotifier;
  final ValueNotifier<bool> isDirtyNotifier = ValueNotifier<bool>(false);

  late String _baselineName;
  late String _baselineQuantity;
  late String _baselinePrice;
  late String _baselineNote;
  String? _baselineStoreName;
  String? _baselineTagId;
  String? _baselineImageUrl;
  bool _pausedScannerByLifecycle = false;

  void _captureBaseline() {
    _baselineName = nameController.text;
    _baselineQuantity = quantityController.text;
    _baselinePrice = priceController.text;
    _baselineNote = noteController.text;
    _baselineStoreName = selectedStoreName;
    _baselineTagId = selectedTag?.id;
    _baselineImageUrl = selectedImageUrl;
  }

  /// Возвращает `true`, если пользователь внёс несохранённые изменения в форму.
  bool get hasUnsavedChanges {
    return nameController.text != _baselineName ||
        quantityController.text != _baselineQuantity ||
        priceController.text != _baselinePrice ||
        noteController.text != _baselineNote ||
        selectedStoreName != _baselineStoreName ||
        selectedTag?.id != _baselineTagId ||
        selectedImageUrl != _baselineImageUrl ||
        pendingLocalImageBytes != null ||
        parsedVoiceItems.isNotEmpty ||
        voiceTextController.text.trim().isNotEmpty ||
        barcodeController.text.trim().isNotEmpty;
  }

  void _syncDirty() {
    if (_isDisposed) return;
    isDirtyNotifier.value = hasUnsavedChanges;
  }

  void _syncMode() {
    if (_isDisposed) return;
    modeNotifier.value = currentMode;
  }

  void _syncCategory() {
    if (_isDisposed) return;
    categoryInfoNotifier.value = currentCategoryInfo;
  }

  void _syncImage() {
    if (_isDisposed) return;
    imageStateNotifier.value = ItemFormImageState(
      imageUrl: selectedImageUrl,
      isUploading: isUploadingImage,
    );
    _syncDirty();
  }

  void _syncStore() {
    if (_isDisposed) return;
    storeSelectionNotifier.value = ItemFormStoreSelection(
      store: selectedStore,
      storeName: selectedStoreName,
    );
    _syncDirty();
  }

  void _syncTag() {
    if (_isDisposed) return;
    selectedTagNotifier.value = selectedTag;
    _syncDirty();
  }

  void _syncVoice() {
    if (_isDisposed) return;
    voiceStateNotifier.value = ItemFormVoiceState(
      isListening: isListening,
      errorMessage: voiceErrorMessage,
      permissionDenied: voicePermissionDenied,
      lastParsed: lastParsedVoiceData,
      parsedItems: List<ParsedItemData>.unmodifiable(parsedVoiceItems),
      transcript: voiceTextController.text,
    );
    voiceItemsCountNotifier.value = parsedVoiceItems.length;
    _syncDirty();
  }

  void _syncScanner() {
    if (_isDisposed) return;
    scannerStateNotifier.value = ItemFormScannerState(
      isLookingUp: isScanningLookup,
      lastProduct: lastScannedProduct,
      errorMessage: scanErrorMessage,
      hasCamera: cameraController != null,
    );
    _syncDirty();
  }

  void _syncAllNotifiers() {
    _syncMode();
    _syncCategory();
    _syncImage();
    _syncStore();
    _syncTag();
    _syncVoice();
    _syncScanner();
    _syncDirty();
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
      pendingLocalImageBytes: pendingLocalImageBytes,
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
    pendingLocalImageBytes = s.pendingLocalImageBytes;
    userCustomPhoto = s.userCustomPhoto;
    userClearedPhoto = s.userClearedPhoto;
    isAutoFetchedImage = s.isAutoFetchedImage;
    currentCategoryInfo = s.categoryInfo;
  }

  static const Duration voiceParseThrottleDuration =
      Duration(milliseconds: 120);

  // Распознавание речи через микрофон
  final SpeechToText speechToText;
  bool speechInitialized = false;
  bool isListening = false;
  String? voiceErrorMessage;
  bool voicePermissionDenied = false;
  Timer? _voiceAiDebounceTimer;
  Timer? _voiceParseThrottleTimer;
  DateTime? _lastVoiceParseAt;
  String? _pendingThrottledVoiceText;
  ParsedItemData? lastParsedVoiceData;
  List<ParsedItemData> parsedVoiceItems = [];

  void _cancelVoiceTimers() {
    _voiceAiDebounceTimer?.cancel();
    _voiceParseThrottleTimer?.cancel();
    _voiceParseThrottleTimer = null;
    _pendingThrottledVoiceText = null;
  }

  // Камера и сканер штрихкодов
  final String? familyId;
  final String activeCurrencyCode;
  final FirebaseFirestore? firestore;
  final BarcodeCatalogService barcodeService;
  final ItemImageStorageService imageStorageService;
  final ItemImagePickerFn _imagePicker;
  final CameraControllerFactory _cameraControllerFactory;
  MobileScannerController? cameraController;
  AnimationController? scannerAnimController;
  Animation<double>? scannerLaserAnim;
  BarcodeProductInfo? lastScannedProduct;
  String? scanErrorMessage;
  bool isScanningLookup = false;
  int _barcodeLookupGeneration = 0;

  bool isUploadingImage = false;
  int _imageUploadGeneration = 0;
  Future<void>? _pendingImageUpload;
  Uint8List? pendingLocalImageBytes;
  bool userCustomPhoto = false;
  bool userClearedPhoto = false;
  bool isAutoFetchedImage = false;
  bool _isDisposed = false;

  static Future<XFile?> _defaultImagePicker(
    ImageSource source, {
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) {
    return ImagePicker().pickImage(
      source: source,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
    );
  }

  static MobileScannerController _defaultCameraControllerFactory() =>
      MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        returnImage: false,
      );

  @override
  void notifyListeners() {
    if (_isDisposed) return;
    super.notifyListeners();
  }

  void _notifyFormListeners() => notifyListeners();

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
    final previousMode = currentMode;
    _saveModeSnapshot(previousMode);
    currentMode = mode;
    if (isListening && speechToText.isListening) {
      unawaited(speechToText.stop());
    }
    isListening = false;
    _cancelVoiceTimers();
    _restoreModeSnapshot(mode);

    _pausedScannerByLifecycle = false;
    if (mode == ItemInputMode.scan) {
      scannerAnimController?.repeat(reverse: true);
      if (cameraController == null) {
        cameraController = _cameraControllerFactory();
      } else {
        unawaited(cameraController!.start().catchError((Object _) {}));
      }
    } else {
      scannerAnimController?.stop();
      if (previousMode == ItemInputMode.scan && cameraController != null) {
        unawaited(cameraController!.stop().catchError((Object _) {}));
      }
    }
    _syncAllNotifiers();
    notifyListeners();
  }

  void setSelectedStore(StoreType? store, {String? storeName}) {
    selectedStore = store;
    selectedStoreName = storeName ?? store?.label;
    _syncStore();
    notifyListeners();
  }

  void setSelectedStoreName(String? name) {
    selectedStoreName = (name != null && name.trim().isNotEmpty) ? name.trim() : null;
    selectedStore = storeKeyToType(selectedStoreName);
    _syncStore();
    notifyListeners();
  }

  void setSelectedTag(ItemTag? tag) {
    selectedTag = tag;
    _syncTag();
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
    _syncCategory();
    _syncStore();
    notifyListeners();
  }

  void _onNameChanged() {
    final resolved = ProductIconResolver.resolve(nameController.text);
    if (resolved != currentCategoryInfo) {
      currentCategoryInfo = resolved;
      _syncCategory();
      notifyListeners();
    }
    _syncDirty();
  }

  /// Приостанавливает активные диктовку и камеру при сворачивании приложения
  /// и возобновляет сканер после возврата на экран.
  void handleAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _cancelVoiceTimers();
        if (isListening) {
          try {
            if (speechToText.isListening) {
              unawaited(Future.sync(() => speechToText.stop()).catchError((Object _) {}));
            }
          } catch (_) {}
          isListening = false;
          _syncVoice();
          notifyListeners();
        }
        if (currentMode == ItemInputMode.scan) {
          _pausedScannerByLifecycle = true;
          scannerAnimController?.stop();
          final camera = cameraController;
          if (camera != null) {
            try {
              unawaited(Future.sync(() => camera.stop()).catchError((Object _) {}));
            } catch (_) {}
          }
        }
      case AppLifecycleState.resumed:
        if (_pausedScannerByLifecycle && currentMode == ItemInputMode.scan) {
          _pausedScannerByLifecycle = false;
          scannerAnimController?.repeat(reverse: true);
          final camera = cameraController;
          if (camera != null) {
            try {
              unawaited(Future.sync(() => camera.start()).catchError((Object _) {}));
            } catch (_) {}
          }
        } else {
          _pausedScannerByLifecycle = false;
        }
    }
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

    if (!(formKey.currentState?.validate() ?? false)) return null;

    final name = nameController.text.trim();
    final parsedQty = int.tryParse(quantityController.text.trim()) ?? 1;
    final quantity = parsedQty < 1 ? 1 : parsedQty;
    final priceText = priceController.text.trim();
    final price = priceText.isEmpty ? null : double.tryParse(priceText);
    final note = noteController.text.trim();
    final barcode = barcodeController.text.trim();

    final isRemoteImage =
        PendingItemImageQueue.isRemoteImageUrl(selectedImageUrl);
    final firestoreImageUrl = isRemoteImage ? selectedImageUrl?.trim() : null;
    final pendingBytes =
        (!isRemoteImage && pendingLocalImageBytes != null)
            ? pendingLocalImageBytes
            : null;

    if (barcode.isNotEmpty && name.isNotEmpty) {
      barcodeService
          .saveCustomBarcode(
            BarcodeProductInfo(
              barcode: barcode,
              name: name,
              suggestedStore: selectedStore ?? StoreType.walmart,
              estimatedPrice: price,
              imageUrl: firestoreImageUrl,
              source: 'Custom',
            ),
            firestore: firestore,
            familyId: familyId,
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
      'imageUrl': firestoreImageUrl,
      if (pendingBytes != null) 'pendingImageBytes': pendingBytes,
    };
  }

  /// Очищает поля формы для ввода следующего товара в режиме серийного ввода (Add more).
  /// Сохраняет выбранный магазин и категорию для удобства добавления группы товаров.
  void resetForNextItem() {
    _cancelVoiceTimers();
    _imageUploadGeneration++;
    _barcodeLookupGeneration++;
    _pendingImageUpload = null;
    isScanningLookup = false;
    pendingLocalImageBytes = null;
    isUploadingImage = false;
    nameController.clear();
    quantityController.text = '1';
    priceController.clear();
    noteController.clear();
    voiceTextController.clear();
    barcodeController.clear();
    parsedVoiceItems = [];
    lastParsedVoiceData = null;
    lastScannedProduct = null;
    scanErrorMessage = null;
    voiceErrorMessage = null;
    voicePermissionDenied = false;
    selectedImageUrl = null;
    userCustomPhoto = false;
    userClearedPhoto = false;
    currentCategoryInfo = ProductIconResolver.resolve(null);
    _captureBaseline();
    _syncAllNotifiers();
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _imageUploadGeneration++;
    _barcodeLookupGeneration++;
    nameController.removeListener(_onNameChanged);
    quantityController.removeListener(_syncDirty);
    priceController.removeListener(_syncDirty);
    noteController.removeListener(_syncDirty);
    voiceTextController.removeListener(_syncDirty);
    barcodeController.removeListener(_syncDirty);
    _cancelVoiceTimers();
    if (speechToText.isListening) {
      unawaited(speechToText.cancel());
    }
    scannerAnimController?.dispose();
    final camera = cameraController;
    if (camera != null) {
      unawaited(camera.dispose().catchError((Object _) {}));
    }
    modeNotifier.dispose();
    categoryInfoNotifier.dispose();
    imageStateNotifier.dispose();
    storeSelectionNotifier.dispose();
    selectedTagNotifier.dispose();
    voiceStateNotifier.dispose();
    voiceItemsCountNotifier.dispose();
    scannerStateNotifier.dispose();
    isDirtyNotifier.dispose();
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
    this.pendingLocalImageBytes,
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
  Uint8List? pendingLocalImageBytes;
  bool userCustomPhoto;
  bool userClearedPhoto;
  bool isAutoFetchedImage;
  ProductCategoryInfo categoryInfo;
}
