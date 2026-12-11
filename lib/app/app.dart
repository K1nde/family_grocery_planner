import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/currency/currency_provider.dart';
import '../core/localization/app_localizations_ext.dart';
import '../core/localization/locale_provider.dart';
import '../core/network/sync_status_provider.dart';
import '../core/notifications/push_notification_service.dart';
import '../core/router/app_router.dart';
import '../core/theme/theme_mode_provider.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/family/presentation/providers/family_providers.dart';
import '../features/items/providers/items_providers.dart';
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
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: router,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        return MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.85,
          maxScaleFactor: 2.0,
          child: _PushNotificationBridge(
            child: _PendingPhotoQueueFlusher(
              child: _AppCurrencyScopeBridge(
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
            ),
          ),
        );
      },
    );
  }
}

class _AppCurrencyScopeBridge extends ConsumerWidget {
  const _AppCurrencyScopeBridge({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);
    return AppCurrencyScope(
      currency: currency,
      child: child,
    );
  }
}

class _PendingPhotoQueueFlusher extends ConsumerStatefulWidget {
  const _PendingPhotoQueueFlusher({required this.child});

  final Widget child;

  @override
  ConsumerState<_PendingPhotoQueueFlusher> createState() =>
      _PendingPhotoQueueFlusherState();
}

class _PendingPhotoQueueFlusherState
    extends ConsumerState<_PendingPhotoQueueFlusher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref.read(syncStatusProvider.notifier).handleAppLifecycleState(state);
    if (state == AppLifecycleState.resumed &&
        ref.read(familySyncEnabledProvider)) {
      final familyId = ref.read(currentFamilyIdProvider);
      if (familyId != null && familyId.isNotEmpty) {
        unawaited(ref.read(pendingItemImageQueueProvider).flush());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final syncEnabled = ref.watch(familySyncEnabledProvider);
    if (syncEnabled) {
      ref.listen<SyncStatus>(syncStatusProvider, (previous, next) {
        if (next == SyncStatus.synced && previous != SyncStatus.synced) {
          unawaited(ref.read(pendingItemImageQueueProvider).flush());
        }
      });
      ref.listen<String?>(currentFamilyIdProvider, (previous, next) {
        if (next != null && next.isNotEmpty && previous != next) {
          unawaited(ref.read(pendingItemImageQueueProvider).flush());
        }
      });
    }
    return widget.child;
  }
}

class _PushNotificationBridge extends ConsumerStatefulWidget {
  const _PushNotificationBridge({required this.child});

  final Widget child;

  @override
  ConsumerState<_PushNotificationBridge> createState() =>
      _PushNotificationBridgeState();
}

class _PushNotificationBridgeState
    extends ConsumerState<_PushNotificationBridge> {
  String? _initializedScopeKey;

  void _initPushForUser(String uid, {required bool allowPermissionPrompt}) {
    final service = ref.read(pushNotificationServiceProvider);
    final localeCode = ref.read(localeProvider)?.languageCode ??
        (mounted ? Localizations.maybeLocaleOf(context)?.languageCode : null) ??
        'en';
    unawaited(
      service.initializeForUser(
        userId: uid,
        localeCode: localeCode,
        allowPermissionPrompt: allowPermissionPrompt,
        onNavigateToRoute: (route) {
          if (!mounted) return;
          ref.read(routerProvider).go(route);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final syncEnabled = ref.watch(familySyncEnabledProvider);
    if (syncEnabled) {
      final currentUid = ref.watch(currentUserIdProvider);
      final currentFamilyId = ref.watch(currentFamilyIdProvider);
      final hasFamily = currentFamilyId != null && currentFamilyId.isNotEmpty;
      if (currentUid == null || currentUid.isEmpty) {
        _initializedScopeKey = null;
      } else {
        final scopeKey = '$currentUid:$hasFamily';
        if (_initializedScopeKey != scopeKey) {
          _initializedScopeKey = scopeKey;
          Future.microtask(() {
            if (mounted) {
              _initPushForUser(currentUid, allowPermissionPrompt: hasFamily);
            }
          });
        }
      }

      ref.listen<String?>(currentUserIdProvider, (previous, next) {
        if (next == null || next.isEmpty) {
          _initializedScopeKey = null;
          return;
        }
        final famId = ref.read(currentFamilyIdProvider);
        final nextHasFamily = famId != null && famId.isNotEmpty;
        final scopeKey = '$next:$nextHasFamily';
        if (_initializedScopeKey != scopeKey) {
          _initializedScopeKey = scopeKey;
          _initPushForUser(next, allowPermissionPrompt: nextHasFamily);
        }
      });

      ref.listen<String?>(currentFamilyIdProvider, (previous, next) {
        final uid = ref.read(currentUserIdProvider);
        if (uid == null || uid.isEmpty) return;
        final nextHasFamily = next != null && next.isNotEmpty;
        final scopeKey = '$uid:$nextHasFamily';
        if (_initializedScopeKey != scopeKey) {
          _initializedScopeKey = scopeKey;
          _initPushForUser(uid, allowPermissionPrompt: nextHasFamily);
        }
      });

      ref.listen<Locale?>(localeProvider, (previous, next) {
        if (previous == next) return;
        final uid = ref.read(currentUserIdProvider);
        if (uid == null || uid.isEmpty) return;
        final localeCode = next?.languageCode ??
            Localizations.maybeLocaleOf(context)?.languageCode ??
            'en';
        unawaited(
          ref.read(pushNotificationServiceProvider).updateUserLocale(
                userId: uid,
                localeCode: localeCode,
              ),
        );
      });
    }
    return widget.child;
  }
}