import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/app_settings_launcher.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../components/fields/store_selector.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../controllers/item_form_controller.dart';

/// Секция голосового ввода в форме товара.
class ItemFormVoiceSection extends StatelessWidget {
  const ItemFormVoiceSection({
    super.key,
    required this.controller,
  });

  final ItemFormController controller;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final currency = AppCurrencyScope.of(context);
    final localeCode = Localizations.localeOf(context).languageCode == 'ru'
        ? 'ru_RU'
        : 'en_US';

    return ValueListenableBuilder<ItemFormVoiceState>(
      valueListenable: controller.voiceStateNotifier,
      builder: (context, voiceState, _) {
        final isListening = voiceState.isListening;
        return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: isListening ? colors.notionPurple : colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.notionPurpleBg,
                  borderRadius: AppRadius.smallBorder,
                ),
                child: Center(
                  child: Icon(
                    Icons.mic_rounded,
                    size: 16,
                    color: colors.notionPurple,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.voiceInputTitle,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (controller.voiceTextController.text.isNotEmpty)
                Semantics(
                  button: true,
                  label: context.l10n.voiceClear,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        minimumSize: const Size(44, 44),
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      onPressed: controller.clearVoiceInput,
                      child: Text(
                        context.l10n.voiceClear,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textTertiary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Анимированная кнопка микрофона в стиле Notion
          Center(
            child: Semantics(
              button: true,
              toggled: isListening,
              label: context.l10n.voiceInputTitle,
              child: SpringyButton(
                scaleDown: 0.94,
                onTap: () => controller.toggleVoiceListening(
                  localeCode: localeCode,
                  permissionDeniedMessage:
                      context.l10n.microphonePermissionDeniedError,
                  unavailableMessage:
                      context.l10n.voiceRecognitionUnavailableError,
                ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isListening ? colors.notionRed : colors.notionPurpleBg,
                  border: Border.all(
                    color: isListening
                        ? colors.notionRed
                        : colors.notionPurple.withValues(alpha: 0.25),
                    width: 1.0,
                  ),
                  boxShadow: isListening
                      ? [
                          BoxShadow(
                            color: colors.notionRed.withValues(alpha: 0.25),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  isListening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: isListening ? colors.onError : colors.notionPurple,
                  size: 26,
                ),
              ),
            ),
          ),
          ),
          const SizedBox(height: 8),

          // Статус
          Text(
            isListening
                ? context.l10n.voiceListening
                : context.l10n.voiceInputPrompt,
            style: AppTextStyles.bodySecondary.copyWith(
              fontSize: 12,
              fontWeight: isListening ? FontWeight.w600 : FontWeight.w500,
              color: isListening ? colors.notionRed : colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          if (controller.voiceErrorMessage != null) ...[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              container: true,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: AppRadius.buttonBorder,
                  border: Border.all(
                    color: colors.error.withValues(alpha: 0.35),
                    width: 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          controller.voicePermissionDenied
                              ? Icons.mic_off_rounded
                              : Icons.info_outline_rounded,
                          size: 16,
                          color: colors.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            controller.voiceErrorMessage!,
                            style: AppTextStyles.bodySecondary.copyWith(
                              fontSize: 12,
                              color: colors.textPrimary,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (controller.voicePermissionDenied) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(44, 36),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            foregroundColor: colors.primary,
                          ),
                          onPressed: AppSettingsLauncher.openAppSettings,
                          icon: const Icon(Icons.settings_outlined, size: 15),
                          label: Text(
                            context.l10n.openSettingsAction,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Поле ввода/распознавания текста речи в стиле Notion (unboxed underline)
          TextField(
            controller: controller.voiceTextController,
            onTapOutside: (_) =>
                FocusManager.instance.primaryFocus?.unfocus(),
            maxLines: 2,
            style: AppTextStyles.bodyPrimary.copyWith(fontSize: 13),
            decoration: InputDecoration(
              hintText: context.l10n.voiceInputExample,
              hintStyle: AppTextStyles.bodySecondary.copyWith(
                color: colors.textTertiary,
                fontSize: 13,
              ),
              filled: false,
              fillColor: Colors.transparent,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 2,
                vertical: 8,
              ),
              border: UnderlineInputBorder(
                borderSide: BorderSide(
                  color: colors.outlineVariant,
                  width: 1.0,
                ),
              ),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(
                  color: colors.outlineVariant,
                  width: 1.0,
                ),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(
                  color: colors.textPrimary,
                  width: 1.4,
                ),
              ),
            ),
            onChanged: controller.handleVoiceInput,
          ),
          const SizedBox(height: 8),

          // 1. Мультитоварный блок распознанных товаров
          if (controller.voiceTextController.text.isNotEmpty &&
              controller.parsedVoiceItems.length > 1) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.notionGreenBg,
                borderRadius: AppRadius.buttonBorder,
                border: Border.all(
                  color: colors.notionGreen.withValues(alpha: 0.25),
                  width: 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.checklist_rounded,
                        size: 16,
                        color: colors.notionGreen,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          context.l10n.itemsFoundCount(
                            controller.parsedVoiceItems.length,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.notionGreen,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          context.l10n.allWillBeAdded,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: colors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int index = 0;
                          index < controller.parsedVoiceItems.length;
                          index++) ...[
                        if (index > 0) const SizedBox(height: 6),
                        Builder(
                          builder: (context) {
                            final item = controller.parsedVoiceItems[index];
                            final iconInfo =
                                ProductIconResolver.resolve(item.name);
                            final iconBg = colors.adaptIconBackground(
                              iconInfo.backgroundColor,
                              iconInfo.color,
                            );
                            final iconFg =
                                colors.adaptIconColor(iconInfo.color);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: AppRadius.smallBorder,
                                border: Border.all(
                                  color: colors.outlineVariant,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: iconBg,
                                      borderRadius: AppRadius.xsBorder,
                                    ),
                                    child: FaIcon(
                                      iconInfo.icon,
                                      size: 13,
                                      color: iconFg,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: AppTextStyles.bodyPrimary
                                              .copyWith(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${item.quantity} ${item.unit ?? context.l10n.qtySuffix} • ${item.store.localizedLabel(context)}${item.estimatedPrice != null ? " • ${formatCurrencySmart(item.estimatedPrice!, currency: currency)}" : ""}',
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                            color: colors.textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: colors.textTertiary,
                                    ),
                                    tooltip: context.l10n.delete,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 44,
                                      minHeight: 44,
                                    ),
                                    onPressed: () =>
                                        controller.removeParsedVoiceItem(index),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
        );
      },
    );
  }
}
