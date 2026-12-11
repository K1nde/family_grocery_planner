import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/feedback/app_snackbar.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';
import 'package:family_grocery_planner/ui/theme/app_colors.dart';

class _TestStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const ['Walmart'];
}

class _TestTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [];
}

void main() {
  Widget buildHarness({
    required void Function(BuildContext context) onTrigger,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => onTrigger(context),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
  }

  group('showAppSnackBar', () {
    testWidgets(
      'shows plain informational toast with liveRegion semantics and auto-dismisses',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(
            onTrigger: (context) => showAppSnackBar(
              context,
              'Code copied',
              duration: const Duration(milliseconds: 500),
            ),
          ),
        );

        await tester.tap(find.text('Show'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Code copied'), findsOneWidget);
        expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
        expect(
          find.byKey(const ValueKey('undo_toast_progress_bar')),
          findsNothing,
        );

        final liveRegionFinder = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.liveRegion == true,
        );
        expect(liveRegionFinder, findsOneWidget);
        final semanticsNode = tester.getSemantics(find.text('Code copied'));
        expect(semanticsNode.flagsCollection.isLiveRegion, isTrue);

        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(find.text('Code copied'), findsNothing);
      },
    );

    testWidgets(
      'shows error toast with error icon and error border tint when isError is true',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(
            onTrigger: (context) => showAppSnackBar(
              context,
              'Failed to update item',
              isError: true,
              duration: const Duration(milliseconds: 400),
            ),
          ),
        );

        await tester.tap(find.text('Show'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Failed to update item'), findsOneWidget);
        expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);

        final containerFinder = find.byWidgetPredicate((widget) {
          if (widget is! Container) return false;
          final decoration = widget.decoration;
          if (decoration is! BoxDecoration) return false;
          final border = decoration.border;
          return border is Border &&
              border.top.color == AppColors.error.withValues(alpha: 0.4);
        });
        expect(containerFinder, findsOneWidget);

        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'shows undo toast with countdown bar and triggers onPressed',
      (tester) async {
        var undone = false;
        await tester.pumpWidget(
          buildHarness(
            onTrigger: (context) => showAppSnackBar(
              context,
              'Item deleted',
              actionLabel: 'Undo',
              onPressed: () => undone = true,
            ),
          ),
        );

        await tester.tap(find.text('Show'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Item deleted'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('undo_toast_progress_bar')),
          findsOneWidget,
        );

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(undone, isTrue);
        expect(find.text('Item deleted'), findsNothing);
      },
    );

    testWidgets(
      'replaces currently active toast when triggered again',
      (tester) async {
        var count = 0;
        await tester.pumpWidget(
          buildHarness(
            onTrigger: (context) {
              count++;
              showAppSnackBar(
                context,
                'Toast #$count',
                duration: const Duration(milliseconds: 500),
              );
            },
          ),
        );

        await tester.tap(find.text('Show'));
        await tester.pump();
        expect(find.text('Toast #1'), findsOneWidget);

        await tester.tap(find.text('Show'));
        await tester.pump();
        expect(find.text('Toast #1'), findsNothing);
        expect(find.text('Toast #2'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'cleans up active timer cleanly when widget tree is disposed',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(
            onTrigger: (context) => showAppSnackBar(
              context,
              'Disposing soon',
              duration: const Duration(seconds: 5),
            ),
          ),
        );

        await tester.tap(find.text('Show'));
        await tester.pump();
        expect(find.text('Disposing soon'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(find.text('Disposing soon'), findsNothing);
      },
    );

    testWidgets(
      'accounts for MediaQuery viewPadding.bottom so toast does not overlap bottom nav bar',
      (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              viewPadding: EdgeInsets.only(bottom: 34),
            ),
            child: buildHarness(
              onTrigger: (context) => showAppSnackBar(
                context,
                'List deleted',
                actionLabel: 'Undo',
                onPressed: () {},
              ),
            ),
          ),
        );

        await tester.tap(find.text('Show'));
        await tester.pump();

        final positionedFinder = find.ancestor(
          of: find.text('List deleted'),
          matching: find.byType(Positioned),
        );
        expect(positionedFinder, findsOneWidget);
        final positioned = tester.widget<Positioned>(positionedFinder);
        expect(positioned.bottom, 124.0);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'uses AppToastBottomAnchor clearance plus kAppToastBottomGap and allows bottomOffset override',
      (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              viewPadding: EdgeInsets.only(bottom: 34),
            ),
            child: MaterialApp(
              home: AppToastBottomAnchor(
                bottomClearanceResolver: (overlayContext) =>
                    MediaQuery.viewPaddingOf(overlayContext).bottom + 6.0 + 64.0,
                child: Scaffold(
                  body: Builder(
                    builder: (context) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          onPressed: () => showAppSnackBar(
                            context,
                            'Anchored toast',
                            actionLabel: 'Undo',
                            onPressed: () {},
                          ),
                          child: const Text('Anchored'),
                        ),
                        ElevatedButton(
                          onPressed: () => showAppSnackBar(
                            context,
                            'Override toast',
                            actionLabel: 'Undo',
                            onPressed: () {},
                            bottomOffset: 24.0,
                          ),
                          child: const Text('Override'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Anchored'));
        await tester.pump();
        final anchoredPositioned = tester.widget<Positioned>(
          find.ancestor(
            of: find.text('Anchored toast'),
            matching: find.byType(Positioned),
          ),
        );
        expect(anchoredPositioned.bottom, 34.0 + 6.0 + 64.0 + kAppToastBottomGap);

        await tester.tap(find.text('Override'));
        await tester.pump();
        final overridePositioned = tester.widget<Positioned>(
          find.ancestor(
            of: find.text('Override toast'),
            matching: find.byType(Positioned),
          ),
        );
        expect(overridePositioned.bottom, 24.0 + 34.0);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
      },
    );

    for (final safeBottom in [34.0, 0.0]) {
      testWidgets(
        'renders toast at exact kAppToastBottomGap above SmartActionDock (safeBottom=$safeBottom, focused=false/true)',
        (tester) async {
          final dockKey = GlobalKey();
          final controller = TextEditingController();
          final focusNode = FocusNode();
          var isFocused = false;
          late StateSetter setDockState;
          addTearDown(() {
            controller.dispose();
            focusNode.dispose();
          });

          double resolveDockClearance(BuildContext overlayContext) {
            final viewInsets = MediaQuery.viewInsetsOf(overlayContext).bottom;
            final viewPadding = MediaQuery.viewPaddingOf(overlayContext).bottom;
            final dockPadding = viewInsets > 0
                ? viewInsets + 8.0
                : math.max(12.0, viewPadding + 6.0);
            final ro = dockKey.currentContext?.findRenderObject();
            final h = ro is RenderBox && ro.hasSize && ro.attached
                ? ro.size.height
                : SmartActionDock.defaultPillHeight;
            return dockPadding + h;
          }

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                customStoresProvider.overrideWith(_TestStoresNotifier.new),
                customTagsProvider.overrideWith(_TestTagsNotifier.new),
              ],
              child: MediaQuery(
                data: MediaQueryData(
                  size: const Size(390, 844),
                  viewPadding: EdgeInsets.only(bottom: safeBottom),
                ),
                child: MaterialApp(
                  localizationsDelegates: AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: const Locale('ru'),
                  home: StatefulBuilder(
                    builder: (context, setState) {
                      setDockState = setState;
                      return Scaffold(
                        body: Stack(
                          fit: StackFit.expand,
                          children: [
                            Center(
                              child: ElevatedButton(
                                onPressed: () => showAppSnackBar(
                                  context,
                                  'Товар удалён',
                                  actionLabel: 'Отменить',
                                  onPressed: () {},
                                  bottomClearanceResolver: resolveDockClearance,
                                ),
                                child: const Text('Delete item'),
                              ),
                            ),
                            SmartActionDock(
                              contentKey: dockKey,
                              controller: controller,
                              focusNode: focusNode,
                              hasInlineText: false,
                              isInlineAddFocused: isFocused,
                              quickQuantity: 1,
                              quickStoreName: null,
                              quickTag: null,
                              onQuantityChanged: (_) {},
                              onStoreChanged: (_) {},
                              onTagChanged: (_) {},
                              onQuickAdd: (_) {},
                              onOpenFullForm: () {},
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 1. Idle dock (48px)
          await tester.tap(find.text('Delete item'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));

          final dockRectIdle = tester.getRect(find.byKey(dockKey));
          final toastCardFinderIdle = find
              .ancestor(
                of: find.text('Товар удалён'),
                matching: find.byType(ConstrainedBox),
              )
              .first;
          final toastRectIdle = tester.getRect(toastCardFinderIdle);
          expect(
            dockRectIdle.top - toastRectIdle.bottom,
            closeTo(kAppToastBottomGap, 0.01),
          );

          await tester.tap(find.text('Отменить'));
          await tester.pumpAndSettle();

          // 2. Expanded dock with quick chips visible
          setDockState(() => isFocused = true);
          await tester.pumpAndSettle();

          await tester.tap(find.text('Delete item'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));

          final dockRectExpanded = tester.getRect(find.byKey(dockKey));
          expect(dockRectExpanded.height, greaterThan(dockRectIdle.height));
          final toastCardFinderExpanded = find
              .ancestor(
                of: find.text('Товар удалён'),
                matching: find.byType(ConstrainedBox),
              )
              .first;
          final toastRectExpanded = tester.getRect(toastCardFinderExpanded);
          expect(
            dockRectExpanded.top - toastRectExpanded.bottom,
            closeTo(kAppToastBottomGap, 0.01),
          );

          await tester.tap(find.text('Отменить'));
          await tester.pumpAndSettle();
        },
      );

      testWidgets(
        'uses identical kAppToastBottomGap above floating nav pill as above SmartActionDock (safeBottom=$safeBottom)',
        (tester) async {
          final navPillKey = GlobalKey();
          double resolveNavClearance(BuildContext overlayContext) {
            final viewInsets = MediaQuery.viewInsetsOf(overlayContext).bottom;
            final viewPadding = MediaQuery.viewPaddingOf(overlayContext).bottom;
            final navSafeBottom =
                viewPadding > 0 ? viewPadding + 6.0 : 14.0;
            final ro = navPillKey.currentContext?.findRenderObject();
            final h = ro is RenderBox && ro.hasSize && ro.attached
                ? ro.size.height
                : 64.0;
            return math.max(viewInsets, navSafeBottom + h);
          }

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: const Size(390, 844),
                viewPadding: EdgeInsets.only(bottom: safeBottom),
              ),
              child: MaterialApp(
                home: Scaffold(
                  extendBody: true,
                  body: AppToastBottomAnchor(
                    bottomClearanceResolver: resolveNavClearance,
                    child: Builder(
                      builder: (context) => Center(
                        child: ElevatedButton(
                          onPressed: () => showAppSnackBar(
                            context,
                            'Список удалён',
                            actionLabel: 'Отменить',
                            onPressed: () {},
                          ),
                          child: const Text('Delete list'),
                        ),
                      ),
                    ),
                  ),
                  bottomNavigationBar: Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      safeBottom > 0 ? safeBottom + 6.0 : 14.0,
                    ),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      heightFactor: 1.0,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: Container(
                          key: navPillKey,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            border: Border.all(width: 1),
                          ),
                          child: const SizedBox(height: 54),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Delete list'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));

          final navPillRect = tester.getRect(find.byKey(navPillKey));
          final toastCardFinder = find
              .ancestor(
                of: find.text('Список удалён'),
                matching: find.byType(ConstrainedBox),
              )
              .first;
          final toastRect = tester.getRect(toastCardFinder);

          expect(
            navPillRect.top - toastRect.bottom,
            closeTo(kAppToastBottomGap, 0.01),
          );

          await tester.tap(find.text('Отменить'));
          await tester.pumpAndSettle();
        },
      );
    }
  });
}
