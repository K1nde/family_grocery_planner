import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_localizations_ext.dart';

import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/data/family_activity_repository.dart';
import '../../../models/family_event.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';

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
  final Set<String> _seenEventIds = {};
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
        _seenEventIds.add(ev.id);
      }
      _isInitialLoad = false;
      return;
    }

    for (final event in events) {
      if (_seenEventIds.contains(event.id)) continue;
      _seenEventIds.add(event.id);

      // Пропускаем собственные действия
      if (event.authorId == currentUserId) continue;

      // Пропускаем старые события
      if (event.createdAt.isBefore(_appStartTime)) continue;

      // Проверяем пользовательские настройки из шторки
      final isAllowed = await _isNotificationTypeAllowed(event.type);
      if (!isAllowed) continue;

      _showNotification(event);
      break;
    }
  }

  void _showNotification(FamilyEvent event) {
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

  Color _getNotificationColor(FamilyEventType type) {
    switch (type) {
      case FamilyEventType.itemAdded:
        return AppColors.primaryAccent;
      case FamilyEventType.itemDeleted:
        return AppColors.error;
      case FamilyEventType.itemEdited:
        return AppColors.secondary;
      case FamilyEventType.itemStatusChanged:
        return const Color(0xFF10B981); // Emerald green
      case FamilyEventType.userJoined:
        return const Color(0xFF6366F1); // Indigo
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final familyId = user?.familyId ?? '';
    final scopeKey = '${user?.uid ?? ''}:$familyId';

    if (scopeKey != _trackedScopeKey) {
      _trackedScopeKey = scopeKey;
      _seenEventIds.clear();
      _isInitialLoad = true;
      _appStartTime = DateTime.now().subtract(const Duration(seconds: 3));
      _autoDismissTimer?.cancel();
      _currentNotification = null;
    }

    if (familyId.isNotEmpty && user != null) {
      ref.listen<AsyncValue<List<FamilyEvent>>>(
        familyActivitiesStreamProvider(familyId),
        (previous, next) {
          final events = next.value;
          if (events != null && events.isNotEmpty) {
            _handleNewEvents(events, user.uid);
          }
        },
      );
    }

    return Stack(
      children: [
        widget.child,
        if (_currentNotification != null)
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
                    child: Dismissible(
                      key: ValueKey(_currentNotification!.id),
                      direction: DismissDirection.up,
                      onDismissed: (_) => _dismissNotification(),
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
                              color: AppColors.background,
                              borderRadius: AppRadius.largeBorder,
                              border: Border.all(
                                color: _getNotificationColor(
                                  _currentNotification!.type,
                                ).withValues(alpha: 0.6),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryShadow
                                      .withValues(alpha: 0.16),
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
                                    color: _getNotificationColor(
                                      _currentNotification!.type,
                                    ).withValues(alpha: 0.15),
                                    border: Border.all(
                                      color: _getNotificationColor(
                                        _currentNotification!.type,
                                      ).withValues(alpha: 0.3),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Center(
                                    child: AppAvatarGlyph(
                                      avatarIndex: _currentNotification!
                                          .authorAvatarIndex,
                                      size: 32,
                                      color: _getNotificationColor(
                                        _currentNotification!.type,
                                      ),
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
                                              _currentNotification!.type,
                                            ),
                                            size: 14,
                                            color: _getNotificationColor(
                                              _currentNotification!.type,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              _getNotificationTitle(
                                                context,
                                                _currentNotification!,
                                              ),
                                              style: AppTextStyles.labelLarge
                                                  .copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_currentNotification!.itemTitle !=
                                              null &&
                                          _currentNotification!
                                              .itemTitle!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          _formatNotificationSubtitle(
                                            context,
                                            _currentNotification!,
                                          ),
                                          style: AppTextStyles.bodySecondary
                                              .copyWith(
                                            color: AppColors.textSecondary,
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
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.textTertiary,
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
      ],
    );
  }
}
