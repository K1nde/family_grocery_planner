import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_scroll_physics.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';

/// Модальный экран установки и редактирования месячного бюджета семьи в стиле Notion (Modal Page Sheet).
/// Выезжает снизу с карточкой свойств и фиксированной нижней кнопкой сохранения,
/// полностью повторяя паттерн экранов редактирования товара, списка, магазина и тега.
class NotionEditBudgetDialog extends StatefulWidget {
  const NotionEditBudgetDialog({
    super.key,
    this.initialBudget,
    required this.onSave,
  });

  final double? initialBudget;
  final ValueChanged<double?> onSave;

  static Future<void> show({
    required BuildContext context,
    required double? initialBudget,
    required ValueChanged<double?> onSave,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => NotionEditBudgetDialog(
          initialBudget: initialBudget,
          onSave: onSave,
        ),
      ),
    );
  }

  @override
  State<NotionEditBudgetDialog> createState() => _NotionEditBudgetDialogState();
}

class _NotionEditBudgetDialogState extends State<NotionEditBudgetDialog> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBudget;
    _controller = TextEditingController(
      text: initial != null && initial > 0 ? initial.toStringAsFixed(0) : '',
    );
    _focusNode = FocusNode();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleSave() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      widget.onSave(null);
    } else {
      final value = double.tryParse(text.replaceAll(',', '.'));
      if (value != null && value > 0) {
        widget.onSave(value);
      } else {
        widget.onSave(null);
      }
    }
    unawaited(HapticFeedback.selectionClick());
    Navigator.of(context).pop();
  }

  void _handleReset() {
    unawaited(HapticFeedback.selectionClick());
    widget.onSave(null);
    Navigator.of(context).pop();
  }

  Widget _buildPropertyRow({
    required IconData icon,
    required String label,
    required Widget child,
    double minHeight = 46,
  }) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 125,
            child: Row(
              children: [
                Icon(icon, size: 16, color: AppColors.textTertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.15,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = AppCurrencyScope.of(context);
    final presetBudgets = currency.budgetPresets;
    final currentValue = double.tryParse(
      _controller.text.trim().replaceAll(',', '.'),
    );
    final hasKeyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final affixStyle = AppTextStyles.bodyPrimary.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
    );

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
          tooltip: context.l10n.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Text(
          context.l10n.statsBudgetDialogTitle,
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
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: hasKeyboard
                      ? const SnappyBouncingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Notion Property Card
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
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Свойство 1: Сумма бюджета
                            _buildPropertyRow(
                              icon: Icons.account_balance_wallet_outlined,
                              label: context.l10n.priceLabel,
                              child: TextField(
                                controller: _controller,
                                focusNode: _focusNode,
                                onTapOutside: (_) =>
                                    FocusManager.instance.primaryFocus?.unfocus(),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d+[\.,]?\d{0,2}'),
                                ),
                              ],
                              style: AppTextStyles.bodyPrimary.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                prefixText: currency.inputPrefixText,
                                prefixStyle: affixStyle,
                                suffixText: currency.inputSuffixText,
                                suffixStyle: affixStyle,
                                hintText: presetBudgets[1].toString(),
                                hintStyle: AppTextStyles.bodySecondary.copyWith(
                                  fontSize: 15,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              onChanged: (_) => setState(() {}),
                              onSubmitted: (_) => _handleSave(),
                            ),
                          ),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.outlineVariant,
                          ),

                          // Свойство 2: Быстрые пресеты суммы
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: presetBudgets.map((preset) {
                                final isSelected =
                                    currentValue != null &&
                                    currentValue.round() == preset;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () {
                                    setState(() {
                                      _controller.text = preset.toString();
                                      _controller.selection =
                                          TextSelection.collapsed(
                                        offset: _controller.text.length,
                                      );
                                    });
                                    unawaited(HapticFeedback.selectionClick());
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.primaryAccent
                                              .withValues(alpha: 0.14)
                                          : AppColors.surfaceVariant
                                              .withValues(alpha: 0.4),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: isSelected
                                            ? AppColors.primaryAccent
                                            : AppColors.outlineVariant,
                                        width: isSelected ? 1.2 : 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      formatCurrencySmart(
                                        preset.toDouble(),
                                        currency: currency,
                                      ),
                                      style:
                                          AppTextStyles.bodySecondary.copyWith(
                                        fontSize: 12.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? AppColors.primaryAccent
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Опция сброса установленного бюджета
                    if (widget.initialBudget != null &&
                        widget.initialBudget! > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _handleReset,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 17,
                                  color: AppColors.error,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  context.l10n.statsBudgetDialogRemove,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

            // Фиксированная нижняя контрастная кнопка сохранения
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
                onTap: _handleSave,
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
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.l10n.statsBudgetDialogSave,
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
