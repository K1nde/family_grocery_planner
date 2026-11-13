import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Пути к ассетам иллюстраций маскота Сэма в стиле Notion.
abstract class MascotAssets {
  MascotAssets._();

  /// Сэм приветливо машет рукой и встречает пользователя (экран авторизации/входа).
  static const String welcome = 'lib/assets/images/sam_welcome.png';

  /// Сэм заглядывает в пустой пакет (список покупок пуст).
  static const String emptyBag = 'lib/assets/images/sam_empty_bag.png';

  /// Сэм радостно шагает с полным пакетом продуктов (все товары внутри списка куплены).
  static const String allDone = 'lib/assets/images/sam_all_done.png';

  /// Сэм с кружкой и чек-листом, где отмечены все списки (все списки покупок завершены).
  static const String allListsDone = 'lib/assets/images/sam_all_lists_done.png';

  /// Сэм с планшетом и карандашом (нет созданных списков покупок).
  static const String emptyLists = 'lib/assets/images/sam_empty_lists.png';

  /// Сэм изучает пустой чек или график (нет данных в статистике).
  static const String emptyStats = 'lib/assets/images/sam_empty_stats.png';

  /// Сэм с пустой биркой или вывеской (нет кастомных магазинов или тегов).
  static const String emptyTagsStores = 'lib/assets/images/sam_empty_tags_stores.png';
}

/// Виджет отображения иллюстраций маскота с автоматической поддержкой светлой и тёмной темы.
class MascotIllustration extends StatelessWidget {
  const MascotIllustration({
    super.key,
    required this.assetPath,
    this.fallbackIcon,
    this.height = 220,
    this.width = 220,
    this.adaptiveTheme = true,
  });

  final String assetPath;
  final IconData? fallbackIcon;
  final double height;
  final double width;
  final bool adaptiveTheme;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inkColor = isDark ? const Color(0xFFE8EAE8) : AppColors.textPrimary;

    final image = Image.asset(
      assetPath,
      height: height,
      width: width,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        if (fallbackIcon != null) {
          return Icon(
            fallbackIcon,
            size: height * 0.45,
            color: inkColor,
          );
        }
        return const SizedBox.shrink();
      },
    );

    if (!adaptiveTheme) {
      return image;
    }

    return ColorFiltered(
      colorFilter: ColorFilter.mode(inkColor, BlendMode.srcIn),
      child: image,
    );
  }
}
