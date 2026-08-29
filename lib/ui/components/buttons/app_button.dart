import 'package:flutter/material.dart';

import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import 'springy_button.dart';

enum AppButtonVariant {
  primary,
  secondary,
  text,
  destructive,
}

enum AppButtonSize {
  small,
  medium,
  large,
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.icon,
    this.isLoading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveOnPressed = isLoading ? null : onPressed;

    final child = isLoading
        ? _buildLoadingLabel(theme)
        : _buildLabel();

    final style = _getStyle(context);

    Widget button;

    if (variant == AppButtonVariant.text) {
      button = TextButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: child,
      );
    } else {
      button = FilledButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: child,
      );
    }

    if (effectiveOnPressed != null) {
      button = SpringyButton(
        onTap: effectiveOnPressed,
        child: button,
      );
    }

    if (expand) {
      return SizedBox(
        width: double.infinity,
        child: button,
      );
    }

    return button;
  }

  Widget _buildLabel() {
    if (icon == null) {
      return Text(label);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(label)),
      ],
    );
  }

  Widget _buildLoadingLabel(ThemeData theme) {
    final spinnerColor = switch (variant) {
      AppButtonVariant.primary => theme.colorScheme.onPrimary,
      AppButtonVariant.secondary => theme.colorScheme.onSecondaryContainer,
      AppButtonVariant.destructive => theme.colorScheme.onError,
      AppButtonVariant.text => theme.colorScheme.primary,
    };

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
        Flexible(child: Text(label)),
      ],
    );
  }

  ButtonStyle _getStyle(BuildContext context) {
    final theme = Theme.of(context);

    final shape = const RoundedRectangleBorder(
      borderRadius: AppRadius.largeBorder,
    );

    final minSize = switch (size) {
      AppButtonSize.small => const Size(48, 36),
      AppButtonSize.medium => const Size(56, 44),
      AppButtonSize.large => const Size(64, 52),
    };

    final padding = switch (size) {
      AppButtonSize.small => const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      AppButtonSize.medium => const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      AppButtonSize.large => const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
    };

    final textStyle = switch (size) {
      AppButtonSize.small => theme.textTheme.labelMedium,
      AppButtonSize.medium => theme.textTheme.labelLarge,
      AppButtonSize.large => theme.textTheme.labelLarge,
    };

    switch (variant) {
      case AppButtonVariant.primary:
        return FilledButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          minimumSize: minSize,
          padding: padding,
          textStyle: textStyle,
          shape: shape,
        );

      case AppButtonVariant.secondary:
        return FilledButton.styleFrom(
          backgroundColor: theme.colorScheme.secondaryContainer,
          foregroundColor: theme.colorScheme.onSecondaryContainer,
          minimumSize: minSize,
          padding: padding,
          textStyle: textStyle,
          shape: shape,
        );

      case AppButtonVariant.destructive:
        return FilledButton.styleFrom(
          backgroundColor: theme.colorScheme.error,
          foregroundColor: theme.colorScheme.onError,
          minimumSize: minSize,
          padding: padding,
          textStyle: textStyle,
          shape: shape,
        );

      case AppButtonVariant.text:
        return TextButton.styleFrom(
          foregroundColor: theme.colorScheme.primary,
          minimumSize: minSize,
          padding: padding,
          textStyle: textStyle,
          shape: shape,
        );
    }
  }
}