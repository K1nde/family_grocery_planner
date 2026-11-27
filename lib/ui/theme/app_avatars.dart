import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppAvatars {
  /// Пути к 16 портретным аватарам в стиле Notion Faces (прозрачный ink-слой).
  static const List<String> presetAssets = [
    'lib/assets/images/avatar_00.png',
    'lib/assets/images/avatar_01.png',
    'lib/assets/images/avatar_02.png',
    'lib/assets/images/avatar_03.png',
    'lib/assets/images/avatar_04.png',
    'lib/assets/images/avatar_05.png',
    'lib/assets/images/avatar_06.png',
    'lib/assets/images/avatar_07.png',
    'lib/assets/images/avatar_08.png',
    'lib/assets/images/avatar_09.png',
    'lib/assets/images/avatar_10.png',
    'lib/assets/images/avatar_11.png',
    'lib/assets/images/avatar_12.png',
    'lib/assets/images/avatar_13.png',
    'lib/assets/images/avatar_14.png',
    'lib/assets/images/avatar_15.png',
  ];

  /// Резервные человеческие Material-иконки (fallback и совместимость).
  static const List<IconData> presets = [
    Icons.face_rounded,
    Icons.face_3_rounded,
    Icons.face_6_rounded,
    Icons.child_care_rounded,
    Icons.face_2_rounded,
    Icons.face_4_rounded,
    Icons.woman_rounded,
    Icons.girl_rounded,
    Icons.face_5_rounded,
    Icons.man_rounded,
    Icons.boy_rounded,
    Icons.support_agent_rounded,
    Icons.elderly_woman_rounded,
    Icons.elderly_rounded,
    Icons.sentiment_very_satisfied_rounded,
    Icons.person_rounded,
  ];

  /// Акцентные цвета рамок/иконок аватарок в каноничной приглушённой палитре Notion.
  static const List<Color> presetColors = [
    Color(0xFF448361), // 0: Notion Green
    Color(0xFFC14C8A), // 1: Notion Pink
    Color(0xFF337EA9), // 2: Notion Blue
    Color(0xFFCB912F), // 3: Notion Yellow
    Color(0xFF9E475B), // 4: Dusty Berry
    Color(0xFF9065B0), // 5: Notion Purple
    Color(0xFF2F8583), // 6: Muted Teal
    Color(0xFFD9730D), // 7: Notion Orange
    Color(0xFF9F6B53), // 8: Notion Brown
    Color(0xFF5468A8), // 9: Muted Indigo
    Color(0xFF7A8B3C), // 10: Olive Moss
    Color(0xFF37352F), // 11: Notion Ink
    Color(0xFFD44C47), // 12: Notion Red
    Color(0xFF787774), // 13: Warm Grey
    Color(0xFF337EA9), // 14: Notion Blue
    Color(0xFFCB912F), // 15: Notion Yellow
  ];

  /// Мягкие бумажно-пастельные подложки аватарок в каноничной палитре Notion.
  static const List<Color> presetBackgrounds = [
    Color(0xFFEDF3EC), // 0: Notion Green BG
    Color(0xFFF9F0F5), // 1: Notion Pink BG
    Color(0xFFE7F3F8), // 2: Notion Blue BG
    Color(0xFFFBF3DB), // 3: Notion Yellow BG
    Color(0xFFF8EEF0), // 4: Dusty Berry BG
    Color(0xFFF4F0F7), // 5: Notion Purple BG
    Color(0xFFE9F4F3), // 6: Muted Teal BG
    Color(0xFFFAEBDD), // 7: Notion Orange BG
    Color(0xFFF4EEEE), // 8: Notion Brown BG
    Color(0xFFEEF0F8), // 9: Muted Indigo BG
    Color(0xFFF2F4E8), // 10: Olive Moss BG
    Color(0xFFEFEFED), // 11: Notion Ink BG
    Color(0xFFFDEBEC), // 12: Notion Red BG
    Color(0xFFF1F1EF), // 13: Warm Grey BG
    Color(0xFFE7F3F8), // 14: Notion Blue BG
    Color(0xFFFBF3DB), // 15: Notion Yellow BG
  ];

  static int normalizeIndex(int? index) {
    if (index == null || index < 0 || index >= presetAssets.length) {
      return 0;
    }
    return index;
  }

  static String getAvatarAsset(int? index) {
    return presetAssets[normalizeIndex(index)];
  }

  static IconData getAvatarIcon(int? index) {
    return presets[normalizeIndex(index)];
  }

  static Color getAvatarColor(int? index) {
    return presetColors[normalizeIndex(index)];
  }

  static Color getAvatarBackgroundColor(int? index) {
    return presetBackgrounds[normalizeIndex(index)];
  }

  static int indexOfIcon(IconData? icon) {
    if (icon == null) return 0;
    final idx = presets.indexOf(icon);
    return idx >= 0 ? idx : 0;
  }

  static Color getColorForIcon(IconData? icon) {
    return getAvatarColor(indexOfIcon(icon));
  }

  static Color getBackgroundColorForIcon(IconData? icon) {
    return getAvatarBackgroundColor(indexOfIcon(icon));
  }
}

/// Единый виджет портретного аватара пользователя в стиле Notion Faces.
class AppAvatarGlyph extends StatelessWidget {
  const AppAvatarGlyph({
    super.key,
    required this.avatarIndex,
    required this.size,
    this.color,
  });

  final int? avatarIndex;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final normalized = AppAvatars.normalizeIndex(avatarIndex);
    final inkColor = color ?? AppColors.textPrimary;
    final cachePx = size.isFinite && size > 0 ? (size * 3).round() : null;

    return Image.asset(
      AppAvatars.getAvatarAsset(normalized),
      width: size,
      height: size,
      cacheWidth: cachePx,
      cacheHeight: cachePx,
      fit: BoxFit.contain,
      color: inkColor,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => Icon(
        AppAvatars.getAvatarIcon(normalized),
        size: size * 0.72,
        color: color ?? AppAvatars.getAvatarColor(normalized),
      ),
    );
  }
}
