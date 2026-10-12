import 'package:flutter/material.dart';
import 'tags_settings_screen.dart';

export 'tags_settings_screen.dart';

/// Адаптер совместимости для экрана управления тегами.
class CustomTagsSettingsSheet extends StatelessWidget {
  const CustomTagsSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return TagsSettingsScreen.show(context);
  }

  @override
  Widget build(BuildContext context) => const TagsSettingsScreen();
}
