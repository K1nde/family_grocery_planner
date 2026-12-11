import 'dart:async';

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
import '../../components/fields/store_selector.dart';
import '../../components/media/app_cached_image.dart';
import '../../components/states/empty_state.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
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
    }
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final colors = AppThemeColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        title,
        style: AppTextStyles.labelSmall.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: colors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildStoreTile({
    required BuildContext context,
    required String rawStore,
    required bool isFirst,
    required bool isLast,
  }) {
    final colors = AppThemeColors.of(context);
    final store = StoresService.deserializeStore(rawStore);
    final customImagePath = store.customImagePath?.trim();
    final hasCustomImage =
        customImagePath != null && customImagePath.isNotEmpty;
    final isBrandedDefaultLogo =
        BrandedStoreCatalog.hasBrandedLogo(store.name) &&
            (store.iconName == null || store.iconName == 'storefront');

    Widget buildFallbackLeading() {
      if (isBrandedDefaultLogo) {
        return StoreSelector.buildStoreLogoForName(
          store.name,
          size: 32,
        );
      }
      return Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.10),
          borderRadius: AppRadius.smallBorder,
        ),
        child: Center(
          child: Icon(
            StoreIcons.getIcon(store.iconName),
            size: 18,
            color: colors.primary,
          ),
        ),
      );
    }

    return SwipeableSettingsTile(
      key: ValueKey(rawStore),
      isFirst: isFirst,
      isLast: isLast,
      onDelete: () => _confirmDelete(rawStore),
      child: InkWell(
        splashColor: Colors.transparent,
        highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
        borderRadius: BorderRadius.vertical(
          top: isFirst ? const Radius.circular(AppRadius.medium) : Radius.zero,
          bottom: isLast ? const Radius.circular(AppRadius.medium) : Radius.zero,
        ),
        onTap: () => _openEditStore(rawStore),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Иконка, брендовый логотип или фото магазина
              if (hasCustomImage)
                ClipRRect(
                  borderRadius: AppRadius.smallBorder,
                  child: AppCachedImage(
                    imageUrl: customImagePath,
                    width: 32,
                    height: 32,
                    memCacheWidth: 112,
                    memCacheHeight: 112,
                    fit: BoxFit.cover,
                    errorBuilder: (_) => buildFallbackLeading(),
                  ),
                )
              else
                buildFallbackLeading(),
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
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: colors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final stores = ref.watch(customStoresProvider);

    return Scaffold(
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
              child: Stack(
                children: [
                  CustomScrollView(
                    controller: _scrollController,
                    physics: const SnappyBouncingScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.lg,
                          AppSpacing.lg,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Информационная плашка Notion
                              RepaintBoundary(
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: colors.surface,
                                    borderRadius: AppRadius.mediumBorder,
                                    border: Border.all(
                                      color: colors.outlineVariant,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.info_outline_rounded,
                                        size: 18,
                                        color: colors.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          context.l10n.addCustomStorePrompt,
                                          style: AppTextStyles.bodySecondary
                                              .copyWith(
                                            fontSize: 13,
                                            color: colors.textSecondary,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              _buildSectionHeader(
                                context,
                                context.l10n.storesSettings,
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (stores.isEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.xl,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: EmptyState(
                              imageAsset: MascotAssets.emptyStores,
                              fallbackIcon: Icons.storefront_outlined,
                              title: context.l10n.noCustomStoresYet,
                              message: context.l10n.addCustomStorePrompt,
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            0,
                            AppSpacing.lg,
                            AppSpacing.xl,
                          ),
                          sliver: SliverList.builder(
                            itemCount: stores.length,
                            itemBuilder: (context, index) {
                              final isFirst = index == 0;
                              final isLast = index == stores.length - 1;
                              final radius = BorderRadius.vertical(
                                top: isFirst
                                    ? const Radius.circular(AppRadius.medium)
                                    : Radius.zero,
                                bottom: isLast
                                    ? const Radius.circular(AppRadius.medium)
                                    : Radius.zero,
                              );
                              return DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: radius,
                                  border: Border(
                                    top: BorderSide(
                                      color: colors.outlineVariant,
                                      width: 1.0,
                                    ),
                                    left: BorderSide(
                                      color: colors.outlineVariant,
                                      width: 1.0,
                                    ),
                                    right: BorderSide(
                                      color: colors.outlineVariant,
                                      width: 1.0,
                                    ),
                                    bottom: isLast
                                        ? BorderSide(
                                            color: colors.outlineVariant,
                                            width: 1.0,
                                          )
                                        : BorderSide.none,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: radius,
                                  child: _buildStoreTile(
                                    context: context,
                                    rawStore: stores[index],
                                    isFirst: isFirst,
                                    isLast: isLast,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: SpringyButton(
                scaleDown: 0.98,
                onTap: _openAddStore,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: BoxDecoration(
                    color: colors.textPrimary,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        color: colors.surface,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.l10n.addCustomStore,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: colors.surface,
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
