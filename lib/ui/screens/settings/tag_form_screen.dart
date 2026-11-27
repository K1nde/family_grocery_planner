import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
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

    _selectedColorValue = ItemTag.normalizeColorValue(
      widget.initialTag?.colorValue ?? ItemTag.presetColorValues.first,
    );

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

    if (name.length > 8) {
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

  Widget _buildTitleSection() {
    final currentColor = Color(_selectedColorValue);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: currentColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: currentColor.withValues(alpha: 0.35),
              width: 1.0,
            ),
          ),
          child: Center(
            child: Icon(
              Icons.label_rounded,
              size: 26,
              color: currentColor,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppTextField(
            variant: AppTextFieldVariant.title,
            controller: _nameController,
            focusNode: _nameFocusNode,
            maxLength: 8,
            inputFormatters: [
              LengthLimitingTextInputFormatter(8),
            ],
            hintText: context.l10n.tagNameLabel,
            errorText: _errorText,
            onChanged: (_) {
              setState(() {
                if (_errorText != null) _errorText = null;
              });
            },
            onFieldSubmitted: (_) => _save(),
          ),
        ),
      ],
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
            Icons.arrow_back_ios_new_rounded,
            size: 18,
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
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const SnappyBouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Чистый заголовок Notion: Иконка тега + Название
                    _buildTitleSection(),
                    const SizedBox(height: 16),

                    // Сетка выбора цвета (Notion Color Palette)
                    Text(
                      context.l10n.tagColorLabel.toUpperCase(),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 344),
                              child: GridView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: ItemTag.presetColorValues.length,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: 1,
                                ),
                                itemBuilder: (context, index) {
                                  final colorValue =
                                      ItemTag.presetColorValues[index];
                                  final isSelected =
                                      _selectedColorValue == colorValue;
                                  final color = Color(colorValue);
                                  return InkWell(
                                    splashColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () {
                                      setState(() {
                                        _selectedColorValue = colorValue;
                                      });
                                      HapticFeedback.selectionClick();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(2.5),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.textPrimary
                                              : Colors.transparent,
                                          width: 1.8,
                                        ),
                                      ),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle,
                                        ),
                                        child: isSelected
                                            ? const Center(
                                                child: Icon(
                                                  Icons.check_rounded,
                                                  size: 15,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : null,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.outlineVariant,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(
                                Icons.remove_red_eye_outlined,
                                size: 16,
                                color: AppColors.textTertiary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                context.l10n.tagPreviewLabel,
                                style: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(_selectedColorValue)
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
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
                            ],
                          ),
                        ],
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
    ),
  ),
);
  }
}
