import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_list.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_theme.dart';
import 'single_shopping_list_screen.dart';

/// Обёртка маршрута `/shopping-list/:listId`, отслеживающая актуальное
/// состояние списка в [shoppingListsStreamProvider] (включая deep link без
/// `extra` и удаление списка другим участником семьи).
class ShoppingListDetailRouteScreen extends ConsumerStatefulWidget {
  const ShoppingListDetailRouteScreen({
    super.key,
    required this.listId,
    this.initialList,
  });

  final String listId;
  final ShoppingList? initialList;

  @override
  ConsumerState<ShoppingListDetailRouteScreen> createState() =>
      _ShoppingListDetailRouteScreenState();
}

class _ShoppingListDetailRouteScreenState
    extends ConsumerState<ShoppingListDetailRouteScreen> {
  bool _seenInStream = false;
  bool _redirectScheduled = false;

  @override
  void didUpdateWidget(covariant ShoppingListDetailRouteScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listId != widget.listId) {
      _seenInStream = false;
      _redirectScheduled = false;
    }
  }

  void _scheduleReturnToOverview() {
    if (_redirectScheduled) return;
    _redirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop();
        } else {
          router.go('/shopping-list');
        }
        return;
      }
      final navigator = Navigator.maybeOf(context);
      if (navigator != null && navigator.canPop()) {
        navigator.pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final activeList = ref.read(activeShoppingListProvider);
    final fallbackList = widget.initialList ??
        (activeList?.id == widget.listId ? activeList : null);
    final familyId =
        ref.watch(currentFamilyIdProvider) ?? fallbackList?.familyId ?? '';

    if (familyId.isEmpty) {
      if (fallbackList != null) {
        return SingleShoppingListScreen(
          key: ValueKey('single_${fallbackList.id}'),
          shoppingList: fallbackList,
        );
      }
      _scheduleReturnToOverview();
      return Scaffold(
        backgroundColor: colors.background,
        body: const SizedBox.shrink(),
      );
    }

    final listSlice = ref.watch(
      shoppingListsStreamProvider(familyId).select((async) {
        ShoppingList? matched;
        final lists = async.value;
        if (lists != null) {
          for (final item in lists) {
            if (item.id == widget.listId) {
              matched = item;
              break;
            }
          }
        }
        return _RouteShoppingListSlice(
          matched: matched,
          isLoading: async.isLoading,
          hasError: async.hasError,
        );
      }),
    );
    final matched = listSlice.matched;

    if (matched != null) {
      _seenInStream = true;
      return SingleShoppingListScreen(
        key: ValueKey('single_${matched.id}'),
        shoppingList: matched,
      );
    }

    if (fallbackList != null && !_seenInStream) {
      return SingleShoppingListScreen(
        key: ValueKey('single_${fallbackList.id}'),
        shoppingList: fallbackList,
      );
    }

    if (listSlice.isLoading) {
      return Scaffold(
        backgroundColor: colors.background,
        body: const LoadingState(),
      );
    }

    if (listSlice.hasError) {
      return Scaffold(
        backgroundColor: colors.background,
        body: ErrorState(
          message: context.l10n.listsLoadError,
          onRetry: () => ref.invalidate(shoppingListsStreamProvider(familyId)),
        ),
      );
    }

    _scheduleReturnToOverview();
    return Scaffold(
      backgroundColor: colors.background,
      body: const SizedBox.shrink(),
    );
  }
}

class _RouteShoppingListSlice {
  const _RouteShoppingListSlice({
    required this.matched,
    required this.isLoading,
    required this.hasError,
  });

  final ShoppingList? matched;
  final bool isLoading;
  final bool hasError;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! _RouteShoppingListSlice) return false;
    if (isLoading != other.isLoading || hasError != other.hasError) {
      return false;
    }
    final a = matched;
    final b = other.matched;
    if (a == null || b == null) return a == b;
    return a.id == b.id &&
        a.familyId == b.familyId &&
        a.name == b.name &&
        a.emoji == b.emoji &&
        a.isDone == b.isDone &&
        a.isArchived == b.isArchived &&
        a.createdBy == b.createdBy;
  }

  @override
  int get hashCode => Object.hash(
        isLoading,
        hasError,
        matched?.id,
        matched?.familyId,
        matched?.name,
        matched?.emoji,
        matched?.isDone,
        matched?.isArchived,
        matched?.createdBy,
      );
}
