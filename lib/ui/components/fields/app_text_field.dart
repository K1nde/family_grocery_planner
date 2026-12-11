import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_control_states.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

/// Вариант оформления поля ввода в стиле Notion.
enum AppTextFieldVariant {
  /// Чистое поле с тонким подчёркиванием (формы входа, создания семьи).
  underline,

  /// Заголовочное поле без рамки в покое и с тонким подчёркиванием при
  /// наведении, фокусе или ошибке (формы списков, товаров, магазинов, тегов).
  title,
}

/// Единый компонент текстового поля приложения с согласованными состояниями
/// `normal`, `hovered`, `focused`, `disabled` и `error`.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.initialValue,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.variant = AppTextFieldVariant.underline,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    this.maxLength,
    this.minLines,
    this.maxLines = 1,
    this.showCounter = false,
    this.style,
    this.hintStyle,
    this.validator,
    this.autovalidateMode,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTapOutside,
    @visibleForTesting this.previewState,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initialValue;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final AppTextFieldVariant variant;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final int? minLines;
  final int? maxLines;
  final bool showCounter;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode? autovalidateMode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TapRegionCallback? onTapOutside;

  /// Позволяет зафиксировать визуальное состояние в тестах и golden-матрицах.
  @visibleForTesting
  final AppControlState? previewState;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _isHovered = false;

  bool get _effectiveEnabled =>
      widget.enabled && widget.previewState != AppControlState.disabled;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final effectiveEnabled = _effectiveEnabled;
    final preview = widget.previewState;
    final isTitle = widget.variant == AppTextFieldVariant.title;

    final baseTextStyle = widget.style ??
        (isTitle
            ? AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                height: 1.25,
                color: colors.textPrimary,
              )
            : AppTextStyles.authFieldText.copyWith(color: colors.textPrimary));

    final effectiveTextStyle = effectiveEnabled
        ? baseTextStyle
        : baseTextStyle.copyWith(color: colors.disabledText);

    final baseHintStyle = widget.hintStyle ??
        (isTitle
            ? AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: colors.textTertiary,
              )
            : AppTextStyles.authFieldHint.copyWith(
                color: colors.textTertiary,
                fontSize: 14,
              ));

    final effectiveHintStyle = effectiveEnabled
        ? baseHintStyle
        : baseHintStyle.copyWith(color: colors.disabledForeground);

    final effectiveHovered =
        effectiveEnabled && (_isHovered || preview == AppControlState.hovered);
    final hasForcedFocus = effectiveEnabled && preview == AppControlState.focused;
    final hasError =
        widget.errorText != null || preview == AppControlState.error;

    final InputBorder restBorder;
    final InputBorder enabledBorder;
    final InputBorder focusedBorder;
    final InputBorder disabledBorder;
    final InputBorder errorBorder;
    final InputBorder focusedErrorBorder;
    final EdgeInsetsGeometry contentPadding;

    if (isTitle) {
      restBorder = AppControlStates.resolveUnderlineBorder(
        color: Colors.transparent,
        width: 1.0,
      );
      enabledBorder = AppControlStates.resolveUnderlineBorder(
        color: hasForcedFocus
            ? (hasError ? colors.error : colors.outline)
            : (effectiveHovered ? colors.outlineVariant : Colors.transparent),
        width: hasForcedFocus ? (hasError ? 1.6 : 1.2) : 1.0,
      );
      focusedBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.outline,
        width: 1.2,
      );
      disabledBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.disabledBorder,
        width: 1.0,
      );
      errorBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.error,
        width: hasForcedFocus ? 1.6 : 1.2,
      );
      focusedErrorBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.error,
        width: 1.6,
      );
      contentPadding = const EdgeInsets.symmetric(vertical: 4, horizontal: 0);
    } else {
      restBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.outlineVariant,
        width: 1.0,
      );
      enabledBorder = AppControlStates.resolveUnderlineBorder(
        color: hasForcedFocus
            ? (hasError ? colors.error : colors.textPrimary)
            : (effectiveHovered ? colors.outline : colors.outlineVariant),
        width: hasForcedFocus ? (hasError ? 1.6 : 1.4) : 1.0,
      );
      focusedBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.textPrimary,
        width: 1.4,
      );
      disabledBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.disabledBorder,
        width: 1.0,
      );
      errorBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.error,
        width: hasForcedFocus ? 1.6 : 1.2,
      );
      focusedErrorBorder = AppControlStates.resolveUnderlineBorder(
        color: colors.error,
        width: 1.6,
      );
      contentPadding = const EdgeInsets.symmetric(horizontal: 0, vertical: 10);
    }

    final iconColor = WidgetStateColor.resolveWith((states) {
      final resolved = <WidgetState>{...states};
      if (!effectiveEnabled) resolved.add(WidgetState.disabled);
      if (effectiveHovered) resolved.add(WidgetState.hovered);
      if (hasForcedFocus) resolved.add(WidgetState.focused);
      if (hasError) resolved.add(WidgetState.error);
      return AppControlStates.resolveInputIconColor(resolved, palette: colors);
    });

    return MouseRegion(
      onEnter: (_) {
        if (!_isHovered) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (_isHovered) setState(() => _isHovered = false);
      },
      child: TextFormField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        initialValue: widget.initialValue,
        enabled: effectiveEnabled,
        readOnly: widget.readOnly,
        obscureText: widget.obscureText,
        autofocus: widget.autofocus,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        autofillHints: widget.autofillHints,
        inputFormatters: widget.inputFormatters,
        maxLength: widget.maxLength,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        style: effectiveTextStyle,
        buildCounter: widget.showCounter
            ? null
            : (_, {required currentLength, required isFocused, maxLength}) =>
                null,
        onTapOutside: widget.onTapOutside ??
            (_) => FocusManager.instance.primaryFocus?.unfocus(),
        validator: widget.validator,
        autovalidateMode: widget.autovalidateMode,
        onChanged: widget.onChanged,
        onFieldSubmitted: widget.onFieldSubmitted,
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: effectiveHintStyle,
          helperText: widget.helperText,
          helperStyle: AppTextStyles.bodySecondary.copyWith(
            color: colors.textSecondary,
            fontSize: 12,
            height: 1.3,
          ),
          errorText: widget.errorText,
          errorStyle: AppTextStyles.bodySecondary.copyWith(
            color: colors.error,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            height: 1.3,
          ),
          errorMaxLines: 2,
          prefixIcon: widget.prefixIcon != null
              ? Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(widget.prefixIcon, size: 17),
                )
              : null,
          prefixIconConstraints: widget.prefixIcon != null
              ? const BoxConstraints(minWidth: 26, minHeight: 20)
              : null,
          prefixIconColor: iconColor,
          suffixIcon: widget.suffixIcon,
          suffixIconConstraints: widget.suffixIcon != null
              ? const BoxConstraints(minWidth: 36, minHeight: 36)
              : null,
          suffixIconColor: iconColor,
          filled: false,
          fillColor: Colors.transparent,
          isDense: true,
          contentPadding: contentPadding,
          border: restBorder,
          enabledBorder: enabledBorder,
          focusedBorder: focusedBorder,
          disabledBorder: disabledBorder,
          errorBorder: errorBorder,
          focusedErrorBorder: focusedErrorBorder,
        ),
      ),
    );
  }
}
