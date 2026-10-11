import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';
import '../custom_stores_sheet.dart';
import '../custom_tags_sheet.dart';
import 'language_picker_sheet.dart';
import 'notification_settings_sheet.dart';
import 'settings_dialogs.dart';

/// Вспомогательный заголовок секции настроек в стиле Notion (капс 11px).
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

/// Базовый элемент списка настроек в стиле Notion.
Widget _buildSettingsTile({
  required IconData icon,
  required String title,
  String? subtitle,
  Widget? trailing,
  required VoidCallback onTap,
  Color? iconColor,
  Color? titleColor,
}) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      splashColor: Colors.transparent,
      highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.outlineVariant,
                  width: 1.0,
                ),
              ),
              child: Icon(
                icon,
                color: iconColor ?? AppColors.textPrimary,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: titleColor ?? AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 1.5),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing,
            ],
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Карточка справочников и каталогов (Магазины и Теги товаров).
class SettingsCatalogsCard extends ConsumerWidget {
  const SettingsCatalogsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customStores = ref.watch(customStoresProvider);
    final customTags = ref.watch(customTagsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(context.l10n.settingsSectionCatalogs),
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
            children: [
              // 1. Магазины
              _buildSettingsTile(
                icon: Icons.storefront_outlined,
                title: context.l10n.storesSettings,
                subtitle: context.l10n.storesSettingsSubtitle,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    context.l10n.customStoresCountBadge(customStores.length),
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                onTap: () => CustomStoresSettingsSheet.show(context),
              ),

              const Divider(height: 1, thickness: 1, color: AppColors.divider),

              // 2. Теги товаров
              _buildSettingsTile(
                icon: Icons.local_offer_outlined,
                title: context.l10n.tagsSettings,
                subtitle: context.l10n.settingsItemTagsSubtitle,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    context.l10n.customTagsCountBadge(customTags.length),
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                onTap: () => CustomTagsSettingsSheet.show(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Карточка настроек приложения (Язык, Уведомления, Подписка Pro).
class SettingsPreferencesCard extends ConsumerWidget {
  const SettingsPreferencesCard({
    super.key,
    required this.controller,
  });

  final SettingsController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);
    final languageLabel = currentLocale == null
        ? context.l10n.systemLanguage
        : (currentLocale.languageCode == 'ru'
            ? context.l10n.russian
            : context.l10n.english);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(context.l10n.settingsSectionPreferences),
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
            children: [
              // 1. Выбор языка
              _buildSettingsTile(
                icon: Icons.language_outlined,
                title: context.l10n.language,
                subtitle: context.l10n.settingsItemLanguageSubtitle,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    languageLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                onTap: () => showLanguagePickerSheet(context, ref),
              ),

              const Divider(height: 1, thickness: 1, color: AppColors.divider),

              // 2. Уведомления
              _buildSettingsTile(
                icon: Icons.notifications_outlined,
                title: context.l10n.notifications,
                subtitle: context.l10n.notificationsSubtitle,
                onTap: () => showNotificationSettingsSheet(context, controller),
              ),

              const Divider(height: 1, thickness: 1, color: AppColors.divider),

              // 3. Подписка Pro
              _buildSettingsTile(
                icon: Icons.workspace_premium_outlined,
                title: context.l10n.subscriptionManagement,
                subtitle: context.l10n.settingsItemProSubtitle,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 12,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        context.l10n.planBadgePro,
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                onTap: () => showPremiumInfoDialog(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Карточка блока поддержки и выхода из аккаунта (FAQ, Политика, Выход).
class SettingsSupportCard extends ConsumerWidget {
  const SettingsSupportCard({
    super.key,
    required this.controller,
  });

  final SettingsController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(context.l10n.settingsSectionSupport),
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
            children: [
              // Справка и FAQ
              _buildSettingsTile(
                icon: Icons.help_outline_rounded,
                title: context.l10n.helpAndFaq,
                onTap: () => showSettingsInfoDialog(
                  context,
                  title: context.l10n.helpAndFaq,
                  message: context.l10n.faqDescription,
                ),
              ),

              const Divider(height: 1, thickness: 1, color: AppColors.divider),

              // Политика конфиденциальности
              _buildSettingsTile(
                icon: Icons.privacy_tip_outlined,
                title: context.l10n.privacyPolicy,
                onTap: () => showSettingsInfoDialog(
                  context,
                  title: context.l10n.privacyPolicy,
                  message: context.l10n.privacyPolicyDescription,
                ),
              ),

              const Divider(height: 1, thickness: 1, color: AppColors.divider),

              // Выйти из аккаунта
              _buildSettingsTile(
                icon: Icons.logout_rounded,
                iconColor: AppColors.error,
                title: context.l10n.signOutButton,
                titleColor: AppColors.error,
                onTap: () => controller.signOut(context, ref),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Версия приложения в стиле Notion
        Center(
          child: Text(
            context.l10n.appVersionLabel('1.0.0'),
            style: AppTextStyles.bodySecondary.copyWith(
              fontSize: 11,
              color: AppColors.textTertiary,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }
}
