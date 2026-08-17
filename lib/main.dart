import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart'; // или как у вас называется корневой виджет
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    const ProviderScope(   // <-- ОБЯЗАТЕЛЬНО обёртываем всё приложение
      child: FamilyGroceryPlannerApp(),
    ),
  );
}