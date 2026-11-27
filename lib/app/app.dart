import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/currency/currency_provider.dart';
import '../core/localization/app_localizations_ext.dart';
import '../core/localization/locale_provider.dart';
import '../core/router/app_router.dart';
import '../ui/components/app_top_bar.dart';
import '../ui/components/feedback/in_app_notification_overlay.dart';
import '../ui/theme/app_scroll_physics.dart';
import '../ui/theme/app_theme.dart';

class FamilyGroceryPlannerApp extends ConsumerWidget {
  const FamilyGroceryPlannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);
    final currency = ref.watch(currencyProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // Временное осознанное ограничение: инфраструктура darkTheme и ThemeExtension<AppThemeColors>
      // подключена, но интерфейс зафиксирован на светлой теме (themeMode: ThemeMode.light
      // и UIUserInterfaceStyle=Light в ios/Runner/Info.plist) до завершения миграции
      // всех оставшихся экранов и иллюстраций со статических AppColors на AppThemeColors.of(context).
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
          maxScaleFactor: 2.0,
        );
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: clampedScaler,
          ),
          child: AppCurrencyScope(
            currency: currency,
            child: InAppNotificationOverlay(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child ?? const SizedBox.shrink(),
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: NotionTopEdgeFade(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}