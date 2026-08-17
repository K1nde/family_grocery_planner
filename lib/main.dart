import 'package:flutter/material.dart';

import 'ui/screens/auth/auth_screen.dart';
import 'ui/screens/family_setup/family_setup_screen.dart';
import 'ui/theme/app_theme.dart';
import 'ui/screens/settings/settings_screen.dart';

void main() {
  runApp(const FamilyShoppingPlannerApp());
}

class FamilyShoppingPlannerApp extends StatelessWidget {
  const FamilyShoppingPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Family Shopping Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const SettingsScreen(),
    );
  }
}