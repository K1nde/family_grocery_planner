import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/items/services/barcode_catalog_service.dart';
import '../../../features/items/services/voice_item_parser.dart';
import '../../../models/shopping_item.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/fields/app_text_field.dart';
import '../../components/fields/store_selector.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

enum ItemInputMode {
  manual,
  voice,
  scan,
}

/// Модальная шторка добавления и редактирования товара.
///
/// Поддерживает 3 способа ввода:
/// 1. Ручной (Manual) — стандартный ввод полей.
/// 2. Голосом (Voice) — диктовка через микрофон и интеллектуальный парсинг.
/// 3. Сканер (Scan) — сканирование штрихкода через камеру устройства.
class ItemFormScreen extends StatefulWidget {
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
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  late final TextEditingController _noteController;
  late final TextEditingController _voiceTextController;
  late final TextEditingController _barcodeController;

  late StoreType _selectedStore;
  ItemInputMode _currentMode = ItemInputMode.manual;

  // Распознавание речи через микрофон
  final SpeechToText _speechToText = SpeechToText();
  bool _speechInitialized = false;
  bool _isListening = false;
  Timer? _listeningSimulationTimer;

  // Камера и сканер штрихкодов
  MobileScannerController? _cameraController;
  late final AnimationController _scannerAnimController;
  late final Animation<double> _scannerLaserAnim;
  BarcodeProductInfo? _lastScannedProduct;
  String? _scanErrorMessage;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();

    final item = widget.item;

    _nameController = TextEditingController(text: item?.name ?? '');
    _quantityController = TextEditingController(
      text: item?.quantity.toString() ?? '1',
    );
    _priceController = TextEditingController(
      text: item?.estimatedPrice?.toString() ?? '',
    );
    _noteController = TextEditingController(text: item?.note ?? '');
    _voiceTextController = TextEditingController();
    _barcodeController = TextEditingController();
    _selectedStore = _storeKeyToType(item?.storeKey ?? 'walmart');

    _scannerAnimController = AnimationController(
      duration: const Duration(milliseconds: 1600),
      vsync: this,
    );

    _scannerLaserAnim = Tween<double>(begin: 0.08, end: 0.92).animate(
      CurvedAnimation(
        parent: _scannerAnimController,
        curve: Curves.easeInOut,
      ),
    );
  }

  StoreType _storeKeyToType(String key) {
    switch (key) {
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
    _listeningSimulationTimer?.cancel();
    if (_speechToText.isListening) {
      _speechToText.stop();
    }
    _cameraController?.dispose();
    _scannerAnimController.dispose();
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _noteController.dispose();
    _voiceTextController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  void _applyParsedVoiceData(ParsedItemData parsed) {
    setState(() {
      if (parsed.name.isNotEmpty) {
        _nameController.text = parsed.name;
      }
      _quantityController.text = parsed.quantity.toString();
      if (parsed.estimatedPrice != null) {
        _priceController.text = parsed.estimatedPrice.toString();
      }
      _selectedStore = parsed.store;
      if (parsed.note != null && parsed.note!.isNotEmpty) {
        _noteController.text = parsed.note!;
      }
    });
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
        final parsed = VoiceItemParser.parse(text);
        _applyParsedVoiceData(parsed);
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

      if (_speechInitialized && _speechToText.isAvailable) {
        if (!mounted) return;
        setState(() {
          _isListening = true;
          _voiceTextController.text = '';
        });

        await _speechToText.listen(
          listenOptions: SpeechListenOptions(
            partialResults: true,
            cancelOnError: true,
            localeId: localeCode,
          ),
          onResult: (result) {
            if (!mounted) return;
            _voiceTextController.text = result.recognizedWords;
            final parsed = VoiceItemParser.parse(result.recognizedWords);
            _applyParsedVoiceData(parsed);
            if (result.finalResult) {
              setState(() {
                _isListening = false;
              });
            }
          },
        );
      } else {
        _runVoiceSimulation();
      }
    } catch (_) {
      _runVoiceSimulation();
    }
  }

  void _runVoiceSimulation() {
    setState(() {
      _isListening = true;
    });

    const samplePhrases = [
      'Молоко 2 шт по 85 рублей в Волмарт, жирность 3.2%',
      'Хлеб бородинский 1 штука в Крогер за 48 руб',
      'Яблоки свежие 3 кг за 140р в Волмарт',
      'Сыр российский 1 пачка за 185 рублей в Крогер',
    ];
    final phrase = (samplePhrases..shuffle()).first;

    int charIndex = 0;
    _voiceTextController.text = '';
    _listeningSimulationTimer?.cancel();
    _listeningSimulationTimer = Timer.periodic(
      const Duration(milliseconds: 70),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (charIndex < phrase.length) {
          charIndex++;
          _voiceTextController.text = phrase.substring(0, charIndex);
          final currentParsed =
              VoiceItemParser.parse(_voiceTextController.text);
          _applyParsedVoiceData(currentParsed);
        } else {
          timer.cancel();
          setState(() {
            _isListening = false;
          });
        }
      },
    );
  }

  void _onBarcodeScanned(String barcode) {
    final info = BarcodeCatalogService.lookup(barcode);
    setState(() {
      _barcodeController.text = barcode;
      if (info != null) {
        _lastScannedProduct = info;
        _scanErrorMessage = null;
        _nameController.text = info.name;
        _selectedStore = info.suggestedStore;
        if (info.estimatedPrice != null) {
          _priceController.text = info.estimatedPrice.toString();
        }
      } else {
        _lastScannedProduct = null;
        _scanErrorMessage = context.l10n.scanBarcodeNotFound;
        _nameController.text = 'Товар #$barcode';
      }
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 1;
    final priceText = _priceController.text.trim();
    final price = priceText.isEmpty ? null : double.tryParse(priceText);
    final note = _noteController.text.trim();

    final result = <String, Object?>{
      'name': name,
      'quantity': quantity,
      'store': _selectedStore,
      'price': price,
      'note': note.isEmpty ? null : note,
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
      height: screenHeight * 0.94,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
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
                            fontSize: isCompact ? 14 : 16,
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

          // Прокручиваемое содержимое формы
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 16),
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

                    // Поля формы
                    AppTextField(
                      controller: _nameController,
                      label: context.l10n.itemNameLabel,
                      hint: context.l10n.itemNameHint,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return context.l10n.enterItemNameError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    StoreSelector(
                      selected: _selectedStore,
                      onChanged: (store) {
                        setState(() {
                          _selectedStore = store;
                        });
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: AppTextField(
                            controller: _quantityController,
                            label: context.l10n.quantityLabel,
                            hint: '1',
                            keyboardType: TextInputType.number,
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
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 4,
                          child: AppTextField(
                            controller: _priceController,
                            label: context.l10n.priceOptionalLabel,
                            hint: '0.00',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _noteController,
                      label: context.l10n.noteOptionalLabel,
                      hint: context.l10n.noteHint,
                      maxLines: 2,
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
              10,
              horizontalPadding,
              bottomInset > 0
                  ? bottomInset + 12
                  : math.max(MediaQuery.of(context).viewPadding.bottom, 24) + 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.background,
              boxShadow: [
                BoxShadow(
                  color: AppColors.divider.withValues(alpha: 0.4),
                  offset: const Offset(0, -2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: SpringyButton(
              scaleDown: 0.96,
              onTap: _save,
              child: Container(
                constraints: const BoxConstraints(minHeight: 50),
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
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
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
                            : context.l10n.addToListButton,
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
                    fontSize: 14,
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
                width: 70,
                height: 70,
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
                  size: 32,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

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
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // Поле ввода/распознавания текста речи
          TextField(
            controller: _voiceTextController,
            maxLines: 2,
            style: AppTextStyles.bodyPrimary.copyWith(fontSize: 13),
            decoration: InputDecoration(
              hintText: context.l10n.voiceInputExample,
              hintStyle: AppTextStyles.bodySecondary.copyWith(
                color: AppColors.textTertiary,
                fontSize: 12,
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
            onChanged: (val) {
              if (val.trim().isNotEmpty) {
                final parsed = VoiceItemParser.parse(val);
                _applyParsedVoiceData(parsed);
              }
            },
          ),
          const SizedBox(height: 8),

          // Примеры фраз для быстрого тестирования
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _buildVoiceExampleChip('🥛 Молоко 2 шт по 85р в Волмарт'),
              _buildVoiceExampleChip('🍞 Хлеб 1 шт в Крогер'),
              _buildVoiceExampleChip('🍌 Бананы 3 кг за 140р'),
            ],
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
            fontSize: 11,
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
                    fontSize: 14,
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
                          fontSize: 11,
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

          // Результат сканирования или ошибка
          if (_lastScannedProduct != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${context.l10n.scanBarcodeSuccess}: ${_lastScannedProduct!.name}',
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          if (_scanErrorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _scanErrorMessage!,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.error,
                  fontSize: 11,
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
                    style: AppTextStyles.bodyPrimary.copyWith(fontSize: 12),
                    decoration: InputDecoration(
                      hintText: context.l10n.scanBarcodeHint,
                      hintStyle: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 11,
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
            children: BarcodeCatalogService.sampleBarcodes.take(4).map((p) {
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
                      fontSize: 11,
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