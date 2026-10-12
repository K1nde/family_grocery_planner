import 'package:flutter/material.dart';
import 'stores_settings_screen.dart';

export 'stores_settings_screen.dart';

/// Адаптер совместимости для экрана управления магазинами семьи.
class CustomStoresSettingsSheet extends StatelessWidget {
  const CustomStoresSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return StoresSettingsScreen.show(context);
  }

  @override
  Widget build(BuildContext context) => const StoresSettingsScreen();
}
