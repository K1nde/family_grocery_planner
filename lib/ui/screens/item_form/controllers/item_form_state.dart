import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../features/items/models/store_type.dart';
import '../../../../features/items/services/barcode_catalog_service.dart';
import '../../../../features/items/services/voice_item_parser.dart';

enum ItemInputMode {
  manual,
  voice,
  scan,
}

typedef ItemImagePickerFn = Future<XFile?> Function(
  ImageSource source, {
  double? maxWidth,
  double? maxHeight,
  int? imageQuality,
});

typedef CameraControllerFactory = MobileScannerController Function();

@immutable
class ItemFormImageState {
  const ItemFormImageState({
    this.imageUrl,
    this.isUploading = false,
  });

  final String? imageUrl;
  final bool isUploading;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemFormImageState &&
          runtimeType == other.runtimeType &&
          imageUrl == other.imageUrl &&
          isUploading == other.isUploading;

  @override
  int get hashCode => Object.hash(imageUrl, isUploading);
}

@immutable
class ItemFormStoreSelection {
  const ItemFormStoreSelection({
    this.store,
    this.storeName,
  });

  final StoreType? store;
  final String? storeName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemFormStoreSelection &&
          runtimeType == other.runtimeType &&
          store == other.store &&
          storeName == other.storeName;

  @override
  int get hashCode => Object.hash(store, storeName);
}

@immutable
class ItemFormVoiceState {
  const ItemFormVoiceState({
    this.isListening = false,
    this.errorMessage,
    this.permissionDenied = false,
    this.lastParsed,
    this.parsedItems = const <ParsedItemData>[],
    this.transcript = '',
  });

  final bool isListening;
  final String? errorMessage;
  final bool permissionDenied;
  final ParsedItemData? lastParsed;
  final List<ParsedItemData> parsedItems;
  final String transcript;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemFormVoiceState &&
          runtimeType == other.runtimeType &&
          isListening == other.isListening &&
          errorMessage == other.errorMessage &&
          permissionDenied == other.permissionDenied &&
          lastParsed == other.lastParsed &&
          listEquals(parsedItems, other.parsedItems) &&
          transcript == other.transcript;

  @override
  int get hashCode => Object.hash(
        isListening,
        errorMessage,
        permissionDenied,
        lastParsed,
        Object.hashAll(parsedItems),
        transcript,
      );
}

@immutable
class ItemFormScannerState {
  const ItemFormScannerState({
    this.isLookingUp = false,
    this.lastProduct,
    this.errorMessage,
    this.hasCamera = false,
  });

  final bool isLookingUp;
  final BarcodeProductInfo? lastProduct;
  final String? errorMessage;
  final bool hasCamera;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemFormScannerState &&
          runtimeType == other.runtimeType &&
          isLookingUp == other.isLookingUp &&
          lastProduct == other.lastProduct &&
          errorMessage == other.errorMessage &&
          hasCamera == other.hasCamera;

  @override
  int get hashCode =>
      Object.hash(isLookingUp, lastProduct, errorMessage, hasCamera);
}
