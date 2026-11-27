import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    this.showDivider = false,
  });

  final String? title;
  final Widget? titleWidget;
  final VoidCallback? onBack;
  final bool showBackButton;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showDivider;

  /// Базовая высота тулбара при стандартном статус-баре (>= 44pt для комфортной зоны нажатия).
  static const double baseToolbarHeight = 44.0;

  /// Возвращает стандартную высоту тулбара без искусственного обрезания SafeArea.
  static double toolbarHeightFor(BuildContext context) => baseToolbarHeight;

  /// Оставлено для обратной совместимости; возвращает [sliverAppBar] как есть,
  /// позволяя системе корректно учитывать реальный верхний отступ SafeArea.
  static Widget wrapSliver(BuildContext context, Widget sliverAppBar) {
    return sliverAppBar;
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(baseToolbarHeight + (showDivider ? 1.0 : 0.0));

  @override
  Widget build(BuildContext context) {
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

    return AppBar(
      toolbarHeight: baseToolbarHeight,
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

/// Минималистичная editorial-шапка экрана в стиле Notion:
/// выровненный по левому краю крупный заголовок, уважение системной `SafeArea`
/// и тонкая нижняя граница 1px, появляющаяся только при прокрутке контента.
class NotionSliverHeader extends StatelessWidget {
  const NotionSliverHeader({
    super.key,
    required this.title,
    this.showBackButton = false,
    this.onBack,
  });

  final String title;
  final bool showBackButton;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      pinned: false,
      floating: false,
      snap: false,
      automaticallyImplyLeading: false,
      toolbarHeight: 54.0,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: showBackButton ? 4.0 : 20.0,
      leadingWidth: showBackButton ? 44.0 : null,
      leading: showBackButton
          ? IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: AppColors.textPrimary,
              ),
              splashColor: Colors.transparent,
              highlightColor: AppColors.textSecondary.withValues(alpha: 0.08),
              onPressed: onBack ??
                  () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  },
            )
          : null,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.headlineSmall.copyWith(
          fontSize: 23.0,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          height: 1.2,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Тонкая разделительная линия 1px для [SliverAppBar], которая плавно
/// проявляется только тогда, когда контент заходит под шапку при прокрутке.
class NotionSliverScrollUnderDivider extends StatelessWidget
    implements PreferredSizeWidget {
  const NotionSliverScrollUnderDivider({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(1.0);

  @override
  Widget build(BuildContext context) {
    final settings =
        context.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    final isScrolledUnder = settings?.isScrolledUnder ?? false;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      opacity: isScrolledUnder ? 1.0 : 0.0,
      child: Container(
        height: 1.0,
        color: AppColors.outlineVariant,
      ),
    );
  }
}

/// Мягкое верхнее замутнение у верхнего края экрана (под статус-баром)
/// и фиксация тёмного стиля иконок статус-бара, чтобы градиент не отключался
/// при открытии поповеров и вложенных экранов.
class NotionTopEdgeFade extends StatelessWidget {
  const NotionTopEdgeFade({super.key});

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final fadeHeight = topPadding + 18.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: IgnorePointer(
        child: Container(
          height: fadeHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.background,
                AppColors.background.withValues(alpha: 0.92),
                AppColors.background.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}

/// Мягкое верхнее замутнение под фиксированной шапкой ([AppBar]) для
/// прокручиваемого контента на вложенных экранах настроек.
class NotionHeaderBottomFade extends StatelessWidget {
  const NotionHeaderBottomFade({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: 14.0,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.background,
              AppColors.background.withValues(alpha: 0.85),
              AppColors.background.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
      ),
    );
  }
}
