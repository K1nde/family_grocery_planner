import 'package:flutter/material.dart';

class AppAvatars {
  static const List<IconData> presets = [
    Icons.face_rounded,
    Icons.face_3_rounded,
    Icons.face_4_rounded,
    Icons.face_5_rounded,
    Icons.face_6_rounded,
    Icons.sentiment_very_satisfied_rounded,
    Icons.pets_rounded,
    Icons.auto_awesome_rounded,
  ];

  /// Акцентные цвета иконок аватарок в каноничной приглушённой палитре Notion.
  static const List<Color> presetColors = [
    Color(0xFF448361), // 0: Notion Green (Шалфейный)
    Color(0xFFC14C8A), // 1: Notion Pink (Пыльно-розовый)
    Color(0xFF337EA9), // 2: Notion Blue (Пыльно-синий)
    Color(0xFFCB912F), // 3: Notion Yellow (Тёплая охра)
    Color(0xFF9065B0), // 4: Notion Purple (Приглушённая лаванда)
    Color(0xFFD9730D), // 5: Notion Orange (Терракотово-рыжий)
    Color(0xFF9F6B53), // 6: Notion Brown (Кофейно-древесный)
    Color(0xFFD44C47), // 7: Notion Red (Кораллово-кирпичный)
  ];

  /// Мягкие бумажно-пастельные подложки аватарок в каноничной палитре Notion.
  static const List<Color> presetBackgrounds = [
    Color(0xFFEDF3EC), // 0: Notion Green BG
    Color(0xFFF9F0F5), // 1: Notion Pink BG
    Color(0xFFE7F3F8), // 2: Notion Blue BG
    Color(0xFFFBF3DB), // 3: Notion Yellow BG
    Color(0xFFF4F0F7), // 4: Notion Purple BG
    Color(0xFFFAEBDD), // 5: Notion Orange BG
    Color(0xFFF4EEEE), // 6: Notion Brown BG
    Color(0xFFFDEBEC), // 7: Notion Red BG
  ];

  static int _normalizeIndex(int? index) {
    if (index == null || index < 0 || index >= presets.length) {
      return 0;
    }
    return index;
  }

  static IconData getAvatarIcon(int? index) {
    return presets[_normalizeIndex(index)];
  }

  static Color getAvatarColor(int? index) {
    return presetColors[_normalizeIndex(index)];
  }

  static Color getAvatarBackgroundColor(int? index) {
    return presetBackgrounds[_normalizeIndex(index)];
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
