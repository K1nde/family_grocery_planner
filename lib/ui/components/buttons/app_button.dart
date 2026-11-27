import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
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
    controller.update(WidgetState.error, _hasActiveError);
    controller.update(
      WidgetState.disabled,
      !widget.isLoading && widget.onPressed == null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveOnPressed = _effectiveOnPressed;
    final statesController = _effectiveStatesController;

    final child = widget.isLoading
        ? _buildLoadingLabel(theme)
        : _buildLabel();

    final style = _getStyle(context);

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
      button = MouseRegion(
        onEnter: (_) => statesController.update(WidgetState.hovered, true),
        onExit: (_) => statesController.update(WidgetState.hovered, false),
        child: Focus(
          onFocusChange: (focused) =>
              statesController.update(WidgetState.focused, focused),
          child: SpringyButton(
            onTap: effectiveOnPressed,
            onPressedChanged: (pressed) =>
                statesController.update(WidgetState.pressed, pressed),
            child: IgnorePointer(child: button),
          ),
        ),
      );
    }

    button = Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      label: widget.label,
      child: button,
    );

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

  Widget _buildLoadingLabel(ThemeData theme) {
    final spinnerColor = _activeForegroundColor(theme);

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

  Color _activeBackgroundColor(ThemeData theme) {
    return switch (widget.variant) {
      AppButtonVariant.primary => theme.colorScheme.primary,
      AppButtonVariant.obsidian => AppColors.textPrimary,
      AppButtonVariant.secondary => theme.colorScheme.secondaryContainer,
      AppButtonVariant.destructive => theme.colorScheme.error,
      AppButtonVariant.text => Colors.transparent,
    };
  }

  Color _activeForegroundColor(ThemeData theme) {
    return switch (widget.variant) {
      AppButtonVariant.primary => theme.colorScheme.onPrimary,
      AppButtonVariant.obsidian => AppColors.surface,
      AppButtonVariant.secondary => theme.colorScheme.onSecondaryContainer,
      AppButtonVariant.destructive => theme.colorScheme.onError,
      AppButtonVariant.text => theme.colorScheme.primary,
    };
  }

  Color _hoveredBackgroundColor() {
    return switch (widget.variant) {
      AppButtonVariant.primary => AppColors.primaryHovered,
      AppButtonVariant.obsidian => AppColors.obsidianHovered,
      AppButtonVariant.secondary => AppColors.secondaryHovered,
      AppButtonVariant.destructive => AppColors.destructiveHovered,
      AppButtonVariant.text => AppColors.textButtonHovered,
    };
  }

  Color _pressedBackgroundColor() {
    return switch (widget.variant) {
      AppButtonVariant.primary => AppColors.primaryPressed,
      AppButtonVariant.obsidian => AppColors.obsidianPressed,
      AppButtonVariant.secondary => AppColors.secondaryPressed,
      AppButtonVariant.destructive => AppColors.destructivePressed,
      AppButtonVariant.text => AppColors.textButtonPressed,
    };
  }

  ButtonStyle _getStyle(BuildContext context) {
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
          return _activeBackgroundColor(theme).withValues(alpha: 0.88);
        }
        if (states.contains(WidgetState.disabled)) {
          return widget.variant == AppButtonVariant.text
              ? Colors.transparent
              : AppColors.disabledBackground;
        }
        if (widget.hasError || states.contains(WidgetState.error)) {
          final isPressed = states.contains(WidgetState.pressed);
          final isHovered = states.contains(WidgetState.hovered);
          if (widget.variant == AppButtonVariant.text) {
            if (isPressed) return AppColors.errorPressed;
            if (isHovered) return AppColors.errorHovered;
            return Colors.transparent;
          }
          if (isPressed) return AppColors.errorPressed;
          if (isHovered) return AppColors.errorHovered;
          return AppColors.errorContainer;
        }
        if (states.contains(WidgetState.pressed)) {
          return _pressedBackgroundColor();
        }
        if (states.contains(WidgetState.hovered)) {
          return _hoveredBackgroundColor();
        }
        return _activeBackgroundColor(theme);
      }),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (widget.isLoading) {
          return _activeForegroundColor(theme);
        }
        if (states.contains(WidgetState.disabled)) {
          return AppColors.disabledForeground;
        }
        if (widget.hasError || states.contains(WidgetState.error)) {
          return widget.variant == AppButtonVariant.text
              ? AppColors.error
              : AppColors.onErrorContainer;
        }
        return _activeForegroundColor(theme);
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
              : const BorderSide(color: AppColors.disabledBorder, width: 1.0);
        }
        if (widget.hasError || states.contains(WidgetState.error)) {
          return BorderSide(
            color: AppColors.error,
            width: states.contains(WidgetState.focused) ? 1.5 : 1.0,
          );
        }
        if (states.contains(WidgetState.focused)) {
          return BorderSide(
            color: widget.variant == AppButtonVariant.obsidian
                ? AppColors.primary
                : AppColors.textPrimary,
            width: 1.5,
          );
        }
        return BorderSide.none;
      }),
    );
  }
}
