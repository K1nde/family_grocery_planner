import 'package:flutter/material.dart';

class FamilyGroceryPlannerApp extends StatelessWidget {
  const FamilyGroceryPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Family Grocery Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2E7D32),
      ),
      home: const Scaffold(
        body: Center(
          child: Text(
            'Family Grocery Planner setup OK',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}