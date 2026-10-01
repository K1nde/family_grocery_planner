import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Модальная шторка управления списком тегов (в настройках профиля).
class CustomTagsSettingsSheet extends ConsumerStatefulWidget {
  const CustomTagsSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CustomTagsSettingsSheet(),
    );
  }

  @override
  ConsumerState<CustomTagsSettingsSheet> createState() =>
      _CustomTagsSettingsSheetState();
}

class _CustomTagsSettingsSheetState extends ConsumerState<CustomTagsSettingsSheet> {
  void _showAddTagSheet() {
    _TagFormSheet.show(context);
  }

  void _showEditTagSheet(ItemTag tag) {
    _TagFormSheet.show(context, initialTag: tag);
  }

  Future<void> _confirmDelete(ItemTag tag) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.deleteCustomTag,
      message: context.l10n.deleteTagConfirm(tag.name),
      confirmLabel: context.l10n.deleteAction,
      isDestructive: true,
    );

    if (confirmed == true) {
      await ref.read(customTagsProvider.notifier).deleteTag(tag.id);
      if (mounted) {
        showAppSnackBar(context, context.l10n.tagDeleted(tag.name));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customTags = ref.watch(customTagsProvider);
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.85),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.local_offer_outlined,
                          size: 20,
                          color: AppColors.primaryShadow,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        context.l10n.tagsSettings,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                children: [
                  if (customTags.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppRadius.largeBorder,
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.local_offer_outlined,
                            size: 38,
                            color: AppColors.textTertiary.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.l10n.noCustomTagsTitle,
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.l10n.noCustomTagsSubtitle,
                            style: AppTextStyles.bodySecondary.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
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
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        itemCount: customTags.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: AppColors.divider,
                        ),
                        itemBuilder: (context, index) {
                          final tag = customTags[index];
                          return _buildCustomTagTile(tag);
                        },
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SpringyButton(
                onTap: _showAddTagSheet,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: AppRadius.mediumBorder,
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.primaryShadow,
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.l10n.addCustomTag,
                        style: AppTextStyles.authButtonLabel.copyWith(
                          color: Colors.white,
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

  Widget _buildCustomTagTile(ItemTag tag) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tag.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Icon(
                Icons.local_offer_outlined,
                size: 20,
                color: tag.color,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tag.name,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: AppColors.textSecondary,
            tooltip: context.l10n.editCustomTag,
            onPressed: () => _showEditTagSheet(tag),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            color: AppColors.error,
            tooltip: context.l10n.deleteCustomTag,
            onPressed: () => _confirmDelete(tag),
          ),
        ],
      ),
    );
  }
}

class _TagFormSheet extends ConsumerStatefulWidget {
  const _TagFormSheet({this.initialTag});

  final ItemTag? initialTag;

  static Future<void> show(BuildContext context, {ItemTag? initialTag}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TagFormSheet(initialTag: initialTag),
    );
  }

  @override
  ConsumerState<_TagFormSheet> createState() => _TagFormSheetState();
}

class _TagFormSheetState extends ConsumerState<_TagFormSheet> {
  late final TextEditingController _controller;
  String? _errorText;
  late int _selectedColorValue;

  bool get _isEditing => widget.initialTag != null;

  @override
  void initState() {
    super.initState();
    if (widget.initialTag != null) {
      _controller = TextEditingController(text: widget.initialTag!.name);
      _selectedColorValue = widget.initialTag!.colorValue;
    } else {
      _controller = TextEditingController();
      _selectedColorValue = ItemTag.presetColorValues.first;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = context.l10n.tagNameEmptyError;
      });
      return;
    }

    final customTags = ref.read(customTagsProvider);

    if (_isEditing) {
      if (name.toLowerCase() != widget.initialTag!.name.toLowerCase()) {
        final isDuplicate = customTags.any((t) => t.name.toLowerCase() == name.toLowerCase() && t.id != widget.initialTag!.id);
        if (isDuplicate) {
          setState(() {
            _errorText = context.l10n.tagAlreadyExists;
          });
          return;
        }
      }

      final updated = widget.initialTag!.copyWith(name: name, colorValue: _selectedColorValue);
      ref.read(customTagsProvider.notifier).updateTag(updated);
      Navigator.of(context).pop();
      showAppSnackBar(context, context.l10n.tagUpdated(name));
    } else {
      final isDuplicate = customTags.any((t) => t.name.toLowerCase() == name.toLowerCase());
      if (isDuplicate) {
        setState(() {
          _errorText = context.l10n.tagAlreadyExists;
        });
        return;
      }

      ref.read(customTagsProvider.notifier).addTag(name, _selectedColorValue);
      Navigator.of(context).pop();
      showAppSnackBar(context, context.l10n.tagAdded(name));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.90),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Color(_selectedColorValue).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _isEditing ? Icons.edit_note_rounded : Icons.add_circle_outline_rounded,
                          size: 20,
                          color: Color(_selectedColorValue),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isEditing ? context.l10n.editCustomTag : context.l10n.addCustomTag,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: AppColors.textSecondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.tagNameLabel,
                      style: AppTextStyles.authFieldLabel,
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _controller,
                      autofocus: true,
                      maxLength: 10,
                      style: AppTextStyles.authFieldText,
                      decoration: InputDecoration(
                        hintText: context.l10n.tagNameHint,
                        hintStyle: AppTextStyles.authFieldHint,
                        errorText: _errorText,
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 12,
                        ),
                        border: const OutlineInputBorder(
                          borderRadius: AppRadius.mediumBorder,
                          borderSide: BorderSide(color: AppColors.divider),
                        ),
                        enabledBorder: const OutlineInputBorder(
                          borderRadius: AppRadius.mediumBorder,
                          borderSide: BorderSide(color: AppColors.divider),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.mediumBorder,
                          borderSide: BorderSide(color: Color(_selectedColorValue)),
                        ),
                      ),
                      onChanged: (val) {
                         if (_errorText != null) {
                           setState(() => _errorText = null);
                         }
                      },
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n.tagColorLabel,
                      style: AppTextStyles.authFieldLabel,
                    ),
                    const SizedBox(height: 10),

                    // Превью тега (в стиле иконки магазина)
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Color(_selectedColorValue).withValues(alpha: 0.12),
                            borderRadius: AppRadius.mediumBorder,
                            border: Border.all(
                              color: Color(_selectedColorValue),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.local_offer_outlined,
                              color: Color(_selectedColorValue),
                              size: 32,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            context.l10n.tagColorLabel,
                            style: AppTextStyles.bodySecondary.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 5,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                      ),
                      itemCount: ItemTag.presetColorValues.length,
                      itemBuilder: (context, index) {
                        final colorValue = ItemTag.presetColorValues[index];
                        final isSelected = colorValue == _selectedColorValue;
                        final tagColor = Color(colorValue);

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedColorValue = colorValue;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? tagColor.withValues(alpha: 0.12)
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? tagColor
                                    : AppColors.divider,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Icon(
                              Icons.local_offer_rounded,
                              color: isSelected ? tagColor : tagColor.withValues(alpha: 0.6),
                              size: 26,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    SpringyButton(
                      onTap: _submit,
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Color(_selectedColorValue),
                          borderRadius: AppRadius.mediumBorder,
                        ),
                        child: Text(
                          context.l10n.saveAction,
                          style: AppTextStyles.authButtonLabel.copyWith(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
