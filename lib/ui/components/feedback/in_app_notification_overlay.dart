import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_localizations_ext.dart';

import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/data/family_activity_repository.dart';
import '../../../models/family_event.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

class InAppNotificationOverlay extends ConsumerStatefulWidget {
  const InAppNotificationOverlay({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<InAppNotificationOverlay> createState() =>
      _InAppNotificationOverlayState();
}

class _InAppNotificationOverlayState
    extends ConsumerState<InAppNotificationOverlay>
    with SingleTickerProviderStateMixin {
  static const int _maxSeenEventIds = 200;

  final Set<String> _seenEventIds = {};

  void _markEventSeen(String id) {
    if (id.isEmpty) return;
    _seenEventIds.add(id);
    while (_seenEventIds.length > _maxSeenEventIds) {
      _seenEventIds.remove(_seenEventIds.first);
    }
  }
  bool _isInitialLoad = true;
  DateTime _appStartTime = DateTime.now();
  String _trackedScopeKey = '';

  FamilyEvent? _currentNotification;
  late AnimationController _animController;
  late Animation<Offset> _offsetAnim;
  late Animation<double> _fadeAnim;
  Timer? _autoDismissTimer;

  @override
  void initState() {
    super.initState();
    _appStartTime = DateTime.now().subtract(const Duration(seconds: 3));

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _offsetAnim = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    ));

    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _dismissNotification() {
    _autoDismissTimer?.cancel();
    _animController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _currentNotification = null;
        });
      }
    });
  }

  void _dismissNotificationImmediately() {
    _autoDismissTimer?.cancel();
    _animController.stop();
    if (mounted && _currentNotification != null) {
      setState(() {
        _currentNotification = null;
      });
    }
  }

  Future<bool> _isNotificationTypeAllowed(FamilyEventType type) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      switch (type) {
        case FamilyEventType.itemAdded:
          return prefs.getBool('pref_notify_item_added') ?? true;
        case FamilyEventType.itemDeleted:
          return prefs.getBool('pref_notify_item_deleted') ?? true;
        case FamilyEventType.itemEdited:
          return prefs.getBool('pref_notify_item_edited') ?? true;
        case FamilyEventType.itemStatusChanged:
          return prefs.getBool('pref_notify_item_status_changed') ?? true;
        case FamilyEventType.userJoined:
          return prefs.getBool('pref_notify_user_joined_family') ?? true;
      }
    } catch (_) {
      return true;
    }
  }

  Future<void> _handleNewEvents(
    List<FamilyEvent> events,
    String currentUserId,
  ) async {
    if (_isInitialLoad) {
      for (final ev in events) {
        _markEventSeen(ev.id);
      }
      _isInitialLoad = false;
      return;
    }

    for (final event in events) {
      if (_seenEventIds.contains(event.id)) continue;
      _markEventSeen(event.id);

      // Пропускаем собственные действия
      if (event.authorId == currentUserId) continue;

      // Пропускаем старые события
      if (event.createdAt.isBefore(_appStartTime)) continue;

      // Проверяем пользовательские настройки из шторки
      final isAllowed = await _isNotificationTypeAllowed(event.type);
      if (!mounted) return;
      if (!isAllowed) continue;

      _showNotification(event);
      break;
    }
  }

  void _showNotification(FamilyEvent event) {
    if (!mounted) return;
    _autoDismissTimer?.cancel();
    setState(() {
      _currentNotification = event;
    });
    _animController.forward(from: 0.0);

    _autoDismissTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        _dismissNotification();
      }
    });
  }

  String _getNotificationTitle(BuildContext context, FamilyEvent event) {
    final author = event.authorName.isNotEmpty
        ? event.authorName
        : context.l10n.notificationFamilyMember;
    switch (event.type) {
      case FamilyEventType.itemAdded:
        return context.l10n.notificationItemAdded(author);
      case FamilyEventType.itemDeleted:
        return context.l10n.notificationItemDeleted(author);
      case FamilyEventType.itemEdited:
        return context.l10n.notificationItemEdited(author);
      case FamilyEventType.itemStatusChanged:
        if (event.details == 'purchased' || event.details == 'Куплено') {
          return context.l10n.notificationItemPurchased(author);
        }
        return context.l10n.notificationItemRestored(author);
      case FamilyEventType.userJoined:
        return context.l10n.notificationUserJoined(author);
    }
  }

  String _formatNotificationSubtitle(BuildContext context, FamilyEvent event) {
    final title = event.itemTitle ?? '';
    final rawDetails = event.details?.trim();
    if (rawDetails == null ||
        rawDetails.isEmpty ||
        event.type == FamilyEventType.itemStatusChanged ||
        event.type == FamilyEventType.userJoined) {
      return title;
    }
    final count = int.tryParse(rawDetails);
    final formattedDetails =
        count != null ? context.l10n.activityItemPieces(count) : rawDetails;
    return '$title • $formattedDetails';
  }

  IconData _getNotificationIcon(FamilyEventType type) {
    switch (type) {
      case FamilyEventType.itemAdded:
        return Icons.add_shopping_cart_rounded;
      case FamilyEventType.itemDeleted:
        return Icons.remove_shopping_cart_rounded;
      case FamilyEventType.itemEdited:
        return Icons.edit_note_rounded;
      case FamilyEventType.itemStatusChanged:
        return Icons.check_circle_outline_rounded;
      case FamilyEventType.userJoined:
        return Icons.group_add_outlined;
    }
  }

  Color _getNotificationColor(FamilyEventType type, AppThemeColors colors) {
    switch (type) {
      case FamilyEventType.itemAdded:
        return colors.primaryAccent;
      case FamilyEventType.itemDeleted:
        return colors.error;
      case FamilyEventType.itemEdited:
        return colors.secondary;
      case FamilyEventType.itemStatusChanged:
        return colors.notionGreen;
      case FamilyEventType.userJoined:
        return colors.notionPurple;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final (uid, familyId) = ref.watch(
      authStateProvider.select(
        (async) => (async.value?.uid ?? '', async.value?.familyId ?? ''),
      ),
    );
    final scopeKey = '$uid:$familyId';

    if (scopeKey != _trackedScopeKey) {
      _trackedScopeKey = scopeKey;
      _seenEventIds.clear();
      _isInitialLoad = true;
      _appStartTime = DateTime.now().subtract(const Duration(seconds: 3));
      _autoDismissTimer?.cancel();
      _currentNotification = null;
    }

    if (familyId.isNotEmpty && uid.isNotEmpty) {
      ref.listen<AsyncValue<List<FamilyEvent>>>(
        familyActivitiesStreamProvider(familyId),
        (previous, next) {
          final events = next.value;
          if (events != null && events.isNotEmpty) {
            _handleNewEvents(events, uid);
          }
        },
      );
    }

    final notification = _currentNotification;
    final accentColor = notification != null
        ? _getNotificationColor(notification.type, colors)
        : colors.primaryAccent;

    return Stack(
      children: [
        widget.child,
        if (notification != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: SlideTransition(
                  position: _offsetAnim,
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: Semantics(
                      liveRegion: true,
                      container: true,
                      child: RepaintBoundary(
                        child: Dismissible(
                        key: ValueKey(notification.id),
                        direction: DismissDirection.up,
                        onDismissed: (_) => _dismissNotificationImmediately(),
                        child: GestureDetector(
                        onTap: _dismissNotification,
                        child: Material(
                          color: Colors.transparent,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colors.background,
                              borderRadius: AppRadius.largeBorder,
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.6),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: colors.isDark ? 0.36 : 0.14,
                                  ),
                                  offset: const Offset(0, 6),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // Круглый аватар автора
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppAvatars.getAvatarBackgroundColor(
                                      notification.authorAvatarIndex,
                                      brightness: Theme.of(context).brightness,
                                    ),
                                    border: Border.all(
                                      color: accentColor.withValues(alpha: 0.55),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Center(
                                    child: AppAvatarGlyph(
                                      avatarIndex:
                                          notification.authorAvatarIndex,
                                      size: 32,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Заголовок и детали
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            _getNotificationIcon(
                                              notification.type,
                                            ),
                                            size: 14,
                                            color: accentColor,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              _getNotificationTitle(
                                                context,
                                                notification,
                                              ),
                                              style: AppTextStyles.labelLarge
                                                  .copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: colors.textPrimary,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (notification.itemTitle != null &&
                                          notification.itemTitle!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          _formatNotificationSubtitle(
                                            context,
                                            notification,
                                          ),
                                          style: AppTextStyles.bodySecondary
                                              .copyWith(
                                            color: colors.textSecondary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 8),

                                // Крестик закрытия
                                IconButton(
                                  tooltip: context.l10n.closeButton,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: colors.textTertiary,
                                  ),
                                  onPressed: _dismissNotification,
                                ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
