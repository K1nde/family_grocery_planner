import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/utils/app_version_provider.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../controllers/settings_controller.dart';
import '../stores_settings_screen.dart';
import '../tags_settings_screen.dart';
import 'currency_picker_sheet.dart';
import 'language_picker_sheet.dart';
import 'notification_settings_sheet.dart';
import 'settings_dialogs.dart';
import 'theme_picker_sheet.dart';

/// Вспомогательный заголовок секции настроек в стиле Notion (капс 11px).
Widget _buildSectionHeader(BuildContext context, String title) {
  final colors = AppThemeColors.of(context);
  return Padding(
    padding: const EdgeInsets.only(left: 2, bottom: AppSpacing.sm),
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

/// Базовый элемент списка настроек в стиле Notion с мягкой пастельной иконкой.
Widget _buildSettingsTile({
  required BuildContext context,
  required IconData icon,
  required String title,
  String? subtitle,
  Widget? trailing,
  required VoidCallback onTap,
  Color? iconColor,
  Color? iconBackgroundColor,
  Color? titleColor,
}) {
  final colors = AppThemeColors.of(context);
  final effectiveIconColor = iconColor ?? colors.notionWarmGrey;
  final effectiveIconBg = iconBackgroundColor ?? colors.notionWarmGreyBg;

  return Material(
    color: Colors.transparent,
    child: InkWell(
      splashColor: Colors.transparent,
      highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: 11,
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: effectiveIconBg,
                borderRadius: BorderRadius.circular(AppRadius.xs + 1),
                border: colors.adaptIconBorder(),
              ),
              child: Icon(
                icon,
                color: effectiveIconColor,
                size: 16,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: titleColor ?? colors.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 1.5),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 11.5,
                        color: colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: trailing,
              ),
            ],
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: colors.textTertiary,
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
    final colors = AppThemeColors.of(context);
    final customStores = ref.watch(customStoresProvider);
    final customTags = ref.watch(customTagsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(context, context.l10n.settingsSectionCatalogs),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: colors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Column(
            children: [
              // 1. Магазины (Notion Blue)
              _buildSettingsTile(
                context: context,
                icon: Icons.storefront_outlined,
                iconColor: colors.notionBlue,
                iconBackgroundColor: colors.notionBlueBg,
                title: context.l10n.storesSettings,
                subtitle: context.l10n.storesSettingsSubtitle,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.notionWarmGreyBg,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    context.l10n.customStoresCountBadge(customStores.length),
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.textTertiary,
                    ),
                  ),
                ),
                onTap: () => StoresSettingsScreen.show(context),
              ),

              Divider(height: 1, thickness: 1, color: colors.divider),

              // 2. Теги товаров (Notion Purple)
              _buildSettingsTile(
                context: context,
                icon: Icons.label_outline_rounded,
                iconColor: colors.notionPurple,
                iconBackgroundColor: colors.notionPurpleBg,
                title: context.l10n.tagsSettings,
                subtitle: context.l10n.settingsItemTagsSubtitle,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.notionWarmGreyBg,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    context.l10n.customTagsCountBadge(customTags.length),
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.textTertiary,
                    ),
                  ),
                ),
                onTap: () => TagsSettingsScreen.show(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Карточка настроек приложения (Язык, Тема, Валюта, Уведомления, Подписка Pro).
class SettingsPreferencesCard extends ConsumerStatefulWidget {
  const SettingsPreferencesCard({
    super.key,
    required this.controller,
  });

  final SettingsController controller;

  @override
  ConsumerState<SettingsPreferencesCard> createState() =>
      _SettingsPreferencesCardState();
}

class _SettingsPreferencesCardState
    extends ConsumerState<SettingsPreferencesCard> {
  final GlobalKey _languageAnchorKey = GlobalKey();
  final GlobalKey _themeAnchorKey = GlobalKey();

  String _resolveThemeLabel(BuildContext context, ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return context.l10n.themeModeLight;
      case ThemeMode.dark:
        return context.l10n.themeModeDark;
      case ThemeMode.system:
        return context.l10n.themeModeSystem;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final currentLocale = ref.watch(localeProvider);
    final currentThemeMode = ref.watch(themeModeProvider);
    final currentCurrency = ref.watch(currencyProvider);
    final languageLabel = currentLocale == null
        ? context.l10n.systemLanguage
        : (currentLocale.languageCode == 'ru'
            ? context.l10n.russian
            : context.l10n.english);
    final themeLabel = _resolveThemeLabel(context, currentThemeMode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(context, context.l10n.settingsSectionPreferences),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: colors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Column(
            children: [
              // 1. Выбор языка (Notion Blue)
              _buildSettingsTile(
                context: context,
                icon: Icons.language_outlined,
                iconColor: colors.notionBlue,
                iconBackgroundColor: colors.notionBlueBg,
                title: context.l10n.language,
                subtitle: context.l10n.settingsItemLanguageSubtitle,
                trailing: Container(
                  key: _languageAnchorKey,
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.notionWarmGreyBg,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        languageLabel,
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 13,
                        color: colors.notionWarmGrey,
                      ),
                    ],
                  ),
                ),
                onTap: () => showLanguagePickerSheet(
                  context,
                  ref,
                  anchorKey: _languageAnchorKey,
                ),
              ),

              Divider(height: 1, thickness: 1, color: colors.divider),

              // 2. Выбор темы оформления (Notion Purple)
              _buildSettingsTile(
                context: context,
                icon: Icons.dark_mode_outlined,
                iconColor: colors.notionPurple,
                iconBackgroundColor: colors.notionPurpleBg,
                title: context.l10n.themeSettingTitle,
                subtitle: context.l10n.themeSettingSubtitle,
                trailing: Container(
                  key: _themeAnchorKey,
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.notionWarmGreyBg,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        themeLabel,
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 13,
                        color: colors.notionWarmGrey,
                      ),
                    ],
                  ),
                ),
                onTap: () => showThemePickerSheet(
                  context,
                  ref,
                  anchorKey: _themeAnchorKey,
                ),
              ),

              Divider(height: 1, thickness: 1, color: colors.divider),

              // 3. Выбор валюты (Notion Teal)
              _buildSettingsTile(
                context: context,
                icon: Icons.payments_outlined,
                iconColor: colors.notionTeal,
                iconBackgroundColor: colors.notionTealBg,
                title: context.l10n.currencySettingTitle,
                subtitle: context.l10n.currencySettingSubtitle,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.notionWarmGreyBg,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    currentCurrency.pillLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                onTap: () => showCurrencyPickerSheet(context, ref),
              ),

              Divider(height: 1, thickness: 1, color: colors.divider),

              // 4. Уведомления (Notion Yellow/Ochre)
              _buildSettingsTile(
                context: context,
                icon: Icons.notifications_outlined,
                iconColor: colors.notionYellow,
                iconBackgroundColor: colors.notionYellowBg,
                title: context.l10n.notifications,
                subtitle: context.l10n.notificationsSubtitle,
                onTap: () => showNotificationSettingsSheet(
                  context,
                  widget.controller,
                ),
              ),

              Divider(height: 1, thickness: 1, color: colors.divider),

              // 5. Подписка Pro (Notion Green)
              _buildSettingsTile(
                context: context,
                icon: Icons.workspace_premium_outlined,
                iconColor: colors.notionGreen,
                iconBackgroundColor: colors.notionGreenBg,
                title: context.l10n.subscriptionManagement,
                subtitle: context.l10n.settingsItemProSubtitle,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.notionGreenBg,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 12,
                        color: colors.notionGreen,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        context.l10n.planBadgePro,
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: colors.notionGreen,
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
    final colors = AppThemeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(context, context.l10n.settingsSectionSupport),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: colors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Column(
            children: [
              // Справка и FAQ (Notion Warm Stone)
              _buildSettingsTile(
                context: context,
                icon: Icons.help_outline_rounded,
                iconColor: colors.notionWarmGrey,
                iconBackgroundColor: colors.notionWarmGreyBg,
                title: context.l10n.helpAndFaq,
                onTap: () => showSettingsInfoDialog(
                  context,
                  title: context.l10n.helpAndFaq,
                  message: context.l10n.faqDescription,
                ),
              ),

              Divider(height: 1, thickness: 1, color: colors.divider),

              // Политика конфиденциальности (Notion Warm Stone)
              _buildSettingsTile(
                context: context,
                icon: Icons.privacy_tip_outlined,
                iconColor: colors.notionWarmGrey,
                iconBackgroundColor: colors.notionWarmGreyBg,
                title: context.l10n.privacyPolicy,
                onTap: () => showSettingsInfoDialog(
                  context,
                  title: context.l10n.privacyPolicy,
                  message: context.l10n.privacyPolicyDescription,
                ),
              ),

              Divider(height: 1, thickness: 1, color: colors.divider),

              // Выйти из аккаунта (Notion Red)
              _buildSettingsTile(
                context: context,
                icon: Icons.logout_rounded,
                iconColor: colors.notionRed,
                iconBackgroundColor: colors.notionRedBg,
                title: context.l10n.signOutButton,
                titleColor: colors.notionRed,
                onTap: () => controller.signOut(context, ref),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Версия приложения в стиле Notion
        Center(
          child: Consumer(
            builder: (context, ref, _) {
              final version =
                  ref.watch(appVersionProvider).value ?? kFallbackAppVersion;
              return Text(
                context.l10n.appVersionLabel(version),
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 11,
                  color: colors.textTertiary,
                  letterSpacing: 0.3,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
