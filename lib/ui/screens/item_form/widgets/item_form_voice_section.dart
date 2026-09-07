import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radius.dart';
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
    final isListening = controller.isListening;
    final localeCode = Localizations.localeOf(context).languageCode == 'ru'
        ? 'ru_RU'
        : 'en_US';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.largeBorder,
        border: Border.all(
          color: isListening ? AppColors.primaryAccent : AppColors.divider,
          width: isListening ? 1.5 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.divider,
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.mic_rounded,
                  size: 16,
                  color: AppColors.primaryShadow,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.voiceInputTitle,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (controller.voiceTextController.text.isNotEmpty)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: controller.clearVoiceInput,
                  child: Text(
                    context.l10n.voiceClear,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Анимированная кнопка микрофона
          Center(
            child: SpringyButton(
              scaleDown: 0.90,
              onTap: () => controller.toggleVoiceListening(
                localeCode: localeCode,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      isListening ? AppColors.error : AppColors.primaryAccent,
                  boxShadow: [
                    BoxShadow(
                      color: (isListening
                              ? AppColors.error
                              : AppColors.primaryShadow)
                          .withValues(alpha: 0.35),
                      blurRadius: isListening ? 16 : 6,
                      spreadRadius: isListening ? 4 : 0,
                    ),
                  ],
                ),
                child: Icon(
                  isListening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 30,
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
              fontWeight: isListening ? FontWeight.w700 : FontWeight.w500,
              color: isListening ? AppColors.error : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // Поле ввода/распознавания текста речи
          TextField(
            controller: controller.voiceTextController,
            maxLines: 2,
            style: AppTextStyles.bodyPrimary,
            decoration: InputDecoration(
              hintText: context.l10n.voiceInputExample,
              hintStyle: AppTextStyles.bodySecondary.copyWith(
                color: AppColors.textTertiary,
              ),
              filled: true,
              fillColor: AppColors.segmentBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.mediumBorder,
                borderSide: BorderSide.none,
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
                color: AppColors.primaryAccent.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryAccent.withValues(alpha: 0.3),
                  width: 1.2,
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
                        color: AppColors.primaryShadow,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        context.l10n.itemsFoundCount(controller.parsedVoiceItems.length),
                        style: AppTextStyles.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryShadow,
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
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.parsedVoiceItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final item = controller.parsedVoiceItems[index];
                      final iconInfo = ProductIconResolver.resolve(item.name);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.divider),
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: AppTextStyles.bodyPrimary.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${item.quantity} ${item.unit ?? context.l10n.qtySuffix} • ${item.store.label}${item.estimatedPrice != null ? " • \$${item.estimatedPrice!.toStringAsFixed(2)}" : ""}',
                                    style: AppTextStyles.labelSmall.copyWith(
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
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () =>
                                  controller.removeParsedVoiceItem(index),
                            ),
                          ],
                        ),
                      );
                    },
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
