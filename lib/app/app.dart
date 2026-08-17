import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/router/app_router.dart';
import '../ui/theme/app_theme.dart'; // адаптируйте под имя вашего файла темы

class FamilyGroceryPlannerApp extends ConsumerWidget {
  const FamilyGroceryPlannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Family Shopping Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,   // замените на ваш реальный геттер темы
      routerConfig: router,
    );
  }
}