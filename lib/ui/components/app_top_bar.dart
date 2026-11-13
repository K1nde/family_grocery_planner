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

  /// Нижняя граница текста и иконок строки состояния ОС (часы, Wi-Fi, батарея на iOS ~39pt).
  static const double osStatusBarBottomEdge = 39.0;

  /// Базовая высота тулбара при стандартном статус-баре.
  static const double baseToolbarHeight = 40.0;

  /// Адаптивная высота тулбара, при которой заголовок центрируется ровно между
  /// нижней границей строки состояния ОС и нижней разделительной линией шапки.
  static double toolbarHeightFor(BuildContext context) {
    final rawTop = MediaQuery.paddingOf(context).top;
    if (rawTop > osStatusBarBottomEdge) {
      return 52.0;
    }
    return baseToolbarHeight;
  }

  /// Оборачивает [SliverAppBar] в адаптированный [MediaQuery], чтобы верхняя граница
  /// тулбара начиналась сразу от нижней границы строки состояния ОС (`39.0 pt`),
  /// а заголовок располагался строго по центру между статус-баром и нижней линией.
  static Widget wrapSliver(BuildContext context, Widget sliverAppBar) {
    final mediaQuery = MediaQuery.of(context);
    final rawTop = mediaQuery.padding.top;
    if (rawTop <= osStatusBarBottomEdge) {
      return sliverAppBar;
    }
    return MediaQuery(
      data: mediaQuery.copyWith(
        padding: mediaQuery.padding.copyWith(top: osStatusBarBottomEdge),
      ),
      child: sliverAppBar,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(32.0 + (showDivider ? 1.0 : 0.0));

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final rawTop = mediaQuery.padding.top;
    final hasTallStatusBar = rawTop > osStatusBarBottomEdge;
    final effectiveTop = hasTallStatusBar ? osStatusBarBottomEdge : rawTop;
    final effectiveToolbarHeight =
        hasTallStatusBar ? (32.0 + rawTop - osStatusBarBottomEdge) : 32.0;

    Widget? leadingWidget = leading;
    if (leadingWidget == null && showBackButton) {
      leadingWidget = IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 18,
          color: AppColors.textPrimary,
        ),
        splashRadius: 20,
        onPressed: onBack ??
            () {
              if (context.canPop()) {
                context.pop();
              }
            },
      );
    }

    final appBar = AppBar(
      toolbarHeight: effectiveToolbarHeight,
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

    if (!hasTallStatusBar) {
      return appBar;
    }

    return MediaQuery(
      data: mediaQuery.copyWith(
        padding: mediaQuery.padding.copyWith(top: effectiveTop),
      ),
      child: appBar,
    );
  }
}
