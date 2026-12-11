import 'package:flutter/material.dart';

import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import 'springy_button.dart';

enum AppButtonVariant {
  primary,
  obsidian,
  secondary,
  text,
  destructive,
}

enum AppButtonSize {
  small,
  medium,
  large,
}

class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.icon,
    this.isLoading = false,
    this.hasError = false,
    this.expand = false,
    this.statesController,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool isLoading;
  final bool hasError;
  final bool expand;
  final WidgetStatesController? statesController;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  WidgetStatesController? _internalStatesController;

  WidgetStatesController get _effectiveStatesController =>
      widget.statesController ??
      (_internalStatesController ??= WidgetStatesController());

  VoidCallback? get _effectiveOnPressed =>
      widget.isLoading ? null : widget.onPressed;

  bool get _hasActiveError =>
      widget.hasError && !widget.isLoading && widget.onPressed != null;

  @override
  void initState() {
    super.initState();
    _syncControllerStates();
  }

  @override
  void didUpdateWidget(covariant AppButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.statesController != widget.statesController &&
        widget.statesController != null) {
      _internalStatesController?.dispose();
      _internalStatesController = null;
    }
    _syncControllerStates();
  }

  @override
  void dispose() {
    _internalStatesController?.dispose();
    super.dispose();
  }

  void _syncControllerStates() {
    final controller = _effectiveStatesController;
    final isDisabled = !widget.isLoading && widget.onPressed == null;
    controller.update(WidgetState.error, _hasActiveError);
    controller.update(WidgetState.disabled, isDisabled);
    if (_effectiveOnPressed == null) {
      controller.update(WidgetState.hovered, false);
      controller.update(WidgetState.focused, false);
      controller.update(WidgetState.pressed, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppThemeColors.of(context);
    final effectiveOnPressed = _effectiveOnPressed;
    final statesController = _effectiveStatesController;

    final child = ExcludeSemantics(
      child: widget.isLoading
          ? _buildLoadingLabel(theme, colors)
          : _buildLabel(),
    );

    final style = _getStyle(context, colors);

    Widget button;
    if (widget.variant == AppButtonVariant.text) {
      button = TextButton(
        onPressed: effectiveOnPressed,
        statesController: statesController,
        style: style,
        child: child,
      );
    } else {
      button = FilledButton(
        onPressed: effectiveOnPressed,
        statesController: statesController,
        style: style,
        child: child,
      );
    }

    if (effectiveOnPressed != null) {
      button = SpringyButton(
        semanticLabel: widget.label,
        onTap: effectiveOnPressed,
        onPressedChanged: (pressed) =>
            statesController.update(WidgetState.pressed, pressed),
        onHoverChanged: (hovered) =>
            statesController.update(WidgetState.hovered, hovered),
        onFocusChange: (focused) =>
            statesController.update(WidgetState.focused, focused),
        child: ExcludeFocus(
          child: IgnorePointer(child: button),
        ),
      );
    } else {
      button = Semantics(
        button: true,
        enabled: false,
        label: widget.label,
        child: button,
      );
    }

    if (widget.expand) {
      return SizedBox(
        width: double.infinity,
        child: button,
      );
    }

    return button;
  }

  Widget _buildLabel() {
    if (widget.icon == null) {
      if (_hasActiveError) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 16),
            const SizedBox(width: AppSpacing.xs + 2),
            Flexible(child: Text(widget.label)),
          ],
        );
      }
      return Text(widget.label);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(widget.icon, size: 18),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(widget.label)),
      ],
    );
  }

  Widget _buildLoadingLabel(ThemeData theme, AppThemeColors colors) {
    final spinnerColor = _activeForegroundColor(theme, colors);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: spinnerColor,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(widget.label)),
      ],
    );
  }

  Color _activeBackgroundColor(ThemeData theme, AppThemeColors colors) {
    return switch (widget.variant) {
      AppButtonVariant.primary => theme.colorScheme.primary,
      AppButtonVariant.obsidian => colors.textPrimary,
      AppButtonVariant.secondary => theme.colorScheme.secondaryContainer,
      AppButtonVariant.destructive => theme.colorScheme.error,
      AppButtonVariant.text => Colors.transparent,
    };
  }

  Color _activeForegroundColor(ThemeData theme, AppThemeColors colors) {
    return switch (widget.variant) {
      AppButtonVariant.primary => theme.colorScheme.onPrimary,
      AppButtonVariant.obsidian => colors.surface,
      AppButtonVariant.secondary => theme.colorScheme.onSecondaryContainer,
      AppButtonVariant.destructive => theme.colorScheme.onError,
      AppButtonVariant.text =>
        colors.isDark ? colors.primaryAccent : theme.colorScheme.primary,
    };
  }

  Color _hoveredBackgroundColor(AppThemeColors colors) {
    return switch (widget.variant) {
      AppButtonVariant.primary => colors.primaryHovered,
      AppButtonVariant.obsidian => colors.obsidianHovered,
      AppButtonVariant.secondary => colors.secondaryHovered,
      AppButtonVariant.destructive => colors.destructiveHovered,
      AppButtonVariant.text => colors.textButtonHovered,
    };
  }

  Color _pressedBackgroundColor(AppThemeColors colors) {
    return switch (widget.variant) {
      AppButtonVariant.primary => colors.primaryPressed,
      AppButtonVariant.obsidian => colors.obsidianPressed,
      AppButtonVariant.secondary => colors.secondaryPressed,
      AppButtonVariant.destructive => colors.destructivePressed,
      AppButtonVariant.text => colors.textButtonPressed,
    };
  }

  ButtonStyle _getStyle(BuildContext context, AppThemeColors colors) {
    final theme = Theme.of(context);

    const shape = RoundedRectangleBorder(
      borderRadius: AppRadius.smallBorder,
    );

    final minSize = switch (widget.size) {
      AppButtonSize.small => const Size(48, 36),
      AppButtonSize.medium => const Size(56, 44),
      AppButtonSize.large => const Size(64, 46),
    };

    final padding = switch (widget.size) {
      AppButtonSize.small => const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      AppButtonSize.medium => const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      AppButtonSize.large => const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: AppSpacing.md,
        ),
    };

    final textStyle = switch (widget.size) {
      AppButtonSize.small => theme.textTheme.labelMedium,
      AppButtonSize.medium => theme.textTheme.labelLarge,
      AppButtonSize.large => theme.textTheme.labelLarge?.copyWith(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
    };

    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (widget.isLoading) {
          if (widget.variant == AppButtonVariant.text) {
            return Colors.transparent;
          }
          return _activeBackgroundColor(theme, colors).withValues(alpha: 0.88);
        }
        if (states.contains(WidgetState.disabled)) {
          return widget.variant == AppButtonVariant.text
              ? Colors.transparent
              : colors.disabledBackground;
        }
        if (widget.hasError || states.contains(WidgetState.error)) {
          final isPressed = states.contains(WidgetState.pressed);
          final isHovered = states.contains(WidgetState.hovered);
          if (widget.variant == AppButtonVariant.text) {
            if (isPressed) return colors.errorPressed;
            if (isHovered) return colors.errorHovered;
            return Colors.transparent;
          }
          if (isPressed) return colors.errorPressed;
          if (isHovered) return colors.errorHovered;
          return colors.errorContainer;
        }
        if (states.contains(WidgetState.pressed)) {
          return _pressedBackgroundColor(colors);
        }
        if (states.contains(WidgetState.hovered)) {
          return _hoveredBackgroundColor(colors);
        }
        return _activeBackgroundColor(theme, colors);
      }),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (widget.isLoading) {
          return _activeForegroundColor(theme, colors);
        }
        if (states.contains(WidgetState.disabled)) {
          return colors.disabledForeground;
        }
        if (widget.hasError || states.contains(WidgetState.error)) {
          return widget.variant == AppButtonVariant.text
              ? colors.error
              : colors.onErrorContainer;
        }
        return _activeForegroundColor(theme, colors);
      }),
      overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      elevation: const WidgetStatePropertyAll<double>(0),
      splashFactory: NoSplash.splashFactory,
      minimumSize: WidgetStatePropertyAll<Size>(minSize),
      padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(padding),
      textStyle: WidgetStatePropertyAll<TextStyle?>(textStyle),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(shape),
      side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
        if (widget.isLoading) {
          return BorderSide.none;
        }
        if (states.contains(WidgetState.disabled)) {
          return widget.variant == AppButtonVariant.text
              ? BorderSide.none
              : BorderSide(color: colors.disabledBorder, width: 1.0);
        }
        if (widget.hasError || states.contains(WidgetState.error)) {
          return BorderSide(
            color: colors.error,
            width: states.contains(WidgetState.focused) ? 1.5 : 1.0,
          );
        }
        if (states.contains(WidgetState.focused)) {
          return BorderSide(
            color: widget.variant == AppButtonVariant.obsidian
                ? colors.primary
                : colors.textPrimary,
            width: 1.5,
          );
        }
        return BorderSide.none;
      }),
    );
  }
}
