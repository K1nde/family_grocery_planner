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

  static IconData getAvatarIcon(int? index) {
    if (index == null || index < 0 || index >= presets.length) {
      return Icons.face_rounded;
    }
    return presets[index];
  }
}
