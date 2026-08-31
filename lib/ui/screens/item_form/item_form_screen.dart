import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/items/services/barcode_catalog_service.dart';
import '../../../features/items/services/voice_item_parser.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../models/shopping_item.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Форматтер для удобного ввода цены с поддержкой запятой/точки и максимум 2 знаков центов.
class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({this.decimalRange = 2})
      : assert(decimalRange > 0);

  final int decimalRange;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String newText = newValue.text.replaceAll(',', '.');

    if (newText.isEmpty) {
      return newValue.copyWith(text: '');
    }

    if (newText.contains('.')) {
      final parts = newText.split('.');
      if (parts.length > 2) {
        return oldValue;
      }
      if (parts[1].length > decimalRange) {
        return oldValue;
      }
    }

    if (double.tryParse(newText) == null) {
      return oldValue;
    }

    return newValue.copyWith(text: newText);
  }
}

enum ItemInputMode {
  manual,
  voice,
  scan,
}

/// Модальная шторка добавления и редактирования товара.
///
/// Поддерживает 3 способа ввода:
/// 1. Ручной (Manual) — стандартный ввод полей в стиле форм авторизации.
/// 2. Голосом (Voice) — диктовка через микрофон и интеллектуальный парсинг.
/// 3. Сканер (Scan) — сканирование штрихкода через камеру устройства.
class ItemFormScreen extends ConsumerStatefulWidget {
  const ItemFormScreen({super.key, this.item});

  /// Существующий товар для редактирования (null для создания нового).
  final ShoppingItem? item;

  /// Открывает модальную шторку формы добавления/редактирования товара.
  static Future<Map<String, Object?>?> show(
    BuildContext context, {
    ShoppingItem? item,
  }) {
    return showModalBottomSheet<Map<String, Object?>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => ItemFormScreen(item: item),
    );
  }

  @override
  ConsumerState<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends ConsumerState<ItemFormScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  late final TextEditingController _noteController;
  late final TextEditingController _voiceTextController;
  late final TextEditingController _barcodeController;

  late StoreType _selectedStore;
  late String _selectedStoreName;
  String? _selectedImageUrl;
  ItemInputMode _currentMode = ItemInputMode.manual;

  // Распознавание речи через микрофон
  final SpeechToText _speechToText = SpeechToText();
  bool _speechInitialized = false;
  bool _isListening = false;
  Timer? _listeningSimulationTimer;
  ParsedItemData? _lastParsedVoiceData;
  List<ParsedItemData> _parsedVoiceItems = [];

  // Камера и сканер штрихкодов
  final BarcodeCatalogService _barcodeService = BarcodeCatalogService();
  MobileScannerController? _cameraController;
  late final AnimationController _scannerAnimController;
  late final Animation<double> _scannerLaserAnim;
  BarcodeProductInfo? _lastScannedProduct;
  String? _scanErrorMessage;
  bool _isScanningLookup = false;
  Timer? _nameDebounceTimer;
  bool _userCustomPhoto = false;
  bool _userClearedPhoto = false;
  bool _isAutoFetchedImage = false;
  String? _autoFetchedForName;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();

    final item = widget.item;

    _nameController = TextEditingController(text: item?.name ?? '');
    _nameController.addListener(_onNameChanged);
    _quantityController = TextEditingController(
      text: (item?.quantity ?? 1).toString(),
    );
    _priceController = TextEditingController(
      text: item?.estimatedPrice != null
          ? item!.estimatedPrice!.toStringAsFixed(2)
          : '',
    );
    _noteController = TextEditingController(text: item?.note ?? '');
    _voiceTextController = TextEditingController();
    _barcodeController = TextEditingController();

    final initialKey = item?.storeKey ?? 'walmart';
    _selectedStore = _storeKeyToType(initialKey);
    _selectedStoreName = item?.storeKey ?? 'Walmart';
    _selectedImageUrl = item?.imageUrl;
    if (_selectedImageUrl != null && _selectedImageUrl!.isNotEmpty) {
      _userCustomPhoto = true;
    }

    _scannerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _scannerLaserAnim = Tween<double>(begin: 0.1, end: 0.9).animate(
      CurvedAnimation(
        parent: _scannerAnimController,
        curve: Curves.easeInOut,
      ),
    );
  }

  void _onNameChanged() {
    if (mounted) setState(() {});
    if (_userCustomPhoto || _userClearedPhoto) return;

    _nameDebounceTimer?.cancel();
    final name = _nameController.text.trim();

    // Если поле названия стёрто или стало короче 2 символов
    if (name.length < 2) {
      if (_isAutoFetchedImage) {
        setState(() {
          _selectedImageUrl = null;
          _isAutoFetchedImage = false;
          _autoFetchedForName = null;
        });
      }
      return;
    }

    // Если название изменилось (например, стёрли и ввели новое) — запускаем поиск под новое название
    final isDifferentName = _autoFetchedForName == null ||
        _autoFetchedForName!.toLowerCase() != name.toLowerCase();

    if (isDifferentName ||
        _selectedImageUrl == null ||
        _selectedImageUrl!.isEmpty) {
      _nameDebounceTimer = Timer(const Duration(milliseconds: 400), () {
        _lookupProductImageByName(name);
      });
    }
  }

  Future<void> _lookupProductImageByName(String name) async {
    if (!mounted) return;
    if (_userCustomPhoto || _userClearedPhoto) return;

    final trimmedName = name.trim();
    if (trimmedName.length < 2) return;

    // Игнорируем плейсхолдеры и числовые штрихкоды, чтобы они не затирали картинку случайным товаром
    final lower = trimmedName.toLowerCase();
    if (lower.startsWith('kroger product #') ||
        lower.startsWith('товар #') ||
        lower.startsWith('product #') ||
        RegExp(r'^\d+$').hasMatch(trimmedName)) {
      return;
    }

    final info = await _barcodeService.searchByName(
      trimmedName,
      preferredStore: _selectedStore,
    );
    if (!mounted) return;
    if (_userCustomPhoto || _userClearedPhoto) return;

    final currentName = _nameController.text.trim();
    if (currentName.length < 2) return;

    if (info != null && info.imageUrl != null && info.imageUrl!.isNotEmpty) {
      setState(() {
        _selectedImageUrl = info.imageUrl;
        _isAutoFetchedImage = true;
        _autoFetchedForName = currentName;
      });
    } else if (_isAutoFetchedImage) {
      // Если под новое название фото не нашлось, а ранее стояло авто-фото от старого названия — сбрасываем
      setState(() {
        _selectedImageUrl = null;
        _isAutoFetchedImage = false;
        _autoFetchedForName = null;
      });
    }
  }

  StoreType _storeKeyToType(String key) {
    switch (key.toLowerCase()) {
      case 'kroger':
        return StoreType.kroger;
      case 'other':
        return StoreType.other;
      case 'walmart':
      default:
        return StoreType.walmart;
    }
  }

  @override
  void dispose() {
    _nameDebounceTimer?.cancel();
    _listeningSimulationTimer?.cancel();
    _scannerAnimController.dispose();
    _cameraController?.dispose();
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _noteController.dispose();
    _voiceTextController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  void _handleVoiceInput(String text) {
    final trimmed = text.trim();
    if (trimmed.isNotEmpty) {
      final items = VoiceItemParser.parseMultiple(trimmed);
      if (items.length > 1) {
        setState(() {
          _parsedVoiceItems = items;
          _lastParsedVoiceData = items.first;
        });
        _applyParsedVoiceData(items.first);
        _lookupImagesForMultipleVoiceItems(items);
      } else if (items.isNotEmpty) {
        setState(() {
          _parsedVoiceItems = [];
          _lastParsedVoiceData = items.first;
        });
        _applyParsedVoiceData(items.first);
      }
    } else {
      setState(() {
        _parsedVoiceItems = [];
        _lastParsedVoiceData = null;
      });
    }
  }

  Future<void> _lookupImagesForMultipleVoiceItems(
      List<ParsedItemData> items) async {
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      if (item.name.isNotEmpty && item.imageUrl == null) {
        final info = await _barcodeService.searchByName(
          item.name,
          preferredStore: item.store,
        );
        if (!mounted) return;
        if (info != null &&
            info.imageUrl != null &&
            info.imageUrl!.isNotEmpty) {
          setState(() {
            if (i < _parsedVoiceItems.length) {
              _parsedVoiceItems[i] = _parsedVoiceItems[i].copyWith(
                imageUrl: info.imageUrl,
              );
            }
          });
        }
      }
    }
  }

  void _applyParsedVoiceData(ParsedItemData parsed) {
    setState(() {
      _lastParsedVoiceData = parsed;
      if (parsed.name.isNotEmpty) {
        _nameController.text = parsed.name;
      }
      _quantityController.text = parsed.quantity.toString();
      if (parsed.estimatedPrice != null) {
        _priceController.text = parsed.estimatedPrice!.toStringAsFixed(2);
      }
      _selectedStore = parsed.store;
      _selectedStoreName = parsed.store.label;
      if (parsed.note != null && parsed.note!.isNotEmpty) {
        _noteController.text = parsed.note!;
      }
    });

    if (parsed.name.isNotEmpty &&
        (_selectedImageUrl == null || _selectedImageUrl!.isEmpty)) {
      if (!_userCustomPhoto && !_userClearedPhoto) {
        _lookupProductImageByName(parsed.name);
      }
    }
  }

  Future<void> _toggleVoiceListening() async {
    if (_isListening) {
      _listeningSimulationTimer?.cancel();
      if (_speechToText.isListening) {
        await _speechToText.stop();
      }
      setState(() {
        _isListening = false;
      });
      final text = _voiceTextController.text.trim();
      if (text.isNotEmpty) {
        _handleVoiceInput(text);
      }
      return;
    }

    final localeCode =
        Localizations.localeOf(context).languageCode == 'ru'
            ? 'ru_RU'
            : 'en_US';

    try {
      if (!_speechInitialized) {
        _speechInitialized = await _speechToText.initialize(
          onStatus: (status) {
            if (!mounted) return;
            if (status == 'done' || status == 'notListening') {
              setState(() {
                _isListening = false;
              });
            }
          },
          onError: (error) {
            if (!mounted) return;
            setState(() {
              _isListening = false;
            });
          },
        );
      }

      if (_speechInitialized) {
        setState(() {
          _isListening = true;
          _voiceTextController.text = '';
          _parsedVoiceItems = [];
          _lastParsedVoiceData = null;
        });
        await _speechToText.listen(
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
            if (!mounted) return;
            setState(() {
              _voiceTextController.text = result.recognizedWords;
            });
            _handleVoiceInput(result.recognizedWords);
          },
        );
      } else {
        _simulateVoiceRecognition();
      }
    } catch (_) {
      _simulateVoiceRecognition();
    }
  }

  void _simulateVoiceRecognition() {
    setState(() {
      _isListening = true;
    });

    final samplePhrases = [
      'Купить молоко 2 шт, хлеб 1 шт и сыр в Волмарт',
      'Молоко 2 шт за 85 в Волмарт',
      'Хлеб бородинский 1 штука в Крогер',
      'Яблоки гала 3 шт по 45 рублей',
      '2 пачки печенья и сок в Крогер',
    ];
    final phrase = (samplePhrases..shuffle()).first;

    int charIndex = 0;
    _voiceTextController.text = '';
    _parsedVoiceItems = [];
    _lastParsedVoiceData = null;
    _listeningSimulationTimer?.cancel();
    _listeningSimulationTimer = Timer.periodic(
      const Duration(milliseconds: 65),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (charIndex < phrase.length) {
          charIndex++;
          _voiceTextController.text = phrase.substring(0, charIndex);
          _handleVoiceInput(_voiceTextController.text);
        } else {
          timer.cancel();
          setState(() {
            _isListening = false;
          });
        }
      },
    );
  }

  Future<void> _onBarcodeScanned(String barcode) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (cleanCode.isEmpty) return;

    setState(() {
      _barcodeController.text = cleanCode;
      _isScanningLookup = true;
      _scanErrorMessage = null;
    });

    final info = await _barcodeService.lookupOnline(
      cleanCode,
      preferredStore: _selectedStore,
    );

    if (!mounted) return;

    setState(() {
      _isScanningLookup = false;
      if (info != null) {
        _nameDebounceTimer?.cancel();
        _lastScannedProduct = info;
        _scanErrorMessage = null;
        _selectedStore = info.suggestedStore;
        _selectedStoreName = info.suggestedStore.label;
        _autoFetchedForName = info.name;
        if (info.imageUrl != null && info.imageUrl!.isNotEmpty) {
          _selectedImageUrl = info.imageUrl;
          _isAutoFetchedImage = true;
          _userCustomPhoto = false;
          _userClearedPhoto = false;
        }
        _nameController.text = info.name;
        _nameDebounceTimer?.cancel();
        if (info.estimatedPrice != null) {
          _priceController.text = info.estimatedPrice!.toStringAsFixed(2);
        }
        if (info.quantity != null && info.quantity!.isNotEmpty) {
          _noteController.text = info.quantity!;
        }
      } else {
        _lastScannedProduct = null;
        _scanErrorMessage = context.l10n.scanBarcodeNotFound;
        if (_nameController.text.trim().isEmpty) {
          _nameController.text = context.l10n.defaultItemNameBarcode(cleanCode);
        }
      }
    });
  }

  void _decrementQuantity() {
    final current = int.tryParse(_quantityController.text.trim()) ?? 1;
    if (current > 1) {
      HapticFeedback.selectionClick();
      setState(() {
        _quantityController.text = (current - 1).toString();
      });
    }
  }

  void _incrementQuantity() {
    final current = int.tryParse(_quantityController.text.trim()) ?? 1;
    if (current < 9999) {
      HapticFeedback.selectionClick();
      setState(() {
        _quantityController.text = (current + 1).toString();
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _selectedImageUrl = picked.path;
          _userCustomPhoto = true;
          _userClearedPhoto = false;
        });
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.uploadImageFailed);
      }
    }
  }

  void _showImagePickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final hasPhoto = _selectedImageUrl != null && _selectedImageUrl!.isNotEmpty;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 28),
                    Text(
                      context.l10n.itemPhotoModalTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.primaryShadow,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    context.l10n.takePhoto,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickImage(ImageSource.camera);
                  },
                ),
                const Divider(color: AppColors.divider, height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.photo_library_rounded,
                      color: AppColors.primaryShadow,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    context.l10n.chooseFromGallery,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (hasPhoto) ...[
                  const Divider(color: AppColors.divider, height: 1),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      context.l10n.removePhoto,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      setState(() {
                        _selectedImageUrl = null;
                        _userCustomPhoto = false;
                        _userClearedPhoto = true;
                        _isAutoFetchedImage = false;
                        _autoFetchedForName = null;
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildImagePreview() {
    final img = _selectedImageUrl?.trim();
    if (img != null && img.isNotEmpty) {
      if (img.startsWith('http://') || img.startsWith('https://')) {
        final secureUrl =
            img.startsWith('http://') ? 'https://${img.substring(7)}' : img;
        return Image.network(
          secureUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              color: AppColors.primaryAccent.withValues(alpha: 0.08),
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryAccent,
                  ),
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        );
      }
      final file = File(img);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        );
      }
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    final name = _nameController.text.toLowerCase();
    IconData icon = Icons.shopping_basket_outlined;

    if (name.contains('молок') ||
        name.contains('milk') ||
        name.contains('сыр') ||
        name.contains('cheese') ||
        name.contains('масло') ||
        name.contains('butter') ||
        name.contains('йогурт') ||
        name.contains('творог') ||
        name.contains('сметан')) {
      icon = Icons.local_drink_outlined;
    } else if (name.contains('хлеб') ||
        name.contains('bread') ||
        name.contains('выпеч') ||
        name.contains('булк') ||
        name.contains('батон') ||
        name.contains('выпечк') ||
        name.contains('круассан') ||
        name.contains('печень')) {
      icon = Icons.bakery_dining_outlined;
    } else if (name.contains('яблок') ||
        name.contains('фрукт') ||
        name.contains('apple') ||
        name.contains('банан') ||
        name.contains('banana') ||
        name.contains('овощ') ||
        name.contains('томат') ||
        name.contains('помидор') ||
        name.contains('огурец') ||
        name.contains('картоф') ||
        name.contains('ябло') ||
        name.contains('огур')) {
      icon = Icons.eco_outlined;
    } else if (name.contains('мясо') ||
        name.contains('meat') ||
        name.contains('куриц') ||
        name.contains('chicken') ||
        name.contains('рыб') ||
        name.contains('fish') ||
        name.contains('говядин') ||
        name.contains('свинин') ||
        name.contains('фарш')) {
      icon = Icons.restaurant_outlined;
    } else if (name.contains('вод') ||
        name.contains('water') ||
        name.contains('сок') ||
        name.contains('juice') ||
        name.contains('напит') ||
        name.contains('чай') ||
        name.contains('кофе')) {
      icon = Icons.coffee_outlined;
    }

    return Container(
      color: AppColors.primaryAccent.withValues(alpha: 0.10),
      child: Center(
        child: Icon(
          icon,
          size: 36,
          color: AppColors.primaryShadow,
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hint,
    IconData? prefixIcon,
    Widget? prefixWidget,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.authFieldHint,
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: AppColors.textTertiary, size: 18)
          : prefixWidget,
      filled: true,
      fillColor: AppColors.background,
      isDense: true,
      border: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.divider),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.divider),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.primaryShadow),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
    );
  }

  Widget _buildTagSelectorPlaceholder() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Тег',
          style: AppTextStyles.authFieldLabel,
        ),
        const SizedBox(height: 4),
        InkWell(
          borderRadius: AppRadius.mediumBorder,
          onTap: () {
            showAppSnackBar(
              context,
              'Выбор тегов скоро появится',
            );
          },
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.local_offer_outlined,
                      size: 14,
                      color: AppColors.primaryShadow,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Без тега',
                    style: AppTextStyles.authFieldText.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.add_rounded,
                  color: AppColors.textTertiary,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _save() {
    if (_currentMode == ItemInputMode.voice && _parsedVoiceItems.length > 1) {
      final result = <String, Object?>{
        'isMultiple': true,
        'items': _parsedVoiceItems.map((item) => <String, Object?>{
          'name': item.name,
          'quantity': item.quantity,
          'store': item.store,
          'price': item.estimatedPrice,
          'note': item.note,
          'imageUrl': item.imageUrl,
        }).toList(),
      };
      Navigator.of(context).pop(result);
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 1;
    final priceText = _priceController.text.trim();
    final price = priceText.isEmpty ? null : double.tryParse(priceText);
    final note = _noteController.text.trim();
    final barcode = _barcodeController.text.trim();

    if (barcode.isNotEmpty && name.isNotEmpty) {
      _barcodeService.saveCustomBarcode(
        BarcodeProductInfo(
          barcode: barcode,
          name: name,
          suggestedStore: _selectedStore,
          estimatedPrice: price,
          imageUrl: _selectedImageUrl,
          source: 'Пользовательский',
        ),
      ).ignore();
    }

    final result = <String, Object?>{
      'name': name,
      'quantity': quantity,
      'store': _selectedStore,
      'storeKey': _selectedStoreName.isNotEmpty
          ? _selectedStoreName
          : _selectedStore.name,
      'price': price,
      'note': note.isEmpty ? null : note,
      'imageUrl': _selectedImageUrl,
    };

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth <= 360;
    final horizontalPadding = isCompact ? 12.0 : 16.0;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.90),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          // Верхний индикатор перетаскивания (drag handle)
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(999),
            ),
          ),

          // Шапка шторки: иконка + заголовок + крестик
          Padding(
            padding: EdgeInsets.fromLTRB(horizontalPadding + 4, 10, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _isEditing
                              ? Icons.edit_note_rounded
                              : Icons.add_shopping_cart_rounded,
                          size: 18,
                          color: AppColors.primaryShadow,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _isEditing
                              ? context.l10n.editItemTitle
                              : context.l10n.addItemTitle,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: isCompact
                                ? AppFontSizes.body
                                : AppFontSizes.titleMedium,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),

          // Слайдер выбора способа ввода (только при создании нового товара)
          if (!_isEditing)
            Padding(
              padding: EdgeInsets.fromLTRB(horizontalPadding, 10, horizontalPadding, 4),
              child: AppSegmentedControl<ItemInputMode>(
                selectedValue: _currentMode,
                onChanged: (mode) {
                  setState(() {
                    _currentMode = mode;
                    _isListening = false;
                    _listeningSimulationTimer?.cancel();
                    if (mode == ItemInputMode.scan) {
                      _scannerAnimController.repeat(reverse: true);
                      _cameraController ??= MobileScannerController(
                        detectionSpeed: DetectionSpeed.noDuplicates,
                        returnImage: false,
                      );
                    } else {
                      _scannerAnimController.stop();
                    }
                  });
                },
                items: [
                  AppSegmentItem(
                    value: ItemInputMode.manual,
                    label: context.l10n.inputModeManual,
                    icon: Icons.edit_note_rounded,
                  ),
                  AppSegmentItem(
                    value: ItemInputMode.voice,
                    label: context.l10n.inputModeVoice,
                    icon: Icons.mic_rounded,
                  ),
                  AppSegmentItem(
                    value: ItemInputMode.scan,
                    label: context.l10n.inputModeScan,
                    icon: Icons.qr_code_scanner_rounded,
                  ),
                ],
              ),
            ),

          // Прокручиваемое содержимое формы (сжимается до нужного размера без пустых пространств)
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Секция голосового ввода
                    if (!_isEditing && _currentMode == ItemInputMode.voice) ...[
                      _buildVoiceInputSection(),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Секция сканера штрихкодов
                    if (!_isEditing && _currentMode == ItemInputMode.scan) ...[
                      _buildScannerSection(),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Верхний блок: Крупная фотография + Многострочное название товара
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Квадратный аватар/фотография товара с бейджем камеры
                        GestureDetector(
                          onTap: _showImagePickerSheet,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 82,
                                height: 82,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.divider,
                                    width: 1.5,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: _buildImagePreview(),
                                ),
                              ),
                              Positioned(
                                right: -4,
                                bottom: -4,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryAccent,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primaryShadow.withValues(alpha: 0.25),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Поле: Название товара (отображается полностью на 2-3 строки без прокрутки)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.itemNameLabel,
                                style: AppTextStyles.authFieldLabel,
                              ),
                              const SizedBox(height: 4),
                              TextFormField(
                                controller: _nameController,
                                style: AppTextStyles.authFieldText,
                                maxLength: 60,
                                minLines: 2,
                                maxLines: 3,
                                keyboardType: TextInputType.multiline,
                                buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                                inputFormatters: [
                                  LengthLimitingTextInputFormatter(60),
                                ],
                                decoration: _buildInputDecoration(
                                  hint: context.l10n.itemNameHint,
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return context.l10n.enterItemNameError;
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Ряд: Выбор магазина + Плейсхолдер добавления тегов
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: StoreSelector(
                            selected: _selectedStore,
                            selectedStoreName: _selectedStoreName,
                            availableStores: ref.watch(customStoresProvider),
                            onChanged: (store) {
                              setState(() {
                                _selectedStore = store;
                                _selectedStoreName = store.label;
                              });
                            },
                            onStoreNameChanged: (name) {
                              setState(() {
                                _selectedStoreName = name;
                                _selectedStore = _storeKeyToType(name);
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _buildTagSelectorPlaceholder(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Ряд: Количество (степпер + прямой ввод без 0) и Цена (с поддержкой центов)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Количество с кнопками + / - и защитой от 0
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.quantityLabel,
                                style: AppTextStyles.authFieldLabel,
                              ),
                              const SizedBox(height: 4),
                              Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: AppRadius.mediumBorder,
                                  border: Border.all(color: AppColors.divider),
                                ),
                                child: Row(
                                  children: [
                                    Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: const BorderRadius.horizontal(
                                          left: Radius.circular(11),
                                        ),
                                        onTap: (int.tryParse(_quantityController.text) ?? 1) > 1
                                            ? _decrementQuantity
                                            : null,
                                        child: Container(
                                          width: 38,
                                          height: 44,
                                          alignment: Alignment.center,
                                          child: Icon(
                                            Icons.remove_rounded,
                                            size: 18,
                                            color: (int.tryParse(_quantityController.text) ?? 1) > 1
                                                ? AppColors.textPrimary
                                                : AppColors.textTertiary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 44,
                                      color: AppColors.divider,
                                    ),
                                    Expanded(
                                      child: SizedBox(
                                        height: 44,
                                        child: Center(
                                          child: TextFormField(
                                            controller: _quantityController,
                                            textAlign: TextAlign.center,
                                            keyboardType: TextInputType.number,
                                            style: AppTextStyles.authFieldText.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                            decoration: const InputDecoration(
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              disabledBorder: InputBorder.none,
                                              errorBorder: InputBorder.none,
                                              focusedErrorBorder: InputBorder.none,
                                              filled: false,
                                              fillColor: Colors.transparent,
                                              contentPadding: EdgeInsets.zero,
                                              isDense: true,
                                            ),
                                            inputFormatters: [
                                              FilteringTextInputFormatter.digitsOnly,
                                              LengthLimitingTextInputFormatter(4),
                                            ],
                                            onChanged: (val) {
                                              if (val.isEmpty || val == '0' || val.startsWith('0')) {
                                                final clean = val.replaceAll(RegExp(r'^0+'), '');
                                                _quantityController.text = clean.isEmpty ? '1' : clean;
                                                _quantityController.selection = TextSelection.collapsed(
                                                  offset: _quantityController.text.length,
                                                );
                                              }
                                              setState(() {});
                                            },
                                            validator: (value) {
                                              if (value == null || value.trim().isEmpty) {
                                                return context.l10n.enterQuantityError;
                                              }
                                              final qty = int.tryParse(value.trim());
                                              if (qty == null || qty < 1) {
                                                return context.l10n.quantityMinError;
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 44,
                                      color: AppColors.divider,
                                    ),
                                    Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: const BorderRadius.horizontal(
                                          right: Radius.circular(11),
                                        ),
                                        onTap: (int.tryParse(_quantityController.text) ?? 1) < 9999
                                            ? _incrementQuantity
                                            : null,
                                        child: Container(
                                          width: 38,
                                          height: 44,
                                          alignment: Alignment.center,
                                          child: Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                            color: (int.tryParse(_quantityController.text) ?? 1) < 9999
                                                ? AppColors.textPrimary
                                                : AppColors.textTertiary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),

                        // Цена с идентичным количеством шрифтом (bold 15sp)
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.priceOptionalLabel,
                                style: AppTextStyles.authFieldLabel,
                              ),
                              const SizedBox(height: 4),
                              TextFormField(
                                controller: _priceController,
                                style: AppTextStyles.authFieldText.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLength: 9,
                                buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: _buildInputDecoration(
                                  hint: '0.00',
                                  prefixIcon: Icons.attach_money_rounded,
                                ),
                                inputFormatters: [
                                  DecimalTextInputFormatter(decimalRange: 2),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Поле: Заметка
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.noteOptionalLabel,
                          style: AppTextStyles.authFieldLabel,
                        ),
                        const SizedBox(height: 4),
                        TextFormField(
                          controller: _noteController,
                          style: AppTextStyles.authFieldText,
                          maxLength: 80,
                          buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(80),
                          ],
                          maxLines: 1,
                          decoration: _buildInputDecoration(
                            hint: context.l10n.noteHint,
                            prefixIcon: Icons.notes_rounded,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Фирменная 3D-кнопка добавления в список / сохранения
          Container(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              8,
              horizontalPadding,
              bottomInset > 0
                  ? bottomInset + 10
                  : math.max(MediaQuery.of(context).viewPadding.bottom, 16) + 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.background,
              boxShadow: [
                BoxShadow(
                  color: AppColors.divider.withValues(alpha: 0.3),
                  offset: const Offset(0, -2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: SpringyButton(
              scaleDown: 0.96,
              onTap: _save,
              child: Container(
                constraints: const BoxConstraints(minHeight: 46),
                decoration: const BoxDecoration(
                  borderRadius: AppRadius.mediumBorder,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryShadow,
                      offset: Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isEditing
                            ? Icons.check_rounded
                            : Icons.add_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        _isEditing
                            ? context.l10n.saveChangesButton
                            : (_currentMode == ItemInputMode.voice &&
                                    _parsedVoiceItems.length > 1
                                ? 'Добавить все ${_parsedVoiceItems.length} товара'
                                : context.l10n.addToListButton),
                        style: AppTextStyles.authButtonLabel,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // СЕКЦИЯ: ГОЛОСОВОЙ ВВОД
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildVoiceInputSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.largeBorder,
        border: Border.all(
          color: _isListening ? AppColors.primaryAccent : AppColors.divider,
          width: _isListening ? 1.5 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.divider,
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.mic_rounded,
                  size: 16,
                  color: AppColors.primaryShadow,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.voiceInputTitle,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_voiceTextController.text.isNotEmpty)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () {
                    setState(() {
                      _voiceTextController.clear();
                      _parsedVoiceItems = [];
                      _lastParsedVoiceData = null;
                    });
                  },
                  child: Text(
                    context.l10n.voiceClear,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Анимированная кнопка микрофона
          Center(
            child: SpringyButton(
              scaleDown: 0.90,
              onTap: _toggleVoiceListening,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isListening
                      ? AppColors.error
                      : AppColors.primaryAccent,
                  boxShadow: [
                    BoxShadow(
                      color: (_isListening
                              ? AppColors.error
                              : AppColors.primaryShadow)
                          .withValues(alpha: 0.35),
                      blurRadius: _isListening ? 16 : 6,
                      spreadRadius: _isListening ? 4 : 0,
                    ),
                  ],
                ),
                child: Icon(
                  _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Статус
          Text(
            _isListening
                ? context.l10n.voiceListening
                : context.l10n.voiceInputPrompt,
            style: AppTextStyles.bodySecondary.copyWith(
              fontWeight: _isListening ? FontWeight.w700 : FontWeight.w500,
              color: _isListening
                  ? AppColors.error
                  : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // Поле ввода/распознавания текста речи
          TextField(
            controller: _voiceTextController,
            maxLines: 2,
            style: AppTextStyles.bodyPrimary,
            decoration: InputDecoration(
              hintText: context.l10n.voiceInputExample,
              hintStyle: AppTextStyles.bodySecondary.copyWith(
                color: AppColors.textTertiary,
              ),
              filled: true,
              fillColor: AppColors.segmentBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.mediumBorder,
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: _handleVoiceInput,
          ),
          const SizedBox(height: 8),

          // 1. Мультитоварный блок распознанных товаров
          if (_voiceTextController.text.isNotEmpty && _parsedVoiceItems.length > 1) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryAccent.withValues(alpha: 0.3),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.checklist_rounded,
                        size: 16,
                        color: AppColors.primaryShadow,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Найдено товаров: ${_parsedVoiceItems.length}',
                        style: AppTextStyles.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryShadow,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Все будут добавлены',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _parsedVoiceItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final item = _parsedVoiceItems[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${index + 1}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryShadow,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: AppTextStyles.bodyPrimary.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${item.quantity} ${item.unit ?? "шт"} • ${item.store.label}${item.estimatedPrice != null ? " • \$${item.estimatedPrice!.toStringAsFixed(2)}" : ""}',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.textTertiary,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                setState(() {
                                  _parsedVoiceItems.removeAt(index);
                                  if (_parsedVoiceItems.length == 1) {
                                    _applyParsedVoiceData(_parsedVoiceItems.first);
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ] else if (_voiceTextController.text.isNotEmpty && _lastParsedVoiceData != null) ...[
            // 2. Одиночный товар: цветные Slot Chips
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.primaryAccent.withValues(alpha: 0.18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 14,
                        color: AppColors.primaryAccent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Распознанные данные:',
                        style: AppTextStyles.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (_lastParsedVoiceData!.name.isNotEmpty)
                        _buildSlotChip(
                          icon: Icons.shopping_bag_outlined,
                          label: _lastParsedVoiceData!.name,
                          color: AppColors.primaryAccent,
                        ),
                      _buildSlotChip(
                        icon: Icons.format_list_numbered_rounded,
                        label: '${_lastParsedVoiceData!.quantity} ${_lastParsedVoiceData!.unit ?? "шт"}',
                        color: AppColors.krogerForeground,
                      ),
                      if (_lastParsedVoiceData!.estimatedPrice != null)
                        _buildSlotChip(
                          icon: Icons.attach_money_rounded,
                          label: '\$${_lastParsedVoiceData!.estimatedPrice!.toStringAsFixed(2)}',
                          color: AppColors.primary,
                        ),
                      _buildSlotChip(
                        icon: Icons.storefront_outlined,
                        label: _lastParsedVoiceData!.store.label,
                        color: AppColors.walmartForeground,
                      ),
                      if (_lastParsedVoiceData!.note != null &&
                          _lastParsedVoiceData!.note!.isNotEmpty)
                        _buildSlotChip(
                          icon: Icons.edit_note_rounded,
                          label: _lastParsedVoiceData!.note!,
                          color: AppColors.textSecondary,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            // 3. Примеры фраз для быстрого тестирования
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _buildVoiceExampleChip('🥛 Молоко 2 шт, хлеб и сыр в Волмарт'),
                _buildVoiceExampleChip('🍞 Хлеб 1 шт в Крогер'),
                _buildVoiceExampleChip('🍌 Бананы 3 кг за 140р'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSlotChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceExampleChip(String phrase) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {
        _voiceTextController.text = phrase;
        final parsed = VoiceItemParser.parse(phrase);
        _applyParsedVoiceData(parsed);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.segmentBackground,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.divider),
        ),
        child: Text(
          phrase,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // СЕКЦИЯ: СКАНЕР ШТРИХКОДОВ
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildScannerSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.largeBorder,
        border: Border.all(color: AppColors.divider),
        boxShadow: const [
          BoxShadow(
            color: AppColors.divider,
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 16,
                  color: AppColors.primaryShadow,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.scanBarcodePrompt,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Видоискатель сканера с реальной камерой и анимированным лазером
          Center(
            child: Container(
              width: double.infinity,
              height: 140,
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: AppRadius.largeBorder,
                border: Border.all(
                  color: AppColors.primaryAccent.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: AppRadius.largeBorder,
                child: Stack(
                  children: [
                    // Реальный видоискатель камеры MobileScanner
                    if (_cameraController != null)
                      MobileScanner(
                        controller: _cameraController,
                        onDetect: (capture) {
                          for (final barcode in capture.barcodes) {
                            if (barcode.rawValue != null &&
                                barcode.rawValue!.isNotEmpty) {
                              _onBarcodeScanned(barcode.rawValue!);
                              break;
                            }
                          }
                        },
                      ),

                    // Сетка видоискателя
                    Center(
                      child: Container(
                        width: 170,
                        height: 80,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.barcode_reader,
                            color: Colors.white30,
                            size: 44,
                          ),
                        ),
                      ),
                    ),

                    // Анимированный лазерный луч
                    AnimatedBuilder(
                      animation: _scannerLaserAnim,
                      builder: (context, child) {
                        return Positioned(
                          top: _scannerLaserAnim.value * 140,
                          left: 20,
                          right: 20,
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.error.withValues(alpha: 0.8),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    // Подсказка снизу
                    Positioned(
                      bottom: 8,
                      left: 0,
                      right: 0,
                      child: Text(
                        context.l10n.scanBarcodePrompt,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: Colors.white70,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 1. Индикатор активного поиска в базах данных
          if (_isScanningLookup)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withValues(alpha: 0.08),
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: AppColors.primaryAccent.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Поиск в базах Kroger, Walmart и Open Food Facts...',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primaryShadow,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // 2. Результат сканирования (карточка найденного товара с фото)
          if (!_isScanningLookup && _lastScannedProduct != null)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.08),
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_lastScannedProduct!.imageUrl != null &&
                      _lastScannedProduct!.imageUrl!.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        _lastScannedProduct!.imageUrl!.startsWith('http://')
                            ? 'https://${_lastScannedProduct!.imageUrl!.substring(7)}'
                            : _lastScannedProduct!.imageUrl!,
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            width: 46,
                            height: 46,
                            color: AppColors.segmentBackground,
                            child: const Center(
                              child: SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: AppColors.primaryAccent,
                                ),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, _, _) => Container(
                          width: 46,
                          height: 46,
                          color: AppColors.segmentBackground,
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            size: 22,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                        size: 22,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _lastScannedProduct!.name,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _lastScannedProduct!.source,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primaryShadow,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.segmentBackground,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _lastScannedProduct!.suggestedStore.label,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            if (_lastScannedProduct!.estimatedPrice != null) ...[
                              const SizedBox(width: 6),
                              Text(
                                '\$${_lastScannedProduct!.estimatedPrice!.toStringAsFixed(2)}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // 3. Ошибка сканирования
          if (!_isScanningLookup && _scanErrorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _scanErrorMessage!,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.error,
                ),
              ),
            ),

          const SizedBox(height: 8),

          // Поле ручного ввода штрихкода
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _barcodeController,
                    keyboardType: TextInputType.number,
                    style: AppTextStyles.bodyPrimary,
                    decoration: InputDecoration(
                      hintText: context.l10n.scanBarcodeHint,
                      hintStyle: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.textTertiary,
                      ),
                      filled: true,
                      fillColor: AppColors.segmentBackground,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.mediumBorder,
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SpringyButton(
                onTap: () {
                  final code = _barcodeController.text.trim();
                  if (code.isNotEmpty) {
                    _onBarcodeScanned(code);
                  }
                },
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  child: Text(
                    context.l10n.scanManualAction,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Образцы штрихкодов для мгновенного теста
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: BarcodeCatalogService.sampleBarcodes.take(6).map((p) {
              return InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _onBarcodeScanned(p.barcode),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.segmentBackground,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Text(
                    p.name.split(' ').take(2).join(' '),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}