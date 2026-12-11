import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart'; // или как у вас называется корневой виджет
import 'core/errors/crash_reporter.dart';
import 'core/errors/global_error_handler.dart';
import 'core/firebase/app_check_initializer.dart';
import 'core/firebase/firestore_config.dart';
import 'core/notifications/push_notification_service.dart';
import 'core/providers/shared_preferences_provider.dart';
import 'firebase_options.dart';

Future<void> _initializeFirebase() async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await configureCrashlytics();
  installGlobalErrorHandlers(
    onReportFlutterError: createCrashlyticsFlutterErrorReporter(),
    onReportError: createCrashlyticsErrorReporter(),
  );
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  configureFirestore();
  await initializeAppCheck();
}

Future<SharedPreferences?> _loadInitialPreferences() async {
  try {
    return await SharedPreferences.getInstance();
  } catch (_) {
    return null;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installGlobalErrorHandlers();

  final (_, initialPrefs) = await (
    _initializeFirebase(),
    _loadInitialPreferences(),
  ).wait;

  runApp(
    ProviderScope(
      overrides: [
        if (initialPrefs != null)
          sharedPreferencesProvider.overrideWithValue(initialPrefs),
      ],
      child: const FamilyGroceryPlannerApp(),
    ),
  );
}