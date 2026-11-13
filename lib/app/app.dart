import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/app_localizations_ext.dart';
import '../core/localization/locale_provider.dart';
import '../core/router/app_router.dart';
import '../ui/components/feedback/in_app_notification_overlay.dart';
import '../ui/theme/app_scroll_physics.dart';
import '../ui/theme/app_theme.dart';

class FamilyGroceryPlannerApp extends ConsumerWidget {
  const FamilyGroceryPlannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Тёмной темы в приложении пока нет: всегда используем светлую,
      // независимо от системной настройки устройства.
      themeMode: ThemeMode.light,
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: router,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final clampedScaler = mediaQuery.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.6,
        );
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: clampedScaler,
            gestureSettings: const DeviceGestureSettings(touchSlop: 5.0),
          ),
          child: InAppNotificationOverlay(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}