import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Состояние системного разрешения на push-уведомления.
enum PushPermissionState {
  authorized,
  denied,
  notDetermined,
  unsupported,
}

/// Top-level обработчик фоновых сообщений FCM.
/// Обязателен для регистрации в `FirebaseMessaging.onBackgroundMessage`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Notification-пейлоады отображаются системой iOS/Android нативно в фоне.
  // Наличие зарегистрированного top-level handler гарантирует корректный wakeup.
}

/// Сервис управления FCM-токенами, системными разрешениями на push-уведомления
/// и маршрутизацией нажатий на уведомление.
class PushNotificationService {
  PushNotificationService({
    FirebaseFirestore? firestore,
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
    Future<PushPermissionState> Function()? checkPermissionOverride,
    Future<PushPermissionState> Function()? requestPermissionOverride,
    Future<String?> Function()? getTokenOverride,
    Stream<String>? onTokenRefreshStream,
    Stream<RemoteMessage>? onMessageOpenedAppStream,
    Future<RemoteMessage?> Function()? getInitialMessageOverride,
    String Function()? platformNameOverride,
  })  : _firestore = firestore,
        _messaging = messaging,
        _localNotifications = localNotifications,
        _checkPermissionOverride = checkPermissionOverride,
        _requestPermissionOverride = requestPermissionOverride,
        _getTokenOverride = getTokenOverride,
        _onTokenRefreshStream = onTokenRefreshStream,
        _onMessageOpenedAppStream = onMessageOpenedAppStream,
        _getInitialMessageOverride = getInitialMessageOverride,
        _platformNameOverride = platformNameOverride;

  static const String androidChannelId = 'sambag_family_activity';
  static const String androidChannelName = 'Family activity';
  static const String androidChannelDescription =
      'Updates when family members edit shopping lists';
  static const String defaultRoute = '/shopping-list';

  static const Set<String> _validPrefKeys = {
    'itemAdded',
    'itemDeleted',
    'itemEdited',
    'itemStatusChanged',
    'userJoined',
  };

  static const Set<String> _validPlatforms = {
    'ios',
    'android',
    'macos',
    'web',
    'other',
  };

  final FirebaseFirestore? _firestore;
  final FirebaseMessaging? _messaging;
  final FlutterLocalNotificationsPlugin? _localNotifications;
  final Future<PushPermissionState> Function()? _checkPermissionOverride;
  final Future<PushPermissionState> Function()? _requestPermissionOverride;
  final Future<String?> Function()? _getTokenOverride;
  final Stream<String>? _onTokenRefreshStream;
  final Stream<RemoteMessage>? _onMessageOpenedAppStream;
  final Future<RemoteMessage?> Function()? _getInitialMessageOverride;
  final String Function()? _platformNameOverride;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _messageOpenedSub;

  String? _activeUserId;
  String _activeLocale = 'en';
  String? _registeredToken;
  void Function(String route)? _onNavigateToRoute;

  bool _localPluginInitialized = false;
  bool _listenersBound = false;
  bool _checkedInitialMessage = false;
  final Set<String> _promptedUsers = <String>{};

  FirebaseFirestore? get _resolvedFirestore {
    if (_firestore != null) return _firestore;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  FirebaseMessaging? get _resolvedMessaging {
    if (_messaging != null) return _messaging;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseMessaging.instance;
  }

  /// Детерминированный 32-символьный hex ID документа для токена.
  /// Никогда не сохраняет сырой FCM-токен в URL пути документа, но гарантирует
  /// идемпотентный путь `users/{uid}/fcm_tokens/{tokenDocId}` между сессиями.
  static String tokenDocId(String token) {
    final normalized = token.trim();
    const seeds = <int>[
      0x811c9dc5,
      0x9e3779b9,
      0x85ebca6b,
      0xc2b2ae35,
    ];
    final buffer = StringBuffer();
    for (var lane = 0; lane < seeds.length; lane += 1) {
      final bytes = utf8.encode('$lane:$normalized');
      var hash = seeds[lane];
      for (final byte in bytes) {
        hash ^= byte;
        hash = (hash * 0x01000193) & 0xFFFFFFFF;
      }
      buffer.write(hash.toRadixString(16).padLeft(8, '0'));
    }
    return buffer.toString();
  }

  static String normalizeLocale(String? raw) {
    final trimmed = raw?.trim().toLowerCase() ?? '';
    if (trimmed.startsWith('ru')) return 'ru';
    return 'en';
  }

  String _resolvePlatformName() {
    if (_platformNameOverride != null) {
      final override = _platformNameOverride().trim().toLowerCase();
      return _validPlatforms.contains(override) ? override : 'other';
    }
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.macOS:
        return 'macos';
      default:
        return 'other';
    }
  }

  static PushPermissionState _mapAuthorizationStatus(
    AuthorizationStatus status,
  ) {
    switch (status) {
      case AuthorizationStatus.authorized:
      case AuthorizationStatus.provisional:
        return PushPermissionState.authorized;
      case AuthorizationStatus.denied:
      case AuthorizationStatus.deniedPermanently:
        return PushPermissionState.denied;
      case AuthorizationStatus.notDetermined:
        return PushPermissionState.notDetermined;
    }
  }

  Future<void> _ensureLocalNotificationsInitialized() async {
    if (_localPluginInitialized) return;
    _localPluginInitialized = true;

    if (!kIsWeb && _localNotifications != null ||
        (!kIsWeb && Firebase.apps.isNotEmpty)) {
      try {
        final plugin = _localNotifications ?? FlutterLocalNotificationsPlugin();
        const androidSettings = AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        );
        const darwinSettings = DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );
        const initSettings = InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
          macOS: darwinSettings,
        );
        await plugin.initialize(
          settings: initSettings,
          onDidReceiveNotificationResponse: _handleLocalNotificationResponse,
        );

        const channel = AndroidNotificationChannel(
          androidChannelId,
          androidChannelName,
          description: androidChannelDescription,
          importance: Importance.high,
        );
        await plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(channel);
      } catch (_) {}
    }

    final messaging = _resolvedMessaging;
    if (messaging != null && !kIsWeb) {
      try {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: false,
          badge: true,
          sound: false,
        );
      } catch (_) {}
    }
  }

  /// Проверяет маршрут из push-уведомления по белому списку допустимых путей приложения.
  /// Некорректные, внешние или неизвестные маршруты сбрасываются на [defaultRoute].
  static String sanitizeNavigationRoute(String? rawRoute) {
    final trimmed = rawRoute?.trim();
    if (trimmed == null ||
        trimmed.isEmpty ||
        !trimmed.startsWith('/') ||
        trimmed.startsWith('//') ||
        trimmed.contains('\\')) {
      return defaultRoute;
    }

    final rawParts = trimmed.split(RegExp(r'[/?#]'));
    if (rawParts.any((part) => part == '.' || part == '..')) {
      return defaultRoute;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.hasScheme || uri.host.isNotEmpty) {
      return defaultRoute;
    }

    final segments = uri.pathSegments;
    if (segments.isEmpty) {
      return defaultRoute;
    }

    final first = segments.first;
    if (segments.length == 1) {
      if (first == 'shopping-list' ||
          first == 'settings' ||
          first == 'invite') {
        return '/$first';
      }
      if (first == 'family-setup' || first == 'join') {
        final code = uri.queryParameters['code']?.trim();
        if (code != null && code.isNotEmpty) {
          return '/$first?code=${Uri.encodeQueryComponent(code)}';
        }
        return '/$first';
      }
      return defaultRoute;
    }

    if (segments.length == 2 && segments[1].trim().isNotEmpty) {
      if (first == 'shopping-list' || first == 'join') {
        return '/$first/${Uri.encodeComponent(segments[1].trim())}';
      }
    }

    return defaultRoute;
  }

  void _handleLocalNotificationResponse(NotificationResponse response) {
    final route = sanitizeNavigationRoute(response.payload);
    _onNavigateToRoute?.call(route);
  }

  void _handleRemoteMessageTap(RemoteMessage message) {
    final route = sanitizeNavigationRoute(message.data['route']?.toString());
    _onNavigateToRoute?.call(route);
  }

  void _bindListeners() {
    if (_listenersBound) return;
    _listenersBound = true;

    final refreshStream =
        _onTokenRefreshStream ?? _resolvedMessaging?.onTokenRefresh;
    if (refreshStream != null) {
      _tokenRefreshSub = refreshStream.listen((newToken) {
        final uid = _activeUserId;
        if (uid != null && uid.isNotEmpty) {
          unawaited(
            _persistToken(
              userId: uid,
              token: newToken,
              localeCode: _activeLocale,
            ),
          );
        }
      });
    }

    final openedStream = _onMessageOpenedAppStream ??
        (_resolvedMessaging != null
            ? FirebaseMessaging.onMessageOpenedApp
            : null);
    if (openedStream != null) {
      _messageOpenedSub = openedStream.listen(_handleRemoteMessageTap);
    }

    if (!_checkedInitialMessage) {
      _checkedInitialMessage = true;
      unawaited(_checkInitialMessage());
    }
  }

  Future<void> _checkInitialMessage() async {
    try {
      final message = _getInitialMessageOverride != null
          ? await _getInitialMessageOverride()
          : await _resolvedMessaging?.getInitialMessage();
      if (message != null) {
        _handleRemoteMessageTap(message);
      }
    } catch (_) {}
  }

  /// Проверяет текущее состояние разрешения на уведомления на устройстве.
  Future<PushPermissionState> getPermissionState() async {
    if (_checkPermissionOverride != null) {
      return _checkPermissionOverride();
    }
    final messaging = _resolvedMessaging;
    if (messaging == null) {
      return PushPermissionState.unsupported;
    }
    try {
      final settings = await messaging.getNotificationSettings();
      return _mapAuthorizationStatus(settings.authorizationStatus);
    } catch (_) {
      return PushPermissionState.unsupported;
    }
  }

  /// Запрашивает разрешение на push-уведомления и регистрирует FCM-токен в Firestore.
  Future<PushPermissionState> requestPermissionAndRegister({
    required String userId,
    required String localeCode,
  }) async {
    final cleanUid = userId.trim();
    _activeLocale = normalizeLocale(localeCode);
    if (cleanUid.isNotEmpty) {
      _activeUserId = cleanUid;
    }

    await _ensureLocalNotificationsInitialized();

    PushPermissionState state;
    if (_requestPermissionOverride != null) {
      state = await _requestPermissionOverride();
    } else {
      final messaging = _resolvedMessaging;
      if (messaging == null) {
        return PushPermissionState.unsupported;
      }
      try {
        final settings = await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        state = _mapAuthorizationStatus(settings.authorizationStatus);

        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          final androidPlugin = (_localNotifications ??
                  FlutterLocalNotificationsPlugin())
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>();
          final granted = await androidPlugin?.requestNotificationsPermission();
          if (granted == false && state == PushPermissionState.authorized) {
            state = PushPermissionState.denied;
          }
        }
      } catch (_) {
        state = PushPermissionState.unsupported;
      }
    }

    if (state == PushPermissionState.authorized && cleanUid.isNotEmpty) {
      final token = await _fetchToken();
      if (token != null && token.isNotEmpty) {
        await _persistToken(
          userId: cleanUid,
          token: token,
          localeCode: _activeLocale,
        );
      }
    }

    return state;
  }

  /// Инициализирует push-инфраструктуру для авторизованного пользователя.
  /// Параметр [allowPermissionPrompt] предотвращает холодный запрос системного
  /// разрешения до создания или вступления в семью.
  Future<void> initializeForUser({
    required String userId,
    required String localeCode,
    void Function(String route)? onNavigateToRoute,
    bool allowPermissionPrompt = true,
  }) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty) return;

    _activeUserId = cleanUid;
    _activeLocale = normalizeLocale(localeCode);
    if (onNavigateToRoute != null) {
      _onNavigateToRoute = onNavigateToRoute;
    }

    await _ensureLocalNotificationsInitialized();
    _bindListeners();

    final permissionState = await getPermissionState();
    if (permissionState == PushPermissionState.authorized) {
      final token = await _fetchToken();
      if (token != null && token.isNotEmpty) {
        await _persistToken(
          userId: cleanUid,
          token: token,
          localeCode: _activeLocale,
        );
      }
    } else if (allowPermissionPrompt &&
        permissionState == PushPermissionState.notDetermined &&
        !_promptedUsers.contains(cleanUid)) {
      _promptedUsers.add(cleanUid);
      await requestPermissionAndRegister(
        userId: cleanUid,
        localeCode: _activeLocale,
      );
    }
  }

  Future<String?> _fetchToken() async {
    try {
      final token = _getTokenOverride != null
          ? await _getTokenOverride()
          : await _resolvedMessaging?.getToken();
      final trimmed = token?.trim();
      return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistToken({
    required String userId,
    required String token,
    required String localeCode,
  }) async {
    final cleanUid = userId.trim();
    final cleanToken = token.trim();
    if (cleanUid.isEmpty || cleanToken.isEmpty) return;

    _registeredToken = cleanToken;
    final db = _resolvedFirestore;
    if (db == null) return;

    final docId = tokenDocId(cleanToken);
    try {
      await db
          .collection('users')
          .doc(cleanUid)
          .collection('fcm_tokens')
          .doc(docId)
          .set({
        'token': cleanToken,
        'platform': _resolvePlatformName(),
        'locale': normalizeLocale(localeCode),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Синхронизирует выбранный язык пользователя для серверной локализации push.
  Future<void> updateUserLocale({
    required String userId,
    required String localeCode,
  }) async {
    final cleanUid = userId.trim();
    final normalized = normalizeLocale(localeCode);
    _activeLocale = normalized;
    if (cleanUid.isEmpty) return;

    final db = _resolvedFirestore;
    if (db == null) return;

    try {
      await db.collection('users').doc(cleanUid).update({
        'preferredLocale': normalized,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}

    final token = _registeredToken;
    if (token != null && token.isNotEmpty) {
      await _persistToken(
        userId: cleanUid,
        token: token,
        localeCode: normalized,
      );
    }
  }

  /// Сохраняет переключатели типов уведомлений в профиль `users/{userId}`
  /// для фильтрации серверных push-уведомлений в Cloud Function.
  Future<void> syncNotificationPreferences({
    required String userId,
    required Map<String, bool> prefs,
  }) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty) return;

    final db = _resolvedFirestore;
    if (db == null) return;

    final sanitized = <String, bool>{};
    for (final entry in prefs.entries) {
      if (_validPrefKeys.contains(entry.key)) {
        sanitized[entry.key] = entry.value;
      }
    }

    try {
      await db.collection('users').doc(cleanUid).update({
        'notificationPrefs': sanitized,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Удаляет FCM-токен текущего устройства из Firestore перед выходом из аккаунта.
  Future<void> unregisterCurrentToken({String? userId}) async {
    final cleanUid = (userId ?? _activeUserId)?.trim();
    var token = _registeredToken;
    if ((token == null || token.isEmpty) &&
        cleanUid != null &&
        cleanUid.isNotEmpty) {
      token = await _fetchToken();
    }

    _activeUserId = null;
    _registeredToken = null;
    _promptedUsers.clear();

    if (cleanUid == null || cleanUid.isEmpty) return;
    if (token == null || token.trim().isEmpty) return;

    final db = _resolvedFirestore;
    if (db == null) return;

    try {
      await db
          .collection('users')
          .doc(cleanUid)
          .collection('fcm_tokens')
          .doc(tokenDocId(token.trim()))
          .delete();
    } catch (_) {}
  }

  void dispose() {
    unawaited(_tokenRefreshSub?.cancel());
    unawaited(_messageOpenedSub?.cancel());
    _tokenRefreshSub = null;
    _messageOpenedSub = null;
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>((
  ref,
) {
  final service = PushNotificationService();
  ref.onDispose(service.dispose);
  return service;
});
