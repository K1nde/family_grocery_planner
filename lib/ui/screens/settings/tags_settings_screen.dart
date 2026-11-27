import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../components/app_top_bar.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/cards/swipeable_settings_tile.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/states/empty_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'tag_form_screen.dart';

/// Полноценный экран управления тегами товаров в стиле Notion.
/// Отображает чистый список тегов без раздутых инлайн-форм,
/// а создание и редактирование вынесены в единый модальный экран TagFormScreen.
class TagsSettingsScreen extends ConsumerStatefulWidget {
  const TagsSettingsScreen({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const TagsSettingsScreen(),
      ),
    );
  }

  @override
  ConsumerState<TagsSettingsScreen> createState() => _TagsSettingsScreenState();
}

class _TagsSettingsScreenState extends ConsumerState<TagsSettingsScreen> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openAddTag() async {
    unawaited(HapticFeedback.selectionClick());
    if (!mounted) return;
    await TagFormScreen.show(context);
  }

  Future<void> _openEditTag(ItemTag tag) async {
    unawaited(HapticFeedback.selectionClick());
    if (!mounted) return;
    await TagFormScreen.show(context, initialTag: tag);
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

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        title,
        style: AppTextStyles.labelSmall.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTagTile({
    required ItemTag tag,
    required bool isFirst,
    required bool isLast,
  }) {
    final color = Color(tag.colorValue);

    return SwipeableSettingsTile(
      key: ValueKey(tag.id),
      isFirst: isFirst,
      isLast: isLast,
      onDelete: () => _confirmDelete(tag),
      child: InkWell(
        splashColor: Colors.transparent,
        highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
        borderRadius: BorderRadius.vertical(
          top: isFirst ? const Radius.circular(12) : Radius.zero,
          bottom: isLast ? const Radius.circular(12) : Radius.zero,
        ),
        onTap: () => _openEditTag(tag),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Единый Notion-чип тега
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      tag.name,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Иконка перехода к редактированию в стиле Notion
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customTags = ref.watch(customTagsProvider);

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
          onPressed: () {
            unawaited(HapticFeedback.selectionClick());
            Navigator.of(context).pop();
          },
          tooltip: context.l10n.cancel,
        ),
        titleSpacing: 0,
        title: Text(
          context.l10n.tagsSettings,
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
              child: Stack(
                children: [
                  SingleChildScrollView(
                    controller: _scrollController,
                    physics: const SnappyBouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Информационная плашка Notion
                        RepaintBoundary(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.l10n.noCustomTagsSubtitle,
                                style: AppTextStyles.bodySecondary.copyWith(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // СЕКЦИЯ: ТЕГИ
                    _buildSectionHeader(context.l10n.tagsSettings),
                    if (customTags.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: EmptyState(
                          imageAsset: MascotAssets.emptyTagsStores,
                          fallbackIcon: Icons.label_outline_rounded,
                          title: context.l10n.noCustomTagsTitle,
                          message: context.l10n.noCustomTagsSubtitle,
                        ),
                      )
                    else
                      RepaintBoundary(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: Column(
                            children: [
                              for (int i = 0; i < customTags.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: AppColors.outlineVariant,
                                  ),
                                RepaintBoundary(
                                  child: _buildTagTile(
                                    tag: customTags[i],
                                    isFirst: i == 0,
                                    isLast: i == customTags.length - 1,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: NotionHeaderBottomFade(),
              ),
            ],
          ),
        ),

            // Фиксированная нижняя панель с кнопкой добавления тега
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
                onTap: _openAddTag,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: const BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 12),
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
