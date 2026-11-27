import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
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
    final currency = AppCurrencyScope.of(context);
    final isListening = controller.isListening;
    final localeCode = Localizations.localeOf(context).languageCode == 'ru'
        ? 'ru_RU'
        : 'en_US';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isListening
              ? const Color(0xFF9065B0)
              : AppColors.outlineVariant,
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
                  color: const Color(0xFFF4F0F7),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Center(
                  child: Icon(
                    Icons.mic_rounded,
                    size: 16,
                    color: Color(0xFF9065B0),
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
                          color: AppColors.textTertiary,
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
                ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isListening
                      ? const Color(0xFFD44C47)
                      : const Color(0xFFF4F0F7),
                  border: Border.all(
                    color: isListening
                        ? const Color(0xFFD44C47)
                        : const Color(0xFF9065B0).withValues(alpha: 0.25),
                    width: 1.0,
                  ),
                  boxShadow: isListening
                      ? [
                          BoxShadow(
                            color: const Color(0xFFD44C47).withValues(alpha: 0.25),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  isListening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: isListening ? Colors.white : const Color(0xFF9065B0),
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
              color: isListening
                  ? const Color(0xFFD44C47)
                  : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),

          // Поле ввода/распознавания текста речи в стиле Notion
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: TextField(
              controller: controller.voiceTextController,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              maxLines: 2,
              style: AppTextStyles.bodyPrimary.copyWith(fontSize: 13),
              decoration: InputDecoration(
                hintText: context.l10n.voiceInputExample,
                hintStyle: AppTextStyles.bodySecondary.copyWith(
                  color: AppColors.textTertiary,
                  fontSize: 13,
                ),
                filled: false,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              onChanged: controller.handleVoiceInput,
            ),
          ),
          const SizedBox(height: 8),

          // 1. Мультитоварный блок распознанных товаров
          if (controller.voiceTextController.text.isNotEmpty &&
              controller.parsedVoiceItems.length > 1) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF3EC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF448361).withValues(alpha: 0.25),
                  width: 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.checklist_rounded,
                        size: 16,
                        color: Color(0xFF448361),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        context.l10n.itemsFoundCount(controller.parsedVoiceItems.length),
                        style: AppTextStyles.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF448361),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        context.l10n.allWillBeAdded,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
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
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: iconInfo.backgroundColor,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: FaIcon(
                                      iconInfo.icon,
                                      size: 13,
                                      color: iconInfo.color,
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
                                          '${item.quantity} ${item.unit ?? context.l10n.qtySuffix} • ${item.store.label}${item.estimatedPrice != null ? " • ${formatCurrencySmart(item.estimatedPrice!, currency: currency)}" : ""}',
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                            color: AppColors.textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: AppColors.textTertiary,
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
  }
}
