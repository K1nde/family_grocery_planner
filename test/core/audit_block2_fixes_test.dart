import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/buttons/social_auth_button.dart';
import 'package:family_grocery_planner/ui/components/buttons/springy_button.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_settings_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_list_card.dart';
import 'package:family_grocery_planner/ui/screens/auth/auth_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _IdleAuthController extends AuthController {
  @override
  AsyncValue<void> build() => const AsyncData(null);
}

Widget _wrapTestApp(Widget child, {Locale locale = const Locale('en')}) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(_IdleAuthController.new),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Block 2 Audit Fixes', () {
    test(
      'Fix #7: FamilyRepository.createFamily(..., linkOwnerToFamily: true) atomically updates users/{uid}.familyId',
      () async {
        final fakeFirestore = FakeFirebaseFirestore();
        await fakeFirestore.collection('users').doc('owner_1').set({
          'uid': 'owner_1',
          'email': 'owner@example.com',
          'familyId': null,
          'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
          'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        });

        final repository = FamilyRepository(firestore: fakeFirestore);
        final family = await repository.createFamily(
          'My Family',
          'owner_1',
          linkOwnerToFamily: true,
        );

        final userSnap =
            await fakeFirestore.collection('users').doc('owner_1').get();
        expect(userSnap.data()!['familyId'], family.id);

        final inviteSnap = await fakeFirestore
            .collection('family_invites')
            .doc(family.inviteCode)
            .get();
        expect(inviteSnap.exists, isTrue);
        expect(inviteSnap.data()!['familyId'], family.id);
      },
    );

    testWidgets(
      'Fix #8 & #16: SwipeableShoppingItemTile, SwipeableShoppingListCard, and SwipeableSettingsTile expose customSemanticsActions and archived lists show Delete & Restore',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          var itemToggled = 0;
          var itemDeleted = 0;
          var archivedListRestored = 0;
          var archivedListDeleted = 0;
          var settingsDeleted = 0;

          final item = ShoppingItem(
            id: 'item_1',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Milk',
            storeKey: 'Walmart',
            addedBy: 'Alex',
            updatedAt: DateTime(2026, 12, 1),
          );
          final archivedList = ShoppingList(
            id: 'list_arch',
            familyId: 'fam_1',
            name: 'Weekly List',
            createdBy: 'owner_1',
            isDone: true,
            isArchived: true,
            createdAt: DateTime(2026, 12, 1),
            updatedAt: DateTime(2026, 12, 1),
          );

          // 1. SwipeableShoppingItemTile
          await tester.pumpWidget(
            _wrapTestApp(
              SwipeableShoppingItemTile(
                item: item,
                metadataAlreadySynced: true,
                onToggle: () => itemToggled++,
                onDelete: () => itemDeleted++,
                onTap: () {},
              ),
            ),
          );

          final itemNode =
              tester.getSemantics(find.byType(SwipeableShoppingItemTile));
          final itemActionIds =
              itemNode.getSemanticsData().customSemanticsActionIds;
          expect(itemActionIds, isNotNull);
          expect(itemActionIds!.length, 2);

          final itemActionsByLabel = <String, int>{
            for (final id in itemActionIds)
              CustomSemanticsAction.getAction(id)!.label!: id,
          };
          expect(itemActionsByLabel.keys, containsAll(['Purchased', 'Delete']));

          itemNode.owner!.performAction(
            itemNode.id,
            SemanticsAction.customAction,
            itemActionsByLabel['Purchased'],
          );
          itemNode.owner!.performAction(
            itemNode.id,
            SemanticsAction.customAction,
            itemActionsByLabel['Delete'],
          );
          await tester.pump();
          expect(itemToggled, 1);
          expect(itemDeleted, 1);

          // 2. SwipeableShoppingListCard in archived mode (isDone: true, onArchive: null)
          await tester.pumpWidget(
            _wrapTestApp(
              SwipeableShoppingListCard(
                list: archivedList,
                totalItems: 3,
                purchasedItems: 3,
                authorAvatarIndices: const [0],
                isDone: true,
                rightSwipeLabel: 'Restore',
                onToggle: () => archivedListRestored++,
                onDelete: () => archivedListDeleted++,
                onTap: () {},
              ),
            ),
          );

          final cardNode =
              tester.getSemantics(find.byType(SwipeableShoppingListCard));
          final cardActionIds =
              cardNode.getSemanticsData().customSemanticsActionIds;
          expect(cardActionIds, isNotNull);
          expect(cardActionIds!.length, 2);

          final cardActionsByLabel = <String, int>{
            for (final id in cardActionIds)
              CustomSemanticsAction.getAction(id)!.label!: id,
          };
          expect(cardActionsByLabel.keys, containsAll(['Restore', 'Delete']));

          cardNode.owner!.performAction(
            cardNode.id,
            SemanticsAction.customAction,
            cardActionsByLabel['Restore'],
          );
          cardNode.owner!.performAction(
            cardNode.id,
            SemanticsAction.customAction,
            cardActionsByLabel['Delete'],
          );
          await tester.pump();
          expect(archivedListRestored, 1);
          expect(archivedListDeleted, 1);

          // Verify right-swipe background displays Restore label
          final rightDrag = await tester.startGesture(
            tester.getCenter(find.byType(SwipeableShoppingListCard)),
          );
          await rightDrag.moveBy(const Offset(25, 0));
          await rightDrag.moveBy(const Offset(25, 0));
          await tester.pump();
          expect(find.text('Restore'), findsOneWidget);
          expect(find.byIcon(Icons.replay_rounded), findsOneWidget);
          await rightDrag.up();
          await tester.pumpAndSettle();

          // Verify left-swipe background displays Delete (not Archive)
          final leftDrag = await tester.startGesture(
            tester.getCenter(find.byType(SwipeableShoppingListCard)),
          );
          await leftDrag.moveBy(const Offset(-25, 0));
          await leftDrag.moveBy(const Offset(-25, 0));
          await tester.pump();
          expect(find.text('Delete'), findsOneWidget);
          expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
          expect(find.text('Archive'), findsNothing);
          await leftDrag.up();
          await tester.pumpAndSettle();

          // 3. SwipeableSettingsTile
          await tester.pumpWidget(
            _wrapTestApp(
              SwipeableSettingsTile(
                onDelete: () => settingsDeleted++,
                child: const ListTile(title: Text('Walmart')),
              ),
            ),
          );

          final tileNode =
              tester.getSemantics(find.byType(SwipeableSettingsTile));
          final tileActionIds =
              tileNode.getSemanticsData().customSemanticsActionIds;
          expect(tileActionIds, isNotNull);
          expect(tileActionIds!.length, 1);

          final tileDeleteAction =
              CustomSemanticsAction.getAction(tileActionIds.single)!;
          expect(tileDeleteAction.label, 'Delete');
          tileNode.owner!.performAction(
            tileNode.id,
            SemanticsAction.customAction,
            tileActionIds.single,
          );
          await tester.pump();
          expect(settingsDeleted, 1);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'Fix #9: SpringyButton & AppButton activate on Enter/Space and track focus on a single FocusNode',
      (tester) async {
        var springyTaps = 0;
        var appButtonTaps = 0;
        final springyFocus = FocusNode();
        final statesController = WidgetStatesController();
        addTearDown(() {
          springyFocus.dispose();
          statesController.dispose();
        });

        await tester.pumpWidget(
          _wrapTestApp(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SpringyButton(
                  focusNode: springyFocus,
                  onTap: () => springyTaps++,
                  child: const SizedBox(
                    width: 120,
                    height: 44,
                    child: Center(child: Text('Springy')),
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: 'Primary CTA',
                  statesController: statesController,
                  onPressed: () => appButtonTaps++,
                ),
              ],
            ),
          ),
        );

        // Single Focus inside AppButton's FocusableActionDetector subtree
        final appButtonFocusDescendants = find.descendant(
          of: find.byType(AppButton),
          matching: find.byType(Focus),
        );
        expect(appButtonFocusDescendants, findsWidgets);

        springyFocus.requestFocus();
        await tester.pump();
        expect(springyFocus.hasFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(springyTaps, 1);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(springyTaps, 2);

        // Tab to AppButton and activate with Space & Enter
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(statesController.value.contains(WidgetState.focused), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(appButtonTaps, 1);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(appButtonTaps, 2);

        springyFocus.requestFocus();
        await tester.pump();
        expect(statesController.value.contains(WidgetState.focused), isFalse);
      },
    );

    testWidgets(
      'Fix #3: AuthScreen hides dead-end Apple Sign-In stub button when disabled and shows it when enabled',
      (tester) async {
        await tester.pumpWidget(_wrapTestApp(const AuthScreen()));
        await tester.pump();

        expect(find.byType(SocialAuthButton), findsOneWidget);
        expect(find.byIcon(Icons.g_mobiledata), findsOneWidget);
        expect(find.byIcon(Icons.apple), findsNothing);

        await tester.pumpWidget(
          _wrapTestApp(const AuthScreen(enableAppleSignIn: true)),
        );
        await tester.pump();

        expect(find.byType(SocialAuthButton), findsNWidgets(2));
        expect(find.byIcon(Icons.g_mobiledata), findsOneWidget);
        expect(find.byIcon(Icons.apple), findsOneWidget);
      },
    );
  });
}
