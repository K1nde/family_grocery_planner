import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/models/branded_store_spec.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../components/app_top_bar.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/cards/swipeable_settings_tile.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/empty_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'store_form_screen.dart';

/// Полноценный экран управления магазинами семьи в стиле Notion.
/// Отображает чистый список магазинов без раздутых инлайн-форм,
/// а создание и редактирование вынесены в единый модальный экран StoreFormScreen.
class StoresSettingsScreen extends ConsumerStatefulWidget {
  const StoresSettingsScreen({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const StoresSettingsScreen(),
      ),
    );
  }

  @override
  ConsumerState<StoresSettingsScreen> createState() =>
      _StoresSettingsScreenState();
}

class _StoresSettingsScreenState extends ConsumerState<StoresSettingsScreen> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openAddStore() async {
    unawaited(HapticFeedback.selectionClick());
    if (!mounted) return;
    await StoreFormScreen.show(context);
  }

  Future<void> _openEditStore(String rawStore) async {
    unawaited(HapticFeedback.selectionClick());
    final store = StoresService.deserializeStore(rawStore);
    if (!mounted) return;
    await StoreFormScreen.show(context, initialStore: store);
  }

  Future<void> _confirmDelete(String rawStore) async {
    final storeName = StoresService.extractStoreName(rawStore);
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.deleteCustomStore,
      message: context.l10n.deleteStoreConfirm(storeName),
      confirmLabel: context.l10n.deleteAction,
      isDestructive: true,
    );

    if (confirmed == true) {
      await ref.read(customStoresProvider.notifier).deleteStore(storeName);
      if (mounted) {
        showAppSnackBar(context, context.l10n.storeDeleted(storeName));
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

  Widget _buildStoreTile({
    required String rawStore,
    required bool isFirst,
    required bool isLast,
  }) {
    final store = StoresService.deserializeStore(rawStore);
    final hasCustomImage = store.customImagePath != null &&
        File(store.customImagePath!).existsSync();
    final isBrandedDefaultLogo = !hasCustomImage &&
        BrandedStoreCatalog.hasBrandedLogo(store.name) &&
        (store.iconName == null || store.iconName == 'storefront');

    return SwipeableSettingsTile(
      key: ValueKey(rawStore),
      isFirst: isFirst,
      isLast: isLast,
      onDelete: () => _confirmDelete(rawStore),
      child: InkWell(
        splashColor: Colors.transparent,
        highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
        borderRadius: BorderRadius.vertical(
          top: isFirst ? const Radius.circular(12) : Radius.zero,
          bottom: isLast ? const Radius.circular(12) : Radius.zero,
        ),
        onTap: () => _openEditStore(rawStore),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Иконка, брендовый логотип или фото магазина
              if (hasCustomImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.file(
                    File(store.customImagePath!),
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                  ),
                )
              else if (isBrandedDefaultLogo)
                StoreSelector.buildStoreLogoForName(
                  store.name,
                  size: 32,
                )
              else
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Center(
                    child: Icon(
                      StoreIcons.getIcon(store.iconName),
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              const SizedBox(width: 12),

              // Название магазина
              Expanded(
                child: Text(
                  store.name,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
    final stores = ref.watch(customStoresProvider);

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
          context.l10n.storesSettings,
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
                                context.l10n.addCustomStorePrompt,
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

                    // ЕДИНЫЙ СПИСОК МАГАЗИНОВ
                    _buildSectionHeader(context.l10n.storesSettings),
                    if (stores.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: EmptyState(
                          imageAsset: MascotAssets.emptyStores,
                          fallbackIcon: Icons.storefront_outlined,
                          title: context.l10n.noCustomStoresYet,
                          message: context.l10n.addCustomStorePrompt,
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
                              for (int i = 0; i < stores.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: AppColors.outlineVariant,
                                  ),
                                RepaintBoundary(
                                  child: _buildStoreTile(
                                    rawStore: stores[i],
                                    isFirst: i == 0,
                                    isLast: i == stores.length - 1,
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

            // Фиксированная нижняя панель с кнопкой добавления магазина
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
                onTap: _openAddStore,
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
                        context.l10n.addCustomStore,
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
