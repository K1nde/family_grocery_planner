import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';

/// Модальный экран создания и редактирования тега / категории в стиле Notion (Modal Page Sheet).
/// Выезжает снизу с понятной структурой свойств и прижатой кнопкой действия,
/// полностью повторяя дизайн-паттерн экрана добавления товара.
class TagFormScreen extends ConsumerStatefulWidget {
  const TagFormScreen({
    super.key,
    this.initialTag,
    this.initialName,
  });

  /// Существующий тег для редактирования (null для создания).
  final ItemTag? initialTag;

  /// Начальное имя (если передано при быстром создании).
  final String? initialName;

  /// Открывает модальный экран формы тега.
  static Future<ItemTag?> show(
    BuildContext context, {
    ItemTag? initialTag,
    String? initialName,
  }) {
    return Navigator.of(context).push<ItemTag?>(
      MaterialPageRoute<ItemTag?>(
        fullscreenDialog: true,
        builder: (_) => TagFormScreen(
          initialTag: initialTag,
          initialName: initialName,
        ),
      ),
    );
  }

  @override
  ConsumerState<TagFormScreen> createState() => _TagFormScreenState();
}

class _TagFormScreenState extends ConsumerState<TagFormScreen> {
  late final TextEditingController _nameController;
  late final FocusNode _nameFocusNode;

  late int _selectedColorValue;
  String? _errorText;
  bool _isSaving = false;

  bool get _isEditing => widget.initialTag != null;

  @override
  void initState() {
    super.initState();
    final initialName = widget.initialTag?.name ?? widget.initialName ?? '';
    _nameController = TextEditingController(text: initialName);
    _nameFocusNode = FocusNode();

    _selectedColorValue =
        widget.initialTag?.colorValue ?? ItemTag.presetColorValues.first;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _nameFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = context.l10n.tagNameEmptyError;
      });
      return;
    }

    if (name.length > 10) {
      setState(() {
        _errorText = context.l10n.tagNameTooLongError;
      });
      return;
    }

    final tags = ref.read(customTagsProvider);

    if (_isEditing) {
      final oldTag = widget.initialTag!;
      final isDuplicate = tags.any(
        (t) =>
            t.id != oldTag.id &&
            t.name.trim().toLowerCase() == name.toLowerCase(),
      );

      if (isDuplicate) {
        setState(() {
          _errorText = context.l10n.tagAlreadyExists;
        });
        return;
      }

      setState(() => _isSaving = true);
      await ref.read(customTagsProvider.notifier).updateTag(
            ItemTag(
              id: oldTag.id,
              name: name,
              colorValue: _selectedColorValue,
            ),
          );

      if (mounted) {
        showAppSnackBar(context, context.l10n.tagUpdated(name));
        Navigator.of(context).pop(
          ItemTag(
            id: oldTag.id,
            name: name,
            colorValue: _selectedColorValue,
          ),
        );
      }
    } else {
      final isDuplicate = tags.any(
        (t) => t.name.trim().toLowerCase() == name.toLowerCase(),
      );

      if (isDuplicate) {
        setState(() {
          _errorText = context.l10n.tagAlreadyExists;
        });
        return;
      }

      setState(() => _isSaving = true);
      await ref.read(customTagsProvider.notifier).addTag(
            name,
            _selectedColorValue,
          );

      if (mounted) {
        showAppSnackBar(context, context.l10n.tagAdded(name));
        final createdTag = ref
            .read(customTagsProvider)
            .where((t) => t.name.toLowerCase() == name.toLowerCase())
            .firstOrNull;
        Navigator.of(context).pop(
          createdTag ??
              ItemTag(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: name,
                colorValue: _selectedColorValue,
              ),
        );
      }
    }
  }

  Widget _buildPropertyRow({
    required IconData icon,
    required String label,
    required Widget child,
    double minHeight = 46,
  }) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 120,
            child: Row(
              children: [
                Icon(icon, size: 16, color: AppColors.textTertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.close_rounded,
            size: 22,
            color: AppColors.textPrimary,
          ),
          tooltip: context.l10n.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Text(
          _isEditing
              ? context.l10n.editCustomTag
              : context.l10n.addCustomTag,
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.outlineVariant,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Notion Property Card
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Свойство 1: Название тега
                          _buildPropertyRow(
                            icon: Icons.label_outline_rounded,
                            label: context.l10n.tagNameLabel,
                            child: TextField(
                              controller: _nameController,
                              focusNode: _nameFocusNode,
                              onTapOutside: (_) =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              maxLength: 10,
                              style: AppTextStyles.bodyPrimary.copyWith(
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                hintText: context.l10n.tagNameHint,
                                hintStyle: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.textTertiary,
                                  fontSize: 14,
                                ),
                                errorText: _errorText,
                                errorStyle: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.error,
                                  fontSize: 11,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                isDense: true,
                                counterText: '',
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (_) {
                                setState(() {
                                  if (_errorText != null) _errorText = null;
                                });
                              },
                              onSubmitted: (_) => _save(),
                            ),
                          ),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.outlineVariant,
                          ),

                          // Свойство 2: Превью тега
                          _buildPropertyRow(
                            icon: Icons.remove_red_eye_outlined,
                            label: context.l10n.tagPreviewLabel,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(_selectedColorValue)
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  _nameController.text.trim().isEmpty
                                      ? context.l10n.tagLabel
                                      : _nameController.text.trim(),
                                  style: AppTextStyles.labelMedium.copyWith(
                                    color: Color(_selectedColorValue),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Сетка выбора цвета (Notion Color Palette)
                    Text(
                      context.l10n.tagColorLabel,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: ItemTag.presetColorValues.map((colorValue) {
                          final isSelected = _selectedColorValue == colorValue;
                          final color = Color(colorValue);
                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () {
                              setState(() {
                                _selectedColorValue = colorValue;
                              });
                              HapticFeedback.selectionClick();
                            },
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.textPrimary
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                              child: isSelected
                                  ? const Center(
                                      child: Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    )
                                  : null,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Фиксированная нижняя контрастная кнопка действия
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(
                    color: AppColors.outlineVariant,
                    width: 1.0,
                  ),
                ),
              ),
              child: SpringyButton(
                scaleDown: 0.98,
                onTap: _save,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: const BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isEditing
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isEditing
                                  ? context.l10n.saveAction
                                  : context.l10n.addCustomTag,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
