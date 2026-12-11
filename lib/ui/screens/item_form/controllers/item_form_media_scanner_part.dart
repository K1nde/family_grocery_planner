part of 'item_form_controller.dart';

bool _isVoicePermissionErrorText(String? text) {
  if (text == null || text.isEmpty) return false;
  final lower = text.toLowerCase();
  return lower.contains('permission') ||
      lower.contains('denied') ||
      lower.contains('not_authorized');
}

/// Image upload, speech dictation, and barcode scanning flows separated from
/// [ItemFormController] to keep form state management modular.
extension ItemFormMediaScannerActions on ItemFormController {
  Future<void> pickImage(
    ImageSource source, {
    void Function(String message)? onError,
    String? uploadErrorText,
    String? permissionDeniedText,
  }) async {
    try {
      final picked = await _imagePicker(
        source,
        maxWidth: ItemImageStorageService.thumbnailMaxDimension,
        maxHeight: ItemImageStorageService.thumbnailMaxDimension,
        imageQuality: ItemImageStorageService.thumbnailQuality,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (_isDisposed) return;
        selectedImageUrl = picked.path;
        userCustomPhoto = true;
        userClearedPhoto = false;
        isAutoFetchedImage = false;
        pendingLocalImageBytes = (bytes.isNotEmpty &&
                bytes.lengthInBytes <= ItemImageStorageService.maxUploadBytes)
            ? bytes
            : null;
        final generation = ++_imageUploadGeneration;
        _syncImage();
        _notifyFormListeners();

        final activeFamilyId = familyId?.trim();
        if (activeFamilyId != null && activeFamilyId.isNotEmpty) {
          isUploadingImage = true;
          _syncImage();
          _notifyFormListeners();
          final uploadTask = _uploadPickedThumbnail(
            bytes: bytes,
            familyId: activeFamilyId,
            generation: generation,
          );
          _pendingImageUpload = uploadTask;
          await uploadTask;
        }
      }
    } on PlatformException catch (e) {
      final isDenied = e.code == 'camera_access_denied' ||
          e.code == 'photo_access_denied';
      final msg = isDenied
          ? (permissionDeniedText ?? uploadErrorText ?? '')
          : (uploadErrorText ?? '');
      if (onError != null && msg.isNotEmpty) {
        onError(msg);
      }
    } catch (_) {
      if (onError != null &&
          uploadErrorText != null &&
          uploadErrorText.isNotEmpty) {
        onError(uploadErrorText);
      }
    }
  }

  Future<void> _uploadPickedThumbnail({
    required Uint8List bytes,
    required String familyId,
    required int generation,
  }) async {
    try {
      final uploadedUrl = await imageStorageService.uploadItemThumbnail(
        familyId: familyId,
        bytes: bytes,
      );
      if (!_isDisposed &&
          generation == _imageUploadGeneration &&
          uploadedUrl != null &&
          uploadedUrl.isNotEmpty) {
        selectedImageUrl = uploadedUrl;
        pendingLocalImageBytes = null;
      }
    } catch (_) {
      // Keep local file path for local UI preview; offline queue handles upload later.
    } finally {
      if (generation == _imageUploadGeneration) {
        _pendingImageUpload = null;
        isUploadingImage = false;
        _syncImage();
        _notifyFormListeners();
      }
    }
  }

  /// Waits briefly for an in-flight thumbnail upload so the saved item stores
  /// the persistent Storage URL rather than a transient local file path.
  Future<void> awaitPendingImageUpload({
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final pending = _pendingImageUpload;
    if (pending == null) return;
    await pending.timeout(timeout, onTimeout: () {});
  }

  void clearImage() {
    _imageUploadGeneration++;
    _pendingImageUpload = null;
    pendingLocalImageBytes = null;
    isUploadingImage = false;
    selectedImageUrl = null;
    userCustomPhoto = false;
    userClearedPhoto = true;
    isAutoFetchedImage = false;
    _syncImage();
    _notifyFormListeners();
  }

  // Голосовой ввод
  void handleVoiceInput(
    String text, {
    bool triggerAi = true,
    bool throttleParse = false,
  }) {
    if (throttleParse && !triggerAi) {
      final now = DateTime.now();
      final elapsed = _lastVoiceParseAt == null
          ? ItemFormController.voiceParseThrottleDuration
          : now.difference(_lastVoiceParseAt!);
      if (elapsed < ItemFormController.voiceParseThrottleDuration) {
        _pendingThrottledVoiceText = text;
        _voiceParseThrottleTimer ??= Timer(
          ItemFormController.voiceParseThrottleDuration - elapsed,
          () {
            _voiceParseThrottleTimer = null;
            if (_isDisposed) return;
            final pending = _pendingThrottledVoiceText;
            _pendingThrottledVoiceText = null;
            if (pending != null) {
              _parseVoiceTextImmediate(pending, triggerAi: false);
            }
          },
        );
        return;
      }
    }

    _voiceParseThrottleTimer?.cancel();
    _voiceParseThrottleTimer = null;
    _pendingThrottledVoiceText = null;
    _parseVoiceTextImmediate(text, triggerAi: triggerAi);
  }

  void _parseVoiceTextImmediate(String text, {required bool triggerAi}) {
    _voiceAiDebounceTimer?.cancel();
    _lastVoiceParseAt = DateTime.now();
    final trimmed = text.trim();
    if (trimmed.isNotEmpty) {
      voiceErrorMessage = null;
      voicePermissionDenied = false;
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
    _syncVoice();
    _notifyFormListeners();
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
        _syncVoice();
        _notifyFormListeners();
      }
    } catch (_) {}
  }

  void applyParsedVoiceData(ParsedItemData parsed) {
    lastParsedVoiceData = parsed;
    if (parsed.name.isNotEmpty) {
      nameController.text = parsed.name;
      currentCategoryInfo = ProductIconResolver.resolve(parsed.name);
      _syncCategory();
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
    _syncStore();
    _syncVoice();
    _notifyFormListeners();
  }

  void removeParsedVoiceItem(int index) {
    if (index >= 0 && index < parsedVoiceItems.length) {
      parsedVoiceItems.removeAt(index);
      if (parsedVoiceItems.length == 1) {
        applyParsedVoiceData(parsedVoiceItems.first);
      }
      _syncVoice();
      _notifyFormListeners();
    }
  }

  void clearVoiceInput() {
    _cancelVoiceTimers();
    voiceTextController.clear();
    parsedVoiceItems = [];
    lastParsedVoiceData = null;
    voiceErrorMessage = null;
    voicePermissionDenied = false;
    _syncVoice();
    _notifyFormListeners();
  }

  Future<void> toggleVoiceListening({
    required String localeCode,
    String? permissionDeniedMessage,
    String? unavailableMessage,
  }) async {
    if (isListening) {
      if (speechToText.isListening) {
        await speechToText.stop();
      }
      if (_isDisposed) return;
      isListening = false;
      _syncVoice();
      _notifyFormListeners();

      final text = voiceTextController.text.trim();
      if (text.isNotEmpty) {
        handleVoiceInput(text);
      }
      return;
    }

    voiceErrorMessage = null;
    voicePermissionDenied = false;
    _syncVoice();

    try {
      if (!speechInitialized) {
        speechInitialized = await speechToText.initialize(
          onStatus: (status) {
            if (_isDisposed) return;
            if (status == 'done' || status == 'notListening') {
              isListening = false;
              _syncVoice();
              _notifyFormListeners();
            }
          },
          onError: (error) {
            if (_isDisposed) return;
            isListening = false;
            final isPermError = _isVoicePermissionErrorText(error.errorMsg);
            voicePermissionDenied = isPermError;
            voiceErrorMessage = isPermError
                ? (permissionDeniedMessage ?? unavailableMessage)
                : (unavailableMessage ?? permissionDeniedMessage);
            _syncVoice();
            _notifyFormListeners();
          },
        );
      }
      if (_isDisposed) return;

      if (speechInitialized) {
        isListening = true;
        voiceTextController.text = '';
        parsedVoiceItems = [];
        lastParsedVoiceData = null;
        _syncVoice();
        _notifyFormListeners();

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
            if (_isDisposed) return;
            voiceTextController.text = result.recognizedWords;
            handleVoiceInput(
              result.recognizedWords,
              triggerAi: result.finalResult,
              throttleParse: !result.finalResult,
            );
          },
        );
      } else {
        var hasPerm = false;
        try {
          hasPerm = await speechToText.hasPermission;
        } catch (_) {}
        if (_isDisposed) return;
        isListening = false;
        voicePermissionDenied = !hasPerm;
        voiceErrorMessage = !hasPerm
            ? (permissionDeniedMessage ?? unavailableMessage)
            : (unavailableMessage ?? permissionDeniedMessage);
        _syncVoice();
        _notifyFormListeners();
      }
    } on PlatformException catch (e) {
      if (_isDisposed) return;
      isListening = false;
      final isPermError = _isVoicePermissionErrorText(e.code) ||
          _isVoicePermissionErrorText(e.message);
      voicePermissionDenied = isPermError;
      voiceErrorMessage = isPermError
          ? (permissionDeniedMessage ?? unavailableMessage)
          : (unavailableMessage ?? permissionDeniedMessage);
      _syncVoice();
      _notifyFormListeners();
    } catch (_) {
      if (_isDisposed) return;
      isListening = false;
      voicePermissionDenied = false;
      voiceErrorMessage = unavailableMessage ?? permissionDeniedMessage;
      _syncVoice();
      _notifyFormListeners();
    }
  }

  // Сканер штрихкодов
  Future<void> onBarcodeScanned(
    String barcode, {
    required String notFoundMessage,
  }) async {
    if (_isDisposed) return;
    final cleanCode =
        barcode.replaceAll(ItemFormController._barcodeCleanRegex, '').trim();
    if (cleanCode.isEmpty) return;

    final generation = ++_barcodeLookupGeneration;
    barcodeController.text = cleanCode;
    isScanningLookup = true;
    scanErrorMessage = null;
    _syncScanner();
    _notifyFormListeners();

    BarcodeProductInfo? info;
    try {
      info = await barcodeService.lookupOnline(
        cleanCode,
        preferredStore: selectedStore,
        firestore: firestore,
        familyId: familyId,
      );
    } catch (_) {
      info = null;
    }
    if (_isDisposed || generation != _barcodeLookupGeneration) return;

    isScanningLookup = false;
    if (info != null) {
      lastScannedProduct = info;
      scanErrorMessage = null;
      selectedStore = info.suggestedStore;
      selectedStoreName = info.suggestedStore.label;
      if (info.imageUrl != null && info.imageUrl!.isNotEmpty) {
        selectedImageUrl = info.imageUrl;
        pendingLocalImageBytes = null;
        isAutoFetchedImage = true;
        userCustomPhoto = false;
        userClearedPhoto = false;
      }
      nameController.text = info.name;
      currentCategoryInfo = ProductIconResolver.resolve(info.name);
      if (info.estimatedPrice != null &&
          activeCurrencyCode.trim().toUpperCase() == 'USD') {
        priceController.text = info.estimatedPrice!.toStringAsFixed(2);
      }
      if (info.quantity != null && info.quantity!.isNotEmpty) {
        noteController.text = info.quantity!;
      }
    } else {
      lastScannedProduct = null;
      scanErrorMessage = notFoundMessage;
    }
    _syncCategory();
    _syncStore();
    _syncImage();
    _syncScanner();
    _notifyFormListeners();
  }
}
