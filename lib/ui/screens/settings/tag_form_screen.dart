import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../components/buttons/app_button.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

/// Модальный экран создания и редактирования тега / категории в стиле Notion (Modal Page Sheet).
/// Выезжает снизу с понятной структурой свойств и прижатой кнопкой действия,
/// полностью повторяя дизайн-паттерн экрана добавления товара.
class TagFormScreen extends ConsumerStatefulWidget {
  static const int maxTagNameLength = 20;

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
  bool _allowPop = false;

  late final String _baselineName;
  late final int _baselineColorValue;

  bool get _isEditing => widget.initialTag != null;

  bool get _hasUnsavedChanges =>
      _nameController.text != _baselineName ||
      _selectedColorValue != _baselineColorValue;

  @override
  void initState() {
    super.initState();
    final initialName = widget.initialTag?.name ?? widget.initialName ?? '';
    _nameController = TextEditingController(text: initialName);
    _nameFocusNode = FocusNode();

    _selectedColorValue = ItemTag.normalizeColorValue(
      widget.initialTag?.colorValue ?? ItemTag.presetColorValues.first,
    );
    _baselineName = initialName;
    _baselineColorValue = _selectedColorValue;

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

    if (name.length > TagFormScreen.maxTagNameLength) {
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
      try {
        await ref.read(customTagsProvider.notifier).updateTag(
              ItemTag(
                id: oldTag.id,
                name: name,
                colorValue: _selectedColorValue,
              ),
            );

        if (mounted) {
          _allowPop = true;
          Navigator.of(context).pop(
            ItemTag(
              id: oldTag.id,
              name: name,
              colorValue: _selectedColorValue,
            ),
          );
        }
      } catch (_) {
        if (mounted) {
          showAppSnackBar(
            context,
            context.l10n.somethingWentWrong,
            isError: true,
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isSaving = false);
        }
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
      try {
        await ref.read(customTagsProvider.notifier).addTag(
              name,
              _selectedColorValue,
            );

        if (mounted) {
          final createdTag = ref
              .read(customTagsProvider)
              .where((t) => t.name.toLowerCase() == name.toLowerCase())
              .firstOrNull;
          _allowPop = true;
          Navigator.of(context).pop(
            createdTag ??
                ItemTag(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: name,
                  colorValue: _selectedColorValue,
                ),
          );
        }
      } catch (_) {
        if (mounted) {
          showAppSnackBar(
            context,
            context.l10n.somethingWentWrong,
            isError: true,
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isSaving = false);
        }
      }
    }
  }

  Future<void> _confirmAndDelete() async {
    final tag = widget.initialTag;
    if (tag == null || _isSaving) return;

    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.delete,
      message: context.l10n.deleteTagConfirm(tag.name),
      confirmLabel: context.l10n.delete,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(customTagsProvider.notifier).deleteTag(tag.id);
      if (mounted) {
        _allowPop = true;
        Navigator.of(context).pop(null);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          context.l10n.somethingWentWrong,
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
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
            borderRadius: AppRadius.buttonBorder,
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
            maxLength: TagFormScreen.maxTagNameLength,
            inputFormatters: [
              LengthLimitingTextInputFormatter(TagFormScreen.maxTagNameLength),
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

  Future<void> _handleCloseAttempt() async {
    if (_isSaving) return;
    if (!_hasUnsavedChanges) {
      if (mounted) {
        _allowPop = true;
        Navigator.of(context).pop();
      }
      return;
    }

    final shouldDiscard = await showAppConfirmDialog(
      context,
      title: context.l10n.unsavedChangesTitle,
      message: context.l10n.unsavedChangesMessage,
      confirmLabel: context.l10n.discardChangesButton,
      cancelLabel: context.l10n.keepEditingButton,
      isDestructive: true,
    );
    if (shouldDiscard == true && mounted) {
      _allowPop = true;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final scaffold = Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: colors.textPrimary,
          ),
          tooltip: context.l10n.cancel,
          onPressed: _handleCloseAttempt,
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
        actions: [
          if (_isEditing)
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: colors.error,
              ),
              tooltip: context.l10n.delete,
              onPressed: _isSaving ? null : _confirmAndDelete,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant,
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
                        color: colors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: AppRadius.mediumBorder,
                        border: Border.all(
                          color: colors.outlineVariant,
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
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount:
                                      MediaQuery.sizeOf(context).width <= 360
                                          ? 5
                                          : 7,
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
                                  return Semantics(
                                    button: true,
                                    selected: isSelected,
                                    label: context.l10n.tagColorOptionSemantics(
                                      index + 1,
                                    ),
                                    excludeSemantics: true,
                                    child: InkWell(
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      borderRadius: AppRadius.pillBorder,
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
                                                ? colors.textPrimary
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
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: colors.outlineVariant,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.remove_red_eye_outlined,
                                size: 16,
                                color: colors.textTertiary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.l10n.tagPreviewLabel,
                                  style: AppTextStyles.bodySecondary.copyWith(
                                    color: colors.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Builder(
                                  builder: (context) {
                                    final previewPalette =
                                        colors.resolveTagColors(
                                      Color(_selectedColorValue),
                                    );
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: previewPalette.background,
                                        borderRadius: AppRadius.xsBorder,
                                      ),
                                      child: Text(
                                        _nameController.text.trim().isEmpty
                                            ? context.l10n.tagLabel
                                            : _nameController.text.trim(),
                                        style: AppTextStyles.labelMedium
                                            .copyWith(
                                          color: previewPalette.foreground,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  },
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: AppButton(
                label: _isEditing
                    ? context.l10n.saveAction
                    : context.l10n.addCustomTag,
                icon: _isEditing ? Icons.check_rounded : Icons.add_rounded,
                variant: AppButtonVariant.obsidian,
                isLoading: _isSaving,
                expand: true,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _nameController,
      child: scaffold,
      builder: (context, _, child) {
        return PopScope(
          canPop: _allowPop || !_hasUnsavedChanges,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !_allowPop) {
              unawaited(_handleCloseAttempt());
            }
          },
          child: child!,
        );
      },
    );
  }
}
