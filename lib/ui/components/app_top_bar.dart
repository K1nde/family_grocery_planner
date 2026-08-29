import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    this.title,
    this.titleWidget,
    this.onBack,
    this.showBackButton = true,
    this.actions,
    this.leading,
    this.showDivider = true,
  });

  final String? title;
  final Widget? titleWidget;
  final VoidCallback? onBack;
  final bool showBackButton;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showDivider;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1.0);

  @override
  Widget build(BuildContext context) {
    Widget? leadingWidget = leading;
    if (leadingWidget == null && showBackButton) {
      leadingWidget = IconButton(
        icon: const Icon(
          Icons.chevron_left,
          size: 32,
          color: AppColors.textPrimary,
        ),
        splashRadius: 22,
        onPressed: onBack ??
            () {
              if (context.canPop()) {
                context.pop();
              }
            },
      );
    }

    return AppBar(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: leadingWidget,
      title: titleWidget ??
          (title != null
              ? Text(
                  title!,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                )
              : null),
      actions: actions,
      bottom: showDivider
          ? const PreferredSize(
              preferredSize: Size.fromHeight(1.0),
              child: Divider(
                height: 1.0,
                thickness: 1.0,
                color: AppColors.divider,
              ),
            )
          : null,
    );
  }
}
